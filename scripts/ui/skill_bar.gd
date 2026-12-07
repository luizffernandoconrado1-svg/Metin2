extends Control
## Barra de habilidades (rodapé). Slot 1 = Disparo (ataque básico) com
## cooldown; slots 2-4 = espaços reservados para futuras habilidades.
## Clicar/tocar no slot 1 também ataca.

const UiDraw = preload("res://scripts/ui/ui_draw.gd")

@export var slot_count: int = 4
@export var slot_size: float = 56.0
@export var slot_gap: float = 10.0

var _player: Node = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_delta: float) -> void:
	queue_redraw()


func _get_player() -> Node:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	return _player


func _slot_rect(index: int) -> Rect2:
	var total: float = slot_count * slot_size + (slot_count - 1) * slot_gap
	var x: float = (size.x - total) * 0.5 + index * (slot_size + slot_gap)
	var y: float = (size.y - slot_size) * 0.5
	return Rect2(x, y, slot_size, slot_size)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _slot_rect(0).has_point(mb.position):
			var p: Node = _get_player()
			if p != null:
				p.call("try_attack")
			accept_event()


func _draw() -> void:
	var panel: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(panel, Color(0.07, 0.06, 0.05, 0.8))
	draw_rect(panel, Color(0.75, 0.6, 0.3, 1.0), false, 2.0)
	var font: Font = ThemeDB.fallback_font
	for i: int in slot_count:
		var r: Rect2 = _slot_rect(i)
		draw_rect(r, Color(0.16, 0.13, 0.1, 1.0))
		draw_rect(r, Color(0.6, 0.48, 0.25, 1.0), false, 2.0)
		if i == 0:
			draw_rect(r.grow(-3.0), Color(0.45, 0.12, 0.08, 1.0))
			UiDraw.draw_bow_icon(self, r.get_center(), slot_size * 0.7, Color(0.98, 0.88, 0.6))
			var p: Node = _get_player()
			if p != null and p.has_method("get_cooldown_ratio"):
				var ratio: float = p.call("get_cooldown_ratio")
				if ratio > 0.0:
					var h: float = r.size.y * ratio
					draw_rect(Rect2(r.position.x, r.end.y - h, r.size.x, h), Color(0.0, 0.0, 0.0, 0.55))
		else:
			# Espaço reservado (cadeado simples).
			var c: Vector2 = r.get_center()
			draw_rect(Rect2(c.x - 9.0, c.y - 2.0, 18.0, 14.0), Color(0.45, 0.4, 0.32, 0.8))
			draw_arc(c + Vector2(0.0, -2.0), 6.0, PI, TAU, 12, Color(0.45, 0.4, 0.32, 0.8), 2.5, true)
		var key_text: String = "Espaço" if i == 0 else str(i + 1)
		draw_string_outline(font, r.position + Vector2(3.0, 13.0), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, 3, Color(0.0, 0.0, 0.0, 1.0))
		draw_string(font, r.position + Vector2(3.0, 13.0), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(1.0, 0.92, 0.7))
