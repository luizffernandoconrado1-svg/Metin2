extends Camera3D
## Câmera isométrica/top-down que segue o alvo suavemente.
## O ponto focal é limitado à área do mapa para não mostrar o vazio.

@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 15.0, 11.0)
@export var smooth_speed: float = 6.0
## Metade do tamanho jogável do mapa (X, Z).
@export var map_half_extent: Vector2 = Vector2(40.0, 40.0)
## Quanto o foco pode se aproximar da borda (em metros).
@export var edge_margin: Vector2 = Vector2(8.0, 6.0)

var _target: Node3D = null


func _ready() -> void:
	top_level = true
	_target = get_node_or_null(target_path) as Node3D
	if _target != null:
		global_position = _clamped_focus(_target.global_position) + follow_offset
	# Rotação fixa: olha do offset para o foco.
	look_at(global_position - follow_offset, Vector3.UP)
	make_current()


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	var desired: Vector3 = _clamped_focus(_target.global_position) + follow_offset
	var weight: float = clampf(smooth_speed * delta, 0.0, 1.0)
	global_position = global_position.lerp(desired, weight)


func _clamped_focus(point: Vector3) -> Vector3:
	var limit_x: float = maxf(map_half_extent.x - edge_margin.x, 0.0)
	var limit_z: float = maxf(map_half_extent.y - edge_margin.y, 0.0)
	return Vector3(clampf(point.x, -limit_x, limit_x), 0.0, clampf(point.z, -limit_z, limit_z))
