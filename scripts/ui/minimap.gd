extends Control
## Minimapa simples desenhado em 2D (canto superior direito).
## Mostra trilhas (nós no grupo "map_path"), monstros e o jogador.

@export var world_half_extent: float = 40.0
@export var zone_name: String = "Campos do Javali"
@export var refresh_rate: float = 15.0

var _player: Node3D = null
var _accum: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_accum += delta
	if _accum >= 1.0 / refresh_rate:
		_accum = 0.0
		queue_redraw()


func _map_rect() -> Rect2:
	var side: float = minf(size.x, size.y - 36.0)
	return Rect2((size.x - side) * 0.5, 0.0, side, side)


func _world_to_map(p: Vector3, rect: Rect2) -> Vector2:
	var u: float = (p.x + world_half_extent) / (2.0 * world_half_extent)
	var v: float = (p.z + world_half_extent) / (2.0 * world_half_extent)
	return rect.position + Vector2(clampf(u, 0.0, 1.0) * rect.size.x, clampf(v, 0.0, 1.0) * rect.size.y)


func _draw() -> void:
	var rect: Rect2 = _map_rect()
	var scale_f: float = rect.size.x / (2.0 * world_half_extent)
	draw_rect(rect.grow(4.0), Color(0.08, 0.06, 0.04, 0.9))
	draw_rect(rect, Color(0.3, 0.48, 0.2, 1.0))

	# Trilhas de terra.
	var dirt: Color = Color(0.55, 0.4, 0.24, 1.0)
	for node: Node in get_tree().get_nodes_in_group("map_path"):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null:
			continue
		var center: Vector2 = _world_to_map(mi.global_position, rect)
		var yaw: float = mi.global_transform.basis.get_euler().y
		draw_set_transform(center, -yaw, Vector2(scale_f, scale_f))
		var box: BoxMesh = mi.mesh as BoxMesh
		if box != null:
			draw_rect(Rect2(-box.size.x * 0.5, -box.size.z * 0.5, box.size.x, box.size.z), dirt)
		var cyl: CylinderMesh = mi.mesh as CylinderMesh
		if cyl != null:
			draw_circle(Vector2.ZERO, cyl.top_radius, dirt)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	# Monstros.
	for node: Node in get_tree().get_nodes_in_group("monsters"):
		var m: Node3D = node as Node3D
		if m == null:
			continue
		if m.has_method("is_alive"):
			var alive: bool = m.call("is_alive")
			if not alive:
				continue
		draw_circle(_world_to_map(m.global_position, rect), 3.5, Color(0.9, 0.2, 0.15))

	# Jogador (triângulo apontando para a direção).
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	var coords_text: String = ""
	if _player != null:
		var pp: Vector2 = _world_to_map(_player.global_position, rect)
		var facing3: Vector3 = Vector3(0.0, 0.0, 1.0)
		if _player.has_method("get_facing"):
			facing3 = _player.call("get_facing")
		var f: Vector2 = Vector2(facing3.x, facing3.z).normalized()
		if f.length() < 0.01:
			f = Vector2(0.0, 1.0)
		var side: Vector2 = Vector2(-f.y, f.x)
		var tri: PackedVector2Array = PackedVector2Array([pp + f * 8.0, pp - f * 5.0 + side * 5.0, pp - f * 5.0 - side * 5.0])
		draw_colored_polygon(tri, Color(1.0, 0.92, 0.35))
		coords_text = "%d, %d" % [int(_player.global_position.x), int(_player.global_position.z)]

	draw_rect(rect, Color(0.85, 0.68, 0.35, 1.0), false, 2.0)

	# Nome da zona e coordenadas.
	var font: Font = ThemeDB.fallback_font
	var label_rect: Rect2 = Rect2(rect.position.x, rect.end.y + 6.0, rect.size.x, 30.0)
	draw_rect(label_rect, Color(0.08, 0.06, 0.04, 0.85))
	draw_rect(label_rect, Color(0.75, 0.6, 0.3, 1.0), false, 1.5)
	draw_string(font, Vector2(label_rect.position.x, label_rect.position.y + 13.0), zone_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, label_rect.size.x, 12, Color(1.0, 0.92, 0.7))
	draw_string(font, Vector2(label_rect.position.x, label_rect.position.y + 26.0), coords_text, HORIZONTAL_ALIGNMENT_CENTER, label_rect.size.x, 11, Color(0.85, 0.85, 0.85))
