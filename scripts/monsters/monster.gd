extends CharacterBody3D
## Monstro hostil genérico (usado pelo Javali Selvagem).
## Estados: vagar perto de casa -> detectar jogador -> perseguir -> atacar.
## Ao morrer concede XP e Gold ao jogador e renasce após respawn_time.
## Visual (frente = +Z): Visual/Model pode ser trocado por um modelo real.

signal defeated(xp_reward: int, gold_reward: int)
signal respawned

const FloatingText = preload("res://scripts/fx/floating_text.gd")

enum State { IDLE, WANDER, CHASE, ATTACK, RETURN, DEAD }

@export_group("Identidade")
@export var monster_name: String = "Javali Selvagem"
@export var monster_level: int = 1

@export_group("Combate")
@export var max_hp: int = 60
@export var attack_damage: int = 9
@export var contact_damage: int = 4
@export var attack_range: float = 1.9
@export var attack_cooldown: float = 1.3
@export var attack_windup: float = 0.3
@export var contact_cooldown: float = 1.0

@export_group("IA")
@export var detection_radius: float = 9.0
@export var lose_interest_radius: float = 15.0
@export var leash_radius: float = 16.0
@export var wander_radius: float = 5.0
@export var chase_speed: float = 3.6
@export var wander_speed: float = 1.4
@export var turn_speed: float = 8.0
@export var gravity: float = 25.0

@export_group("Recompensas")
@export var xp_reward: int = 18
@export var gold_reward: int = 6
@export var gold_variance: int = 3
@export var respawn_time: float = 8.0

var hp: int = 60
var state: State = State.IDLE

var _home: Vector3 = Vector3.ZERO
var _wander_target: Vector3 = Vector3.ZERO
var _state_timer: float = 0.0
var _attack_timer: float = 0.0
var _contact_timer: float = 0.0
var _windup_left: float = -1.0
var _player: Node3D = null

@onready var visual: Node3D = $Visual
@onready var model: Node3D = $Visual/Model
@onready var anim_player: AnimationPlayer = $Visual/AnimationPlayer
@onready var health_bar: Node3D = $FloatingHealthBar
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var selection_ring: MeshInstance3D = get_node_or_null("SelectionRing") as MeshInstance3D

var _selected: bool = false


func _ready() -> void:
	add_to_group("monsters")
	_home = global_position
	hp = max_hp
	_set_state(State.IDLE)
	_update_health_bar()


func is_alive() -> bool:
	return state != State.DEAD


## Chamado pelo jogador ao selecionar/deselecionar este monstro como alvo.
func set_selected(value: bool) -> void:
	_selected = value and is_alive()
	if selection_ring != null:
		selection_ring.visible = _selected


func _process(delta: float) -> void:
	if _selected and selection_ring != null:
		selection_ring.rotate_y(delta * 2.0)


func _get_player() -> Node3D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	return _player


func _player_is_valid_target(p: Node3D) -> bool:
	if p == null:
		return false
	var dead: bool = p.get("is_dead") == true
	return not dead


# --- IA ---------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	_attack_timer = maxf(_attack_timer - delta, 0.0)
	_contact_timer = maxf(_contact_timer - delta, 0.0)
	_state_timer -= delta

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	var p: Node3D = _get_player()
	var has_target: bool = _player_is_valid_target(p)
	var dist_to_player: float = INF
	if has_target:
		dist_to_player = _flat_distance(global_position, p.global_position)

	var move_dir: Vector3 = Vector3.ZERO
	var speed: float = 0.0

	match state:
		State.IDLE:
			if has_target and dist_to_player <= detection_radius:
				_set_state(State.CHASE)
			elif _state_timer <= 0.0:
				_pick_wander_target()
				_set_state(State.WANDER)
		State.WANDER:
			if has_target and dist_to_player <= detection_radius:
				_set_state(State.CHASE)
			else:
				var to_target: Vector3 = _wander_target - global_position
				to_target.y = 0.0
				if to_target.length() < 0.4 or _state_timer <= 0.0:
					_set_state(State.IDLE)
				else:
					move_dir = to_target.normalized()
					speed = wander_speed
		State.CHASE:
			var too_far_from_home: bool = _flat_distance(global_position, _home) > leash_radius
			if not has_target or dist_to_player > lose_interest_radius or too_far_from_home:
				_set_state(State.RETURN)
			elif dist_to_player <= attack_range:
				_set_state(State.ATTACK)
			else:
				var to_player: Vector3 = p.global_position - global_position
				to_player.y = 0.0
				move_dir = to_player.normalized()
				speed = chase_speed
		State.ATTACK:
			if has_target:
				var look: Vector3 = p.global_position - global_position
				look.y = 0.0
				if look.length() > 0.01:
					_face(look.normalized(), delta)
			if _windup_left >= 0.0:
				_windup_left -= delta
				if _windup_left < 0.0:
					_resolve_attack()
			elif not has_target or dist_to_player > attack_range * 1.25:
				_set_state(State.CHASE)
			elif _attack_timer <= 0.0:
				_start_attack()
		State.RETURN:
			var to_home: Vector3 = _home - global_position
			to_home.y = 0.0
			if to_home.length() < 0.6:
				hp = max_hp
				_update_health_bar()
				_set_state(State.IDLE)
			else:
				move_dir = to_home.normalized()
				speed = chase_speed

	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed
	if move_dir.length() > 0.01:
		_face(move_dir, delta)
	move_and_slide()
	_check_contact_damage()
	_update_animation(speed > 0.01)


func _set_state(new_state: State) -> void:
	state = new_state
	match new_state:
		State.IDLE:
			_state_timer = randf_range(1.5, 3.5)
		State.WANDER:
			_state_timer = 5.0
		_:
			_state_timer = 0.0


func _pick_wander_target() -> void:
	var angle: float = randf() * TAU
	var radius: float = randf_range(1.5, wander_radius)
	_wander_target = _home + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


func _face(dir: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(dir.x, dir.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Ataque -----------------------------------------------------------------

func _start_attack() -> void:
	_windup_left = attack_windup
	_play_anim("attack")
	# Investida visual: recua e avança o modelo.
	var tween: Tween = create_tween()
	tween.tween_property(model, "position:z", -0.25, attack_windup * 0.8)
	tween.tween_property(model, "position:z", 0.45, 0.08)
	tween.tween_property(model, "position:z", 0.0, 0.2)


func _resolve_attack() -> void:
	_windup_left = -1.0
	_attack_timer = attack_cooldown
	var p: Node3D = _get_player()
	if _player_is_valid_target(p) and _flat_distance(global_position, p.global_position) <= attack_range * 1.3:
		p.call("take_damage", attack_damage, self)


func _check_contact_damage() -> void:
	if _contact_timer > 0.0:
		return
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(i)
		var other: Object = collision.get_collider()
		var other_node: Node = other as Node
		if other_node != null and other_node.is_in_group("player") and _player_is_valid_target(other_node as Node3D):
			other_node.call("take_damage", contact_damage, self)
			_contact_timer = contact_cooldown
			return


# --- Vida / morte / respawn -------------------------------------------------

func take_damage(amount: int, source: Node = null) -> void:
	if state == State.DEAD or amount <= 0:
		return
	hp = maxi(hp - amount, 0)
	FloatingText.spawn(get_tree().current_scene, global_position + Vector3(0.0, 1.9, 0.0), str(amount), Color(1.0, 0.95, 0.85), 52)
	_update_health_bar()
	var tween: Tween = create_tween()
	tween.tween_property(model, "scale", Vector3(1.2, 0.85, 1.2), 0.05)
	tween.tween_property(model, "scale", Vector3.ONE, 0.12)
	if hp == 0:
		_die(source)
	elif state == State.IDLE or state == State.WANDER or state == State.RETURN:
		_set_state(State.CHASE)


func _die(killer: Node) -> void:
	_set_state(State.DEAD)
	velocity = Vector3.ZERO
	_windup_left = -1.0
	collision_shape.set_deferred("disabled", true)
	health_bar.visible = false
	set_selected(false)
	_play_anim("death")

	var gold_amount: int = maxi(0, gold_reward + randi_range(-gold_variance, gold_variance))
	var receiver: Node = killer
	if receiver == null or not receiver.has_method("add_rewards"):
		receiver = _get_player()
	if receiver != null and receiver.has_method("add_rewards"):
		receiver.call("add_rewards", xp_reward, gold_amount)
	defeated.emit(xp_reward, gold_amount)

	var tween: Tween = create_tween()
	tween.tween_property(model, "rotation:z", PI * 0.5, 0.3)
	tween.tween_property(model, "scale", Vector3(0.01, 0.01, 0.01), 0.4).set_delay(0.6)
	tween.tween_callback(func() -> void: visual.visible = false)
	get_tree().create_timer(respawn_time).timeout.connect(_respawn)


func _respawn() -> void:
	var angle: float = randf() * TAU
	global_position = _home + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(0.0, 2.0)
	velocity = Vector3.ZERO
	hp = max_hp
	model.rotation = Vector3.ZERO
	model.scale = Vector3.ONE
	model.position = Vector3.ZERO
	visual.visible = true
	health_bar.visible = true
	collision_shape.set_deferred("disabled", false)
	_attack_timer = 0.0
	_update_health_bar()
	_set_state(State.IDLE)
	respawned.emit()


func _update_health_bar() -> void:
	health_bar.call("set_values", hp, max_hp)
	health_bar.call("set_title", "Lv. %d %s" % [monster_level, monster_name])


# --- Animação ---------------------------------------------------------------

func _play_anim(anim_name: StringName) -> void:
	if anim_player != null and anim_player.has_animation(anim_name):
		anim_player.play(anim_name)


func _update_animation(moving: bool) -> void:
	if anim_player != null and anim_player.has_animation("walk"):
		if moving:
			_play_anim("walk")
		elif state != State.ATTACK:
			_play_anim("idle")
		return
	if moving:
		var t: float = Time.get_ticks_msec() * 0.015
		model.position.y = absf(sin(t)) * 0.08
	elif state != State.ATTACK:
		model.position.y = 0.0
