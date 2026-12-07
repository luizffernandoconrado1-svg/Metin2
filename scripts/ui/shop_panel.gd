extends Panel
## Janela de loja de um NPC. Lista os itens à venda com atributos e preço.

signal purchased(item_data: Resource)

const UiDraw = preload("res://scripts/ui/ui_draw.gd")

var _title: Label = null
var _rows: VBoxContainer = null
var _feedback: Label = null
var _player: Node = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	visible = false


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
	_title = _make_label("Loja", 20, Color(1.0, 0.88, 0.55))
	_title.position = Vector2(16.0, 8.0)
	add_child(_title)

	var close_button: Button = Button.new()
	close_button.text = "X"
	close_button.position = Vector2(size.x - 44.0, 8.0)
	close_button.size = Vector2(34.0, 30.0)
	close_button.pressed.connect(close)
	add_child(close_button)

	_rows = VBoxContainer.new()
	_rows.position = Vector2(16.0, 50.0)
	_rows.size = Vector2(size.x - 32.0, size.y - 100.0)
	_rows.add_theme_constant_override("separation", 8)
	add_child(_rows)

	_feedback = _make_label("", 14, Color(1.0, 0.5, 0.4))
	_feedback.position = Vector2(16.0, size.y - 40.0)
	_feedback.size = Vector2(size.x - 32.0, 30.0)
	add_child(_feedback)


func open_shop(shop_title: String, stock: Array) -> void:
	_player = get_tree().get_first_node_in_group("player")
	_title.text = shop_title
	_feedback.text = ""
	for child: Node in _rows.get_children():
		child.queue_free()
	for entry: Variant in stock:
		var item_data: Resource = entry as Resource
		if item_data != null:
			_rows.add_child(_make_row(item_data))
	visible = true


func close() -> void:
	visible = false


func _make_row(item_data: Resource) -> Control:
	var row: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.11, 0.08, 1.0)
	style.border_color = Color(0.55, 0.44, 0.24, 1.0)
	style.set_border_width_all(1)
	style.set_content_margin_all(6.0)
	row.add_theme_stylebox_override("panel", style)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	row.add_child(hbox)

	var icon: Control = Control.new()
	icon.custom_minimum_size = Vector2(56.0, 56.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(_draw_shop_icon.bind(icon, item_data))
	hbox.add_child(icon)

	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(texts)
	texts.add_child(_make_label(str(item_data.get("display_name")), 16, Color(1.0, 0.92, 0.7)))
	var attrs: String = "ATK %d-%d   •   Vel. Atk +%d~%d%%" % [
		int(item_data.get("attack_min")), int(item_data.get("attack_max")),
		int(item_data.get("attack_speed_min")), int(item_data.get("attack_speed_max"))]
	texts.add_child(_make_label(attrs, 13, Color(0.8, 0.9, 1.0)))
	texts.add_child(_make_label("Preço: %d Gold" % int(item_data.get("price")), 13, Color(1.0, 0.84, 0.3)))

	var buy: Button = Button.new()
	buy.text = "Comprar"
	buy.custom_minimum_size = Vector2(96.0, 44.0)
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.pressed.connect(_on_buy_pressed.bind(item_data))
	hbox.add_child(buy)
	return row


func _draw_shop_icon(icon: Control, item_data: Resource) -> void:
	icon.draw_rect(Rect2(Vector2.ZERO, icon.size), Color(0.1, 0.08, 0.06))
	UiDraw.draw_item_icon(icon, Rect2(Vector2(4.0, 4.0), icon.size - Vector2(8.0, 8.0)), item_data)


func _on_buy_pressed(item_data: Resource) -> void:
	if _player == null or not _player.has_method("buy_item"):
		return
	var result: String = _player.call("buy_item", item_data)
	if result.is_empty():
		_feedback.add_theme_color_override("font_color", Color(0.6, 1.0, 0.55))
		_feedback.text = "Comprado: %s" % str(item_data.get("display_name"))
		purchased.emit(item_data)
	else:
		_feedback.add_theme_color_override("font_color", Color(1.0, 0.5, 0.4))
		_feedback.text = result
