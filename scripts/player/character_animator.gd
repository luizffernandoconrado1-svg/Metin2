extends Node
## Liga o modelo 3D importado (.glb) às animações de outros arquivos .glb
## com o mesmo esqueleto (ex.: Universal Animation Library) e escolhe a
## animação certa para cada ação: parado, andar, correr, atirar, dano e morte.
##
## Para cada ação existe uma lista de nomes candidatos: a primeira que existir
## nos arquivos carregados é usada. O sufixo "_Loop" é ignorado na comparação.
## Para trocar uma animação, basta colocar o nome dela no topo da lista no
## Inspector (nó Visual/CharacterAnimator da cena do arqueiro).

@export_group("Nós")
@export var model_root_path: NodePath = ^"../Model"
@export var animation_player_path: NodePath = ^"../AnimationPlayer"

@export_group("Fontes de animação")
## Arquivos .glb/.tscn cujas animações serão copiadas para o personagem.
## As animações embutidas no próprio modelo também são usadas.
@export var animation_sources: Array[String] = ["res://assets/animations/UAL2_Standard.glb"]

@export_group("Animações (candidatos em ordem de preferência)")
@export var idle_candidates: Array[String] = ["Idle_Loop", "Idle", "Idle_Bow_Loop", "Idle_FoldArms_Loop", "Idle_Rail_Loop"]
@export var walk_candidates: Array[String] = ["Walk_Loop", "Walk_Fwd_Loop", "Walk", "Walking", "Walk_Carry_Loop"]
@export var run_candidates: Array[String] = ["Jog_Fwd_Loop", "Run_Loop", "Run", "Running", "Sprint_Loop"]
@export var shoot_candidates: Array[String] = ["Bow_Shoot", "Shoot_Bow", "Bow_Attack", "Archery_Shoot", "Spell_Simple_Shoot", "OverhandThrow"]
@export var hurt_candidates: Array[String] = ["Hit_Chest", "Hit_Head", "Hit_Reaction", "Hit", "Hit_Knockback"]
@export var death_candidates: Array[String] = ["Death01", "Death", "Death_01", "Dying"]
## Usadas de trás para frente se nenhuma animação de morte existir
## (ex.: "LayToIdle" ao contrário = cair no chão).
@export var death_backwards_candidates: Array[String] = ["LayToIdle"]

@export_group("Velocidades")
@export var blend_time: float = 0.15
@export var walk_anim_speed: float = 1.0
@export var run_anim_speed: float = 1.0
## Velocidade usada quando não há animação de corrida e a de andar é reaproveitada.
@export var run_fallback_speed: float = 1.8
@export var hurt_anim_speed: float = 1.0
## O dano toca só o começo da animação (o "tranco") e volta para parado/andar.
## Evita que animações de knockback derrubem o personagem a cada golpe.
## Use 0 para tocar a animação inteira.
@export var hurt_max_duration: float = 0.28
@export var death_anim_speed: float = 1.0

@export_group("Arma na mão")
## Nó que recebe o modelo da arma equipada; é preso ao osso abaixo.
@export var bow_node_path: NodePath = ^"../Model/WeaponHolder"
@export var bow_bone: String = "hand_l"
@export var bow_position: Vector3 = Vector3(0.0, 0.08, 0.0)
@export var bow_rotation_degrees: Vector3 = Vector3(0.0, 0.0, 90.0)

var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _model_root: Node3D = null
var _resolved: Dictionary = {}
var _run_is_fallback: bool = false
var _death_backwards: bool = false
var _lock_left: float = 0.0
var _current_key: String = ""
var _dead: bool = false


func _ready() -> void:
	_anim_player = get_node_or_null(animation_player_path) as AnimationPlayer
	_model_root = get_node_or_null(model_root_path) as Node3D
	if _anim_player == null or _model_root == null:
		push_warning("CharacterAnimator: AnimationPlayer ou Model não encontrado.")
		return
	_skeleton = _find_skeleton(_model_root)
	if _skeleton == null:
		push_warning("CharacterAnimator: nenhum Skeleton3D dentro de Model.")
		return

	# A raiz das trilhas é o nó do modelo importado (o que contém "Armature/Skeleton3D").
	var character_root: Node = _skeleton
	while character_root.get_parent() != null and character_root.get_parent() != _model_root:
		character_root = character_root.get_parent()
	_anim_player.root_node = _anim_player.get_path_to(character_root)

	var library: AnimationLibrary = AnimationLibrary.new()
	_collect_animations(character_root, library)
	for path: String in animation_sources:
		if not ResourceLoader.exists(path):
			push_warning("CharacterAnimator: fonte de animação não encontrada: " + path)
			continue
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			continue
		var source_instance: Node = packed.instantiate()
		_collect_animations(source_instance, library)
		source_instance.free()

	if _anim_player.has_animation_library(&""):
		_anim_player.remove_animation_library(&"")
	_anim_player.add_animation_library(&"", library)

	_resolve_all(library)
	_setup_bow.call_deferred()
	update_locomotion(false, false)


func _find_skeleton(root: Node) -> Skeleton3D:
	var found: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return null
	return found[0] as Skeleton3D


func _collect_animations(root: Node, library: AnimationLibrary) -> void:
	var players: Array[Node] = root.find_children("*", "AnimationPlayer", true, false)
	for node: Node in players:
		var source: AnimationPlayer = node as AnimationPlayer
		if source == null or source == _anim_player:
			continue
		for lib_name: StringName in source.get_animation_library_list():
			var src_lib: AnimationLibrary = source.get_animation_library(lib_name)
			for anim_name: StringName in src_lib.get_animation_list():
				if not library.has_animation(anim_name):
					library.add_animation(anim_name, src_lib.get_animation(anim_name))
		if source.is_playing():
			source.stop()


static func _normalize(anim_name: String) -> String:
	var n: String = anim_name.to_lower().strip_edges()
	for suffix: String in ["_loop", "-loop", " loop"]:
		if n.ends_with(suffix):
			n = n.substr(0, n.length() - suffix.length())
	return n


func _resolve_all(library: AnimationLibrary) -> void:
	var by_norm: Dictionary = {}
	for anim_name: StringName in library.get_animation_list():
		by_norm[_normalize(String(anim_name))] = anim_name
	_resolve("idle", idle_candidates, by_norm, true)
	var has_walk: bool = _resolve("walk", walk_candidates, by_norm, true)
	var has_run: bool = _resolve("run", run_candidates, by_norm, true)
	if not has_run and has_walk:
		_resolved["run"] = _resolved["walk"]
		_run_is_fallback = true
	elif has_run and not has_walk:
		_resolved["walk"] = _resolved["run"]
	_resolve("shoot", shoot_candidates, by_norm, false)
	_resolve("hurt", hurt_candidates, by_norm, false)
	if not _resolve("death", death_candidates, by_norm, false):
		_death_backwards = _resolve("death", death_backwards_candidates, by_norm, false)

	var summary: PackedStringArray = PackedStringArray()
	for key: String in ["idle", "walk", "run", "shoot", "hurt", "death"]:
		var chosen: String = "-"
		if _resolved.has(key):
			chosen = String(_resolved[key])
		summary.append("%s=%s" % [key, chosen])
	print("CharacterAnimator: ", ", ".join(summary))


func _resolve(key: String, candidates: Array[String], by_norm: Dictionary, loop: bool) -> bool:
	for candidate: String in candidates:
		var n: String = _normalize(candidate)
		if by_norm.has(n):
			var anim_name: StringName = by_norm[n]
			_resolved[key] = anim_name
			var anim: Animation = _anim_player.get_animation(anim_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			return true
	return false


func _setup_bow() -> void:
	var bow: Node3D = get_node_or_null(bow_node_path) as Node3D
	if bow == null or _skeleton == null or bow_bone.is_empty():
		return
	if _skeleton.find_bone(bow_bone) < 0:
		push_warning("CharacterAnimator: osso '%s' não existe; o arco fica solto no modelo." % bow_bone)
		return
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = "BowAttachment"
	_skeleton.add_child(attachment)
	attachment.bone_name = bow_bone
	bow.reparent(attachment, false)
	bow.position = bow_position
	bow.rotation_degrees = bow_rotation_degrees


# --- API usada pelo arqueiro ------------------------------------------------

func has_animations() -> bool:
	return not _resolved.is_empty()


func has_action(key: String) -> bool:
	return _resolved.has(key)


func _process(delta: float) -> void:
	_lock_left = maxf(_lock_left - delta, 0.0)


func update_locomotion(moving: bool, running: bool) -> void:
	if _anim_player == null or _dead or _lock_left > 0.0:
		return
	var key: String = "idle"
	var speed: float = 1.0
	if moving and running:
		key = "run"
		speed = run_fallback_speed if _run_is_fallback else run_anim_speed
	elif moving:
		key = "walk"
		speed = walk_anim_speed
	if not _resolved.has(key):
		return
	if _current_key == key and _anim_player.is_playing():
		return
	var anim_name: StringName = _resolved[key]
	var blend: float = blend_time
	if _current_key == "hurt":
		blend = 0.22
	_anim_player.play(anim_name, blend, speed)
	_current_key = key


## Toca o disparo comprimido em `duration` segundos.
func play_shoot(duration: float) -> void:
	if _anim_player == null or _dead or not _resolved.has("shoot"):
		return
	var anim_name: StringName = _resolved["shoot"]
	var anim: Animation = _anim_player.get_animation(anim_name)
	var safe_duration: float = maxf(duration, 0.05)
	var speed: float = maxf(anim.length / safe_duration, 0.1)
	_anim_player.play(anim_name, 0.08, speed)
	_anim_player.seek(0.0, true)
	_current_key = "shoot"
	_lock_left = safe_duration


func play_hurt() -> void:
	if _anim_player == null or _dead or not _resolved.has("hurt"):
		return
	if _current_key == "shoot" and _lock_left > 0.0:
		return
	var anim_name: StringName = _resolved["hurt"]
	var anim: Animation = _anim_player.get_animation(anim_name)
	_anim_player.play(anim_name, 0.06, hurt_anim_speed)
	_anim_player.seek(0.0, true)
	_current_key = "hurt"
	var full_duration: float = anim.length / maxf(hurt_anim_speed, 0.1)
	if hurt_max_duration > 0.0:
		_lock_left = minf(full_duration, hurt_max_duration)
	else:
		_lock_left = full_duration


## Retorna true se havia animação de morte.
func play_death() -> bool:
	_dead = true
	if _anim_player == null or not _resolved.has("death"):
		return false
	var anim_name: StringName = _resolved["death"]
	if _death_backwards:
		_anim_player.play(anim_name, 0.15, -death_anim_speed, true)
	else:
		_anim_player.play(anim_name, 0.15, death_anim_speed)
	_current_key = "death"
	return true


func reset_state() -> void:
	_dead = false
	_lock_left = 0.0
	_current_key = ""
	update_locomotion(false, false)
