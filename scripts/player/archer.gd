extends CharacterBody3D
## Jogador Arqueiro: movimento (andar/correr com teclado ou joystick virtual),
## ataque à distância com cooldown, seleção de alvo, vida, XP, nível e Gold.
##
## Alvo do ataque:
##   - Clique/toque em um monstro = seleciona esse monstro (anel vermelho).
##   - Botão Atacar / Espaço = atira no alvo selecionado; sem alvo
##     selecionado, atira no monstro vivo mais próximo dentro do alcance.
##   - Clique/toque no chão vazio = limpa a seleção.
##
## Estrutura visual (archer.tscn):
##   Visual              -> gira para a direção de movimento (frente = +Z)
##     Model             -> boneco 3D (Mannequin_F.glb) + Arco (preso à mão pelo animador)
##     Muzzle            -> ponto de saída da flecha
##     AnimationPlayer   -> recebe as animações carregadas pelo CharacterAnimator
##     CharacterAnimator -> escolhe idle/andar/correr/atirar/dano/morte
##   FloatingHealthBar   -> barra de vida acima da cabeça

signal stats_changed
signal leveled_up(new_level: int)
signal died
signal respawned
signal target_changed(target: Node3D)

const ARROW_SCENE: PackedScene = preload("res://scenes/projectiles/arrow.tscn")
const FloatingText = preload("res://scripts/fx/floating_text.gd")

@export_group("Identidade")
@export var character_name: String = "Arqueiro"
@export var character_class: String = "Arqueiro"

@export_group("Atributos iniciais")
@export var start_level: int = 1
@export var start_xp: int = 0
@export var start_gold: int = 50
@export var base_max_hp: int = 120
@export var base_damage: int = 14
@export var hp_per_level: int = 20
@export var damage_per_level: int = 4

@export_group("Movimento")
## Velocidade correndo (joystick quase no máximo ou teclado).
@export var move_speed: float = 6.0
## Velocidade andando (joystick pouco inclinado ou Shift + teclado).
@export var walk_speed: float = 2.6
## Acima desta inclinação do joystick (0..1) o arqueiro corre.
@export_range(0.1, 1.0) var run_threshold: float = 0.65
@export var turn_speed: float = 14.0
@export var gravity: float = 25.0

@export_group("Ataque")
@export var attack_cooldown: float = 0.55
@export var attack_range: float = 15.0
@export var arrow_speed: float = 26.0
## Atraso entre o início da animação de disparo e a saída da flecha.
@export var arrow_release_delay: float = 0.2
## Raio (em pixels na tela) para selecionar um monstro com clique/toque.
@export var pick_radius_px: float = 70.0
@export var respawn_delay: float = 3.0

var level: int = 1
var xp: int = 0
var gold: int = 50
var max_hp: int = 120
var hp: int = 120
var damage: int = 14
var is_dead: bool = false
var selected_target: Node3D = null

var _cooldown_left: float = 0.0
var _aim_lock_left: float = 0.0
var _spawn_position: Vector3 = Vector3.ZERO
var _facing: Vector3 = Vector3(0.0, 0.0, 1.0)
var _is_moving: bool = false
var _is_running: bool = false
var _anim_time: float = 0.0
var _joystick: Node = null
var _attack_button: Node = null

@onready var visual: Node3D = $Visual
@onready var model: Node3D = $Visual/Model
@onready var muzzle: Marker3D = $Visual/Muzzle
@onready var anim_player: AnimationPlayer = $Visual/AnimationPlayer
@onready var animator: Node = get_node_or_null("Visual/CharacterAnimator")
@onready var health_bar: Node3D = $FloatingHealthBar
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	level = start_level
	xp = start_xp
	gold = start_gold
	_recalculate_stats()
	hp = max_hp
	_spawn_position = global_position
	_update_health_bar()
	# Os controles da HUD entram na árvore depois do jogador.
	_find_controls.call_deferred()


func _find_controls() -> void:
	_joystick = get_tree().get_first_node_in_group("move_joystick")
	_attack_button = get_tree().get_first_node_in_group("attack_button")
	stats_changed.emit()


func _has_real_animations() -> bool:
	if animator == null:
		return false
	var has_anims: bool = animator.call("has_animations")
	return has_anims


# --- Progressão -------------------------------------------------------------

func xp_to_next_level() -> int:
	return int(round(50.0 * pow(float(level), 1.5)))


func _recalculate_stats() -> void:
	max_hp = base_max_hp + (level - 1) * hp_per_level
	damage = base_damage + (level - 1) * damage_per_level


func add_rewards(xp_amount: int, gold_amount: int) -> void:
	if is_dead:
		return
	gold += gold_amount
	xp += xp_amount
	var parent_scene: Node = get_tree().current_scene
	FloatingText.spawn(parent_scene, global_position + Vector3(0.0, 2.6, 0.0), "+%d XP" % xp_amount, Color(0.55, 0.85, 1.0), 44)
	FloatingText.spawn(parent_scene, global_position + Vector3(0.6, 2.2, 0.0), "+%d Gold" % gold_amount, Color(1.0, 0.85, 0.3), 44)
	while xp >= xp_to_next_level():
		xp -= xp_to_next_level()
		level += 1
		_recalculate_stats()
		hp = max_hp
		FloatingText.spawn(parent_scene, global_position + Vector3(0.0, 3.0, 0.0), "LEVEL UP!", Color(1.0, 0.95, 0.4), 72)
		leveled_up.emit(level)
	_update_health_bar()
	stats_changed.emit()


# --- Movimento --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_aim_lock_left = maxf(_aim_lock_left - delta, 0.0)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	var dir: Vector3 = Vector3.ZERO
	var speed: float = 0.0
	if not is_dead:
		var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var running: bool = not Input.is_action_pressed("walk")
		var joy: Vector2 = _get_joystick_vector()
		if joy.length() > 0.05:
			input_dir = joy
			running = joy.length() >= run_threshold
		dir = Vector3(input_dir.x, 0.0, input_dir.y)
		if dir.length() > 1.0:
			dir = dir.normalized()
		_is_running = running
		speed = move_speed if running else walk_speed
		if dir.length() > 0.05:
			dir = dir.normalized()

	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	_is_moving = dir.length() > 0.1
	if _is_moving and _aim_lock_left <= 0.0:
		_facing = dir

	var target_yaw: float = atan2(_facing.x, _facing.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))
	move_and_slide()

	if selected_target != null and not _is_target_valid(selected_target):
		select_target(null)

	if not is_dead and (Input.is_action_pressed("attack") or _is_attack_button_held()):
		try_attack()

	_update_animation(delta)


func _unhandled_input(event: InputEvent) -> void:
	# Clique/toque no mundo (fora dos botões da HUD): seleciona o monstro
	# sob o cursor ou limpa a seleção ao tocar no chão.
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			select_target(_pick_monster_at(mb.position))


func _get_joystick_vector() -> Vector2:
	if _joystick != null and is_instance_valid(_joystick) and _joystick.has_method("get_vector"):
		var v: Vector2 = _joystick.call("get_vector")
		return v
	return Vector2.ZERO


func _is_attack_button_held() -> bool:
	if _attack_button != null and is_instance_valid(_attack_button):
		var held: bool = _attack_button.get("is_held") == true
		return held
	return false


func get_facing() -> Vector3:
	return _facing


# --- Alvo -------------------------------------------------------------------

func select_target(target: Node3D) -> void:
	if target == selected_target:
		return
	if selected_target != null and is_instance_valid(selected_target) and selected_target.has_method("set_selected"):
		selected_target.call("set_selected", false)
	selected_target = target
	if selected_target != null and selected_target.has_method("set_selected"):
		selected_target.call("set_selected", true)
	target_changed.emit(selected_target)


func _is_target_valid(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target.has_method("is_alive"):
		var alive: bool = target.call("is_alive")
		return alive
	return true


func _pick_monster_at(screen_pos: Vector2) -> Node3D:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null
	var best: Node3D = null
	var best_dist: float = pick_radius_px
	for node: Node in get_tree().get_nodes_in_group("monsters"):
		var monster: Node3D = node as Node3D
		if not _is_target_valid(monster):
			continue
		var world_pos: Vector3 = monster.global_position + Vector3(0.0, 0.6, 0.0)
		if camera.is_position_behind(world_pos):
			continue
		var d: float = camera.unproject_position(world_pos).distance_to(screen_pos)
		if d < best_dist:
			best_dist = d
			best = monster
	return best


func _find_nearest_target() -> Node3D:
	var best: Node3D = null
	var best_dist: float = attack_range
	for node: Node in get_tree().get_nodes_in_group("monsters"):
		var monster: Node3D = node as Node3D
		if not _is_target_valid(monster):
			continue
		var d: float = global_position.distance_to(monster.global_position)
		if d < best_dist:
			best_dist = d
			best = monster
	return best


## Alvo do próximo disparo: o selecionado, senão o mais próximo no alcance.
func get_attack_target() -> Node3D:
	if _is_target_valid(selected_target):
		return selected_target
	return _find_nearest_target()


# --- Ataque -----------------------------------------------------------------

func get_cooldown_ratio() -> float:
	if attack_cooldown <= 0.0:
		return 0.0
	return clampf(_cooldown_left / attack_cooldown, 0.0, 1.0)


func try_attack() -> void:
	if is_dead or _cooldown_left > 0.0:
		return
	_cooldown_left = attack_cooldown

	var target: Node3D = get_attack_target()
	_aim_at(target)
	visual.rotation.y = atan2(_facing.x, _facing.z)
	_aim_lock_left = attack_cooldown

	if animator != null:
		animator.call("play_shoot", attack_cooldown)
	else:
		_play_anim("attack")

	if arrow_release_delay > 0.0:
		get_tree().create_timer(arrow_release_delay).timeout.connect(_release_arrow.bind(target))
	else:
		_release_arrow(target)


func _aim_at(target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	if to_target.length() > 0.01:
		_facing = to_target.normalized()


func _release_arrow(target: Node3D) -> void:
	if is_dead:
		return
	if _is_target_valid(target):
		_aim_at(target)
		visual.rotation.y = atan2(_facing.x, _facing.z)
	var arrow: Node3D = ARROW_SCENE.instantiate() as Node3D
	var container: Node = get_tree().get_first_node_in_group("projectiles")
	if container == null:
		container = get_tree().current_scene
	container.add_child(arrow)
	arrow.global_position = muzzle.global_position
	arrow.call("launch", _facing, arrow_speed, damage, self)


# --- Vida -------------------------------------------------------------------

func take_damage(amount: int, _source: Node = null) -> void:
	if is_dead or amount <= 0:
		return
	hp = maxi(hp - amount, 0)
	FloatingText.spawn(get_tree().current_scene, global_position + Vector3(0.0, 2.2, 0.0), "-%d" % amount, Color(1.0, 0.3, 0.25), 52)
	_update_health_bar()
	stats_changed.emit()
	if hp == 0:
		_die()
	else:
		_flash_hurt()


func heal(amount: int) -> void:
	if is_dead:
		return
	hp = mini(hp + amount, max_hp)
	_update_health_bar()
	stats_changed.emit()


func _die() -> void:
	is_dead = true
	velocity = Vector3.ZERO
	select_target(null)
	var played: bool = false
	if animator != null:
		played = animator.call("play_death")
	if not played:
		_play_anim("death")
		var tween: Tween = create_tween()
		tween.tween_property(model, "rotation:x", -PI * 0.5, 0.35)
	died.emit()
	get_tree().create_timer(respawn_delay).timeout.connect(_respawn)


func _respawn() -> void:
	global_position = _spawn_position
	velocity = Vector3.ZERO
	model.rotation = Vector3.ZERO
	model.position = Vector3.ZERO
	hp = max_hp
	is_dead = false
	if animator != null:
		animator.call("reset_state")
	_update_health_bar()
	stats_changed.emit()
	respawned.emit()


func _update_health_bar() -> void:
	if health_bar == null:
		return
	health_bar.call("set_values", hp, max_hp)
	health_bar.call("set_title", "Lv. %d %s" % [level, character_name])


func _flash_hurt() -> void:
	if _has_real_animations():
		animator.call("play_hurt")
		return
	_play_anim("hurt")
	var tween: Tween = create_tween()
	tween.tween_property(model, "scale", Vector3(1.15, 0.9, 1.15), 0.06)
	tween.tween_property(model, "scale", Vector3.ONE, 0.12)


# --- Animação ---------------------------------------------------------------

func _play_anim(anim_name: StringName) -> void:
	if anim_player != null and anim_player.has_animation(anim_name):
		anim_player.play(anim_name)


func _update_animation(delta: float) -> void:
	if is_dead:
		return
	if _has_real_animations():
		animator.call("update_locomotion", _is_moving, _is_running)
		return
	# Sem animações carregadas: balanço procedural simples.
	if _is_moving:
		_anim_time += delta * 12.0
		model.position.y = absf(sin(_anim_time)) * 0.12
	else:
		_anim_time = 0.0
		model.position.y = lerpf(model.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
