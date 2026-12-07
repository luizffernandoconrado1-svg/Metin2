extends Node3D
## NPC simples vendedor de armas. Fica parado na barraca, vira para o
## jogador quando ele chega perto e abre a loja ao conversar
## (botão "Falar", tecla E, ou clique/toque no NPC).

@export var npc_name: String = "Ferreiro Duran"
@export var shop_title: String = "Loja de Armas"
## Itens à venda (recursos .tres de res://data/items/).
@export var stock: Array = []
@export var idle_animation: String = "Idle_FoldArms_Loop"
@export var body_color: Color = Color(0.55, 0.36, 0.22)
@export var turn_speed: float = 4.0

var _player_near: Node3D = null
var _base_yaw: float = 0.0

@onready var model_root: Node3D = $Visual
@onready var name_label: Label3D = $NameLabel
@onready var prompt_label: Label3D = $PromptLabel
@onready var talk_area: Area3D = $TalkArea


func _ready() -> void:
	add_to_group("npcs")
	name_label.text = "%s\n[%s]" % [npc_name, shop_title]
	prompt_label.visible = false
	_base_yaw = model_root.rotation.y
	talk_area.body_entered.connect(_on_body_entered)
	talk_area.body_exited.connect(_on_body_exited)
	_setup_model()


func _setup_model() -> void:
	# Cor própria para diferenciar do jogador.
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = body_color
	mat.roughness = 0.9
	for node: Node in model_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		if mesh_instance != null and node.get_parent() is Skeleton3D:
			mesh_instance.material_override = mat
	# Animação parada em loop.
	var players: Array[Node] = model_root.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var anim_player: AnimationPlayer = players[0] as AnimationPlayer
	var wanted: String = idle_animation.to_lower().trim_suffix("_loop")
	for anim_name: StringName in anim_player.get_animation_list():
		if String(anim_name).to_lower().trim_suffix("_loop") == wanted:
			var anim: Animation = anim_player.get_animation(anim_name)
			anim.loop_mode = Animation.LOOP_LINEAR
			anim_player.play(anim_name)
			return


func _process(delta: float) -> void:
	# Olha para o jogador quando ele está perto; senão volta à posição original.
	var target_yaw: float = _base_yaw
	if _player_near != null and is_instance_valid(_player_near):
		var to_player: Vector3 = _player_near.global_position - model_root.global_position
		to_player.y = 0.0
		if to_player.length() > 0.1:
			target_yaw = atan2(to_player.x, to_player.z) - global_rotation.y
	model_root.rotation.y = lerp_angle(model_root.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))


func interact(_player: Node) -> void:
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("open_shop"):
		hud.call("open_shop", self)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player_near = body
	prompt_label.visible = true
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("set_interact_target"):
		hud.call("set_interact_target", self)


func _on_body_exited(body: Node3D) -> void:
	if body != _player_near:
		return
	_player_near = null
	prompt_label.visible = false
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("clear_interact_target"):
		hud.call("clear_interact_target", self)
