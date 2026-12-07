extends Panel
## Janela de inventário: espaço ARMA + bolsa em grade + atributos.
## Arraste um item da bolsa até ARMA para equipar (ou toque duas vezes nele).

const SlotScript = preload("res://scripts/ui/inventory_slot.gd")
const InventoryScript = preload("res://scripts/player/inventory.gd")

@export var columns: int = 5
@export var slot_size: float = 54.0

var _player: Node = null
var _inventory: InventoryScript = null
var _weapon_slot: SlotScript = null
var _bag_slots: Array[SlotScript] = []
var _stats_label: Label = null
var _info_label: Label = null
var _selected_kind: String = ""
var _selected_index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	visible = false
	_bind_player.call_deferred()


func _bind_player() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	_inventory = _player.get_node_or_null("Inventory") as InventoryScript
	if _inventory == null:
		return
	_inventory.changed.connect(refresh)
	_player.connect("stats_changed", refresh)
	refresh()


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	label.add_theme_constant_override("outline_size", 3)
	return label


func _build() -> void:
	var title: Label = _make_label("Inventário", 20, Color(1.0, 0.88, 0.55))
	title.position = Vector2(16.0, 8.0)
	add_child(title)

	var close_button: Button = Button.new()
	close_button.text = "X"
	close_button.position = Vector2(size.x - 44.0, 8.0)
	close_button.size = Vector2(34.0, 30.0)
	close_button.pressed.connect(close)
	add_child(close_button)

	var equip_title: Label = _make_label("Equipamento", 14, Color(0.9, 0.82, 0.6))
	equip_title.position = Vector2(16.0, 48.0)
	add_child(equip_title)

	_weapon_slot = SlotScript.new()
	_weapon_slot.slot_kind = InventoryScript.KIND_WEAPON
	_weapon_slot.slot_index = 0
	_weapon_slot.position = Vector2(30.0, 74.0)
	_weapon_slot.size = Vector2(84.0, 84.0)
	_connect_slot(_weapon_slot)
	add_child(_weapon_slot)

	_stats_label = _make_label("", 13, Color(0.92, 0.92, 0.88))
	_stats_label.position = Vector2(14.0, 168.0)
	_stats_label.size = Vector2(140.0, 110.0)
	add_child(_stats_label)

	var bag_title: Label = _make_label("Bolsa", 14, Color(0.9, 0.82, 0.6))
	bag_title.position = Vector2(170.0, 48.0)
	add_child(bag_title)

	var grid: GridContainer = GridContainer.new()
	grid.columns = columns
	grid.position = Vector2(170.0, 74.0)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	var bag_count: int = 20
	for i: int in bag_count:
		var slot: SlotScript = SlotScript.new()
		slot.slot_kind = InventoryScript.KIND_BAG
		slot.slot_index = i
		slot.custom_minimum_size = Vector2(slot_size, slot_size)
		_connect_slot(slot)
		grid.add_child(slot)
		_bag_slots.append(slot)

	_info_label = _make_label("", 13, Color(0.95, 0.92, 0.8))
	_info_label.position = Vector2(16.0, size.y - 92.0)
	_info_label.size = Vector2(size.x - 32.0, 84.0)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_info_label)


func _connect_slot(slot: SlotScript) -> void:
	slot.can_drop_check = _can_drop
	slot.item_dropped.connect(_on_item_dropped)
	slot.slot_clicked.connect(_on_slot_clicked)
	slot.slot_double_clicked.connect(_on_slot_double_clicked)


func open() -> void:
	visible = true
	refresh()


func close() -> void:
	visible = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func refresh() -> void:
	if _inventory == null:
		return
	# A bolsa pode ter tamanho diferente do número de espaços desenhados.
	for i: int in _bag_slots.size():
		var slot: SlotScript = _bag_slots[i]
		slot.visible = i < _inventory.bag.size()
		slot.set_item(_inventory.get_item(InventoryScript.KIND_BAG, i))
		slot.selected = _selected_kind == InventoryScript.KIND_BAG and _selected_index == i
	_weapon_slot.set_item(_inventory.weapon)
	_weapon_slot.selected = _selected_kind == InventoryScript.KIND_WEAPON

	var base_damage: int = int(_player.get("damage"))
	var text: String = "ATK base: %d\n" % base_damage
	if _inventory.weapon != null:
		var weapon_data: Resource = _inventory.weapon.data
		text += "ATK arco: %d - %d\n" % [int(weapon_data.get("attack_min")), int(weapon_data.get("attack_max"))]
		text += "Vel. Atk: +%d%%\n" % _inventory.weapon.attack_speed_bonus
	else:
		text += "Sem arma equipada\n"
	text += "Gold: %d" % int(_player.get("gold"))
	_stats_label.text = text
	_update_info()


func select_slot(kind: String, index: int) -> void:
	_selected_kind = kind
	_selected_index = index
	refresh()


func _update_info() -> void:
	var item: RefCounted = null
	if _inventory != null and not _selected_kind.is_empty():
		item = _inventory.get_item(_selected_kind, _selected_index)
	if item != null:
		var hint: String = "\n(Arraste até ARMA ou toque 2x para equipar)"
		if _selected_kind == InventoryScript.KIND_WEAPON:
			hint = "\n(Equipado. Arraste para a bolsa ou toque 2x para tirar)"
		_info_label.text = str(item.call("describe")).replace("\n", "  •  ") + hint
	elif _inventory != null and _inventory.weapon == null and _bag_has_items():
		_info_label.text = "Arraste o arco da bolsa para o espaço ARMA para equipar."
	else:
		_info_label.text = "Toque em um item para ver os atributos."


func _bag_has_items() -> bool:
	for entry: Variant in _inventory.bag:
		if entry != null:
			return true
	return false


func _can_drop(from_kind: String, from_index: int, to_kind: String, to_index: int) -> bool:
	if _inventory == null:
		return false
	return _inventory.can_move(from_kind, from_index, to_kind, to_index)


func _on_item_dropped(from_kind: String, from_index: int, to_kind: String, to_index: int) -> void:
	if _inventory != null and _inventory.move(from_kind, from_index, to_kind, to_index):
		select_slot(to_kind, to_index)


func _on_slot_clicked(kind: String, index: int) -> void:
	select_slot(kind, index)


func _on_slot_double_clicked(kind: String, index: int) -> void:
	if _inventory == null:
		return
	if _inventory.quick_use(kind, index):
		if kind == InventoryScript.KIND_BAG:
			select_slot(InventoryScript.KIND_WEAPON, 0)
		else:
			select_slot("", -1)
