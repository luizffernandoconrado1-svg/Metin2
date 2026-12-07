extends Area3D
## Flecha: voa em linha reta, causa dano ao primeiro monstro atingido
## e some ao bater em cenário (pedras, árvores, cercas) ou após lifetime.

@export var lifetime: float = 1.2

var _direction: Vector3 = Vector3(0.0, 0.0, 1.0)
var _speed: float = 25.0
var _damage: int = 10
var _shooter: Node = null
var _life_left: float = 1.2
var _hit: bool = false


func _ready() -> void:
	_life_left = lifetime
	body_entered.connect(_on_body_entered)


func launch(direction: Vector3, speed: float, damage: int, shooter: Node) -> void:
	_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	if _direction.length() < 0.01:
		_direction = Vector3(0.0, 0.0, 1.0)
	_speed = speed
	_damage = damage
	_shooter = shooter
	rotation.y = atan2(_direction.x, _direction.z)


func _physics_process(delta: float) -> void:
	global_position += _direction * _speed * delta
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if _hit or body == _shooter:
		return
	if body.is_in_group("monsters"):
		if body.has_method("is_alive"):
			var alive: bool = body.call("is_alive")
			if not alive:
				return
		_hit = true
		body.call("take_damage", _damage, _shooter)
		queue_free()
	elif body.is_in_group("player"):
		return
	else:
		_hit = true
		queue_free()
