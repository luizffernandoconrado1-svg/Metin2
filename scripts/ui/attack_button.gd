extends Control
## Botão de ataque na tela (multitoque). Segurar = ataque contínuo
## respeitando o cooldown. Mostra o cooldown como um "relógio".
## O jogador o encontra pelo grupo "attack_button" e lê `is_held`.

signal attack_pressed

const UiDraw = preload("res://scripts/ui/ui_draw.gd")

@export var radius: float = 70.0
@export var label_text: String = "Atacar"

var is_held: bool = false
var _touch_index: int = -1
var _player: Node = null


func _ready() -> void:
	add_to_group("attack_button")
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_delta: float) -> void:
	queue_redraw()


func _center() -> Vector2:
	return size * 0.5


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if _touch_index == -1 and _hit(touch.position):
				_touch_index = touch.index
				is_held = true
				_trigger_attack()
				get_viewport().set_input_as_handled()
		elif touch.index == _touch_index:
			_touch_index = -1
			is_held = false
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_touch_index = -1
		is_held = false


func _hit(screen_pos: Vector2) -> bool:
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * screen_pos
	return local.distance_to(_center()) <= radius


func _trigger_attack() -> void:
	attack_pressed.emit()
	var p: Node = _get_player()
	if p != null:
		p.call("try_attack")


func _get_player() -> Node:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	return _player


func _draw() -> void:
	var c: Vector2 = _center()
	var pressed_scale: float = 0.94 if is_held else 1.0
	var r: float = radius * pressed_scale
	draw_circle(c, r, Color(0.45, 0.08, 0.06, 0.8))
	draw_circle(c, r * 0.82, Color(0.62, 0.14, 0.1, 0.85))
	draw_arc(c, r, 0.0, TAU, 64, Color(0.9, 0.72, 0.38, 1.0), 4.0, true)
	UiDraw.draw_bow_icon(self, c, r * 0.9, Color(0.98, 0.88, 0.6))

	var p: Node = _get_player()
	if p != null and p.has_method("get_cooldown_ratio"):
		var ratio: float = p.call("get_cooldown_ratio")
		UiDraw.draw_cooldown_pie(self, c, r, ratio, Color(0.0, 0.0, 0.0, 0.55))

	var font: Font = ThemeDB.fallback_font
	draw_string_outline(font, Vector2(c.x - r, c.y + r + 18.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 15, 4, Color(0.0, 0.0, 0.0, 1.0))
	draw_string(font, Vector2(c.x - r, c.y + r + 18.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 15, Color(1.0, 0.9, 0.65))
