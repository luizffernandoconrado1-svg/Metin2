extends Panel
## Um espaço do inventário (bolsa ou ARMA). Suporta arrastar e soltar
## (mouse e toque), clique para ver detalhes e duplo clique para equipar.

signal slot_clicked(kind: String, index: int)
signal slot_double_clicked(kind: String, index: int)
signal item_dropped(from_kind: String, from_index: int, to_kind: String, to_index: int)

const UiDraw = preload("res://scripts/ui/ui_draw.gd")

var slot_kind: String = "bag"
var slot_index: int = 0
## ItemInstance (ou null) mostrado neste espaço.
var item: RefCounted = null
## Função que diz se um drop é válido: func(from_kind, from_index, to_kind, to_index) -> bool
var can_drop_check: Callable = Callable()
var selected: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(56.0, 56.0)


func set_item(value: RefCounted) -> void:
	item = value
	tooltip_text = "" if item == null else str(item.call("describe"))
	queue_redraw()


func _item_data() -> Resource:
	if item == null:
		return null
	return item.get("data") as Resource


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.double_click:
				slot_double_clicked.emit(slot_kind, slot_index)
			else:
				slot_clicked.emit(slot_kind, slot_index)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == null:
		return null
	var preview: Control = Control.new()
	preview.size = Vector2(56.0, 56.0)
	preview.modulate = Color(1.0, 1.0, 1.0, 0.85)
	var data: Resource = _item_data()
	preview.draw.connect(func() -> void: UiDraw.draw_item_icon(preview, Rect2(Vector2(-28.0, -28.0), Vector2(56.0, 56.0)), data))
	set_drag_preview(preview)
	return {"inventory_item": true, "kind": slot_kind, "index": slot_index}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = data
	if not d.has("inventory_item"):
		return false
	if not can_drop_check.is_valid():
		return true
	var ok: bool = can_drop_check.call(str(d["kind"]), int(d["index"]), slot_kind, slot_index)
	return ok


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var d: Dictionary = data
	item_dropped.emit(str(d["kind"]), int(d["index"]), slot_kind, slot_index)


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	var is_weapon_slot: bool = slot_kind == "weapon"
	var bg: Color = Color(0.13, 0.1, 0.08, 1.0)
	if is_weapon_slot:
		bg = Color(0.2, 0.12, 0.08, 1.0)
	draw_rect(r, bg)
	var border: Color = Color(0.55, 0.44, 0.24, 1.0)
	if selected:
		border = Color(1.0, 0.9, 0.45, 1.0)
	draw_rect(r, border, false, 3.0 if selected or is_weapon_slot else 2.0)
	var data: Resource = _item_data()
	if data != null:
		UiDraw.draw_item_icon(self, r.grow(-6.0), data)
	elif is_weapon_slot:
		# Silhueta apagada indicando onde soltar a arma.
		UiDraw.draw_bow_icon(self, r.get_center(), size.x * 0.55, Color(1.0, 1.0, 1.0, 0.18))
		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(0.0, size.y - 6.0), "ARMA", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(1.0, 0.9, 0.65, 0.6))
