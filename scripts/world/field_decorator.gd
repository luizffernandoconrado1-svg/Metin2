extends Node3D
## Espalha decoração no campo de grama em tempo de execução (sem @tool):
## tufos de grama (MultiMesh), flores, arbustos, pedras e árvores.
## Pedras e árvores recebem colisão. Evita as trilhas (grupo "map_path")
## e a área de nascimento do jogador. Semente fixa = mapa sempre igual.

@export var random_seed: int = 7
@export var play_half_extent: float = 40.0
@export var outer_half_extent: float = 62.0
@export var spawn_clear_center: Vector3 = Vector3(-2.0, 0.0, 5.0)
@export var spawn_clear_radius: float = 9.0
@export var grass_tufts: int = 2200
@export var flowers: int = 350
@export var bushes: int = 45
@export var rocks: int = 28
@export var inner_trees: int = 14
@export var border_trees: int = 140

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _path_nodes: Array[MeshInstance3D] = []

var _mat_grass_tuft: StandardMaterial3D
var _mat_flower_a: StandardMaterial3D
var _mat_flower_b: StandardMaterial3D
var _mat_bush: StandardMaterial3D
var _mat_rock: StandardMaterial3D
var _mat_trunk: StandardMaterial3D
var _mat_leaves: StandardMaterial3D
var _mat_leaves_autumn: StandardMaterial3D


func _ready() -> void:
	_rng.seed = random_seed
	for node: Node in get_tree().get_nodes_in_group("map_path"):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi != null:
			_path_nodes.append(mi)
	_create_materials()
	_spawn_grass()
	_spawn_flowers()
	_spawn_bushes()
	_spawn_rocks()
	_spawn_inner_trees()
	_spawn_border_trees()


func _create_materials() -> void:
	_mat_grass_tuft = _make_mat(Color(0.42, 0.62, 0.22))
	_mat_grass_tuft.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_flower_a = _make_mat(Color(0.95, 0.9, 0.35))
	_mat_flower_b = _make_mat(Color(0.6, 0.7, 1.0))
	_mat_bush = _make_mat(Color(0.2, 0.42, 0.16))
	_mat_rock = _make_mat(Color(0.48, 0.47, 0.45))
	_mat_trunk = _make_mat(Color(0.33, 0.22, 0.13))
	_mat_leaves = _make_mat(Color(0.16, 0.36, 0.14))
	_mat_leaves_autumn = _make_mat(Color(0.78, 0.38, 0.12))


func _make_mat(color: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	return mat


# --- Utilitários ------------------------------------------------------------

func _random_point(half: float) -> Vector3:
	return Vector3(_rng.randf_range(-half, half), 0.0, _rng.randf_range(-half, half))


func _is_on_path(p: Vector3, margin: float) -> bool:
	for mi: MeshInstance3D in _path_nodes:
		var local: Vector3 = mi.global_transform.affine_inverse() * p
		var box: BoxMesh = mi.mesh as BoxMesh
		if box != null:
			if absf(local.x) <= box.size.x * 0.5 + margin and absf(local.z) <= box.size.z * 0.5 + margin:
				return true
		var cyl: CylinderMesh = mi.mesh as CylinderMesh
		if cyl != null:
			if Vector2(local.x, local.z).length() <= cyl.top_radius + margin:
				return true
	return false


func _is_blocked(p: Vector3, margin: float) -> bool:
	if _is_on_path(p, margin):
		return true
	var d: float = Vector2(p.x - spawn_clear_center.x, p.z - spawn_clear_center.z).length()
	return d < spawn_clear_radius


func _free_point(half: float, margin: float) -> Vector3:
	for _attempt: int in 30:
		var p: Vector3 = _random_point(half)
		if not _is_blocked(p, margin):
			return p
	return Vector3(INF, 0.0, INF)


func _add_static_collider(parent: Node3D, shape: Shape3D, offset: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.shape = shape
	cs.position = offset
	body.add_child(cs)
	parent.add_child(body)


# --- Grama e flores (MultiMesh) --------------------------------------------

func _spawn_grass() -> void:
	var blade: QuadMesh = QuadMesh.new()
	blade.size = Vector2(0.35, 0.45)
	blade.center_offset = Vector3(0.0, 0.22, 0.0)
	blade.material = _mat_grass_tuft
	var transforms: Array[Transform3D] = []
	for _i: int in grass_tufts:
		var p: Vector3 = _random_point(play_half_extent - 0.5)
		if _is_on_path(p, -0.3):
			continue
		var s: float = _rng.randf_range(0.7, 1.4)
		for k: int in 2:
			var tuft_basis: Basis = Basis(Vector3.UP, _rng.randf() * PI + k * PI * 0.5).scaled(Vector3(s, s, s))
			transforms.append(Transform3D(tuft_basis, p))
	_add_multimesh("GrassTufts", blade, transforms)


func _spawn_flowers() -> void:
	var head: SphereMesh = SphereMesh.new()
	head.radius = 0.07
	head.height = 0.14
	head.radial_segments = 6
	head.rings = 3
	var yellow: Array[Transform3D] = []
	var blue: Array[Transform3D] = []
	for _i: int in flowers:
		var center: Vector3 = _random_point(play_half_extent - 1.0)
		if _is_on_path(center, 0.0):
			continue
		var is_blue: bool = _rng.randf() < 0.4
		for k: int in 4:
			var p: Vector3 = center + Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(0.12, 0.3), _rng.randf_range(-0.6, 0.6))
			if is_blue:
				blue.append(Transform3D(Basis.IDENTITY, p))
			else:
				yellow.append(Transform3D(Basis.IDENTITY, p))
	var head_a: SphereMesh = head.duplicate() as SphereMesh
	head_a.material = _mat_flower_a
	var head_b: SphereMesh = head.duplicate() as SphereMesh
	head_b.material = _mat_flower_b
	_add_multimesh("FlowersYellow", head_a, yellow)
	_add_multimesh("FlowersBlue", head_b, blue)


func _add_multimesh(node_name: String, mesh: Mesh, transforms: Array[Transform3D]) -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i: int in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


# --- Arbustos, pedras e árvores --------------------------------------------

func _spawn_bushes() -> void:
	var root: Node3D = _make_group("Bushes")
	for _i: int in bushes:
		var p: Vector3 = _free_point(play_half_extent - 2.0, 1.0)
		if p.x == INF:
			continue
		var bush: Node3D = Node3D.new()
		bush.position = p
		root.add_child(bush)
		var blobs: int = _rng.randi_range(2, 4)
		for _b: int in blobs:
			var sphere: SphereMesh = SphereMesh.new()
			var r: float = _rng.randf_range(0.35, 0.65)
			sphere.radius = r
			sphere.height = r * 1.6
			sphere.material = _mat_bush
			var mi: MeshInstance3D = MeshInstance3D.new()
			mi.mesh = sphere
			mi.position = Vector3(_rng.randf_range(-0.4, 0.4), r * 0.6, _rng.randf_range(-0.4, 0.4))
			bush.add_child(mi)


func _spawn_rocks() -> void:
	var root: Node3D = _make_group("Rocks")
	for _i: int in rocks:
		var p: Vector3 = _free_point(play_half_extent - 2.0, 1.5)
		if p.x == INF:
			continue
		var rock: Node3D = Node3D.new()
		rock.position = p
		rock.rotation.y = _rng.randf() * TAU
		root.add_child(rock)
		var size: Vector3 = Vector3(_rng.randf_range(0.8, 2.0), _rng.randf_range(0.5, 1.2), _rng.randf_range(0.8, 1.8))
		var box: BoxMesh = BoxMesh.new()
		box.size = size
		box.material = _mat_rock
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = box
		mi.position = Vector3(0.0, size.y * 0.4, 0.0)
		mi.rotation = Vector3(_rng.randf_range(-0.2, 0.2), 0.0, _rng.randf_range(-0.2, 0.2))
		rock.add_child(mi)
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(size.x * 0.9, 2.0, size.z * 0.9)
		_add_static_collider(rock, shape, Vector3(0.0, 1.0, 0.0))


func _spawn_inner_trees() -> void:
	var root: Node3D = _make_group("Trees")
	for _i: int in inner_trees:
		var p: Vector3 = _free_point(play_half_extent - 3.0, 2.0)
		if p.x == INF:
			continue
		_make_tree(root, p, true)


func _spawn_border_trees() -> void:
	# Anel de árvores fora da cerca: preenche a borda e esconde o fim do mapa.
	var root: Node3D = _make_group("BorderTrees")
	for _i: int in border_trees:
		var p: Vector3 = _random_point(outer_half_extent)
		if absf(p.x) < play_half_extent + 1.5 and absf(p.z) < play_half_extent + 1.5:
			continue
		_make_tree(root, p, false)


func _make_tree(parent: Node3D, p: Vector3, with_collision: bool) -> void:
	var tree: Node3D = Node3D.new()
	tree.position = p
	tree.rotation.y = _rng.randf() * TAU
	parent.add_child(tree)
	var scale_f: float = _rng.randf_range(0.8, 1.5)
	var trunk_mesh: CylinderMesh = CylinderMesh.new()
	trunk_mesh.top_radius = 0.18 * scale_f
	trunk_mesh.bottom_radius = 0.28 * scale_f
	trunk_mesh.height = 2.2 * scale_f
	trunk_mesh.radial_segments = 8
	trunk_mesh.material = _mat_trunk
	var trunk: MeshInstance3D = MeshInstance3D.new()
	trunk.mesh = trunk_mesh
	trunk.position = Vector3(0.0, trunk_mesh.height * 0.5, 0.0)
	tree.add_child(trunk)
	var crown_mesh: CylinderMesh = CylinderMesh.new()
	crown_mesh.top_radius = 0.0
	crown_mesh.bottom_radius = 1.4 * scale_f
	crown_mesh.height = 3.2 * scale_f
	crown_mesh.radial_segments = 8
	if _rng.randf() < 0.2:
		crown_mesh.material = _mat_leaves_autumn
	else:
		crown_mesh.material = _mat_leaves
	var crown: MeshInstance3D = MeshInstance3D.new()
	crown.mesh = crown_mesh
	crown.position = Vector3(0.0, trunk_mesh.height + crown_mesh.height * 0.35, 0.0)
	tree.add_child(crown)
	if with_collision:
		var shape: CylinderShape3D = CylinderShape3D.new()
		shape.radius = 0.4 * scale_f
		shape.height = 3.0
		_add_static_collider(tree, shape, Vector3(0.0, 1.5, 0.0))


func _make_group(node_name: String) -> Node3D:
	var n: Node3D = Node3D.new()
	n.name = node_name
	add_child(n)
	return n
