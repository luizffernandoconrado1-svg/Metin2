extends Control
## Joystick virtual para mobile (multitoque).
## IMPORTANTE: sem class_name de propósito, para não conflitar com classes
## nativas da Godot 4.7. O jogador o encontra pelo grupo "move_joystick".
## No PC, funciona com o mouse graças a emulate_touch_from_mouse.

@export var base_radius: float = 80.0
@export var knob_radius: float = 34.0
@export_range(0.0, 0.9) var dead_zone: float = 0.15
@export var base_color: Color = Color(0.05, 0.05, 0.05, 0.4)
@export var ring_color: Color = Color(0.85, 0.68, 0.35, 0.8)
@export var knob_color: Color = Color(0.95, 0.85, 0.6, 0.85)

var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var _output: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("move_joystick")
	mouse_filter = Control.MOUSE_FILTER_STOP


## Vetor de saída normalizado (-1..1). Y positivo = para baixo na tela.
func get_vector() -> Vector2:
	return _output


func is_active() -> bool:
	return _touch_index != -1


func _center() -> Vector2:
	return size * 0.5


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if _touch_index == -1 and get_global_rect().has_point(touch.position):
				_touch_index = touch.index
				_update_knob(touch.position)
				get_viewport().set_input_as_handled()
		elif touch.index == _touch_index:
			_reset()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_knob(drag.position)
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_reset()


func _update_knob(screen_pos: Vector2) -> void:
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * screen_pos
	var offset: Vector2 = (local - _center()).limit_length(base_radius)
	_knob_offset = offset
	var out: Vector2 = offset / base_radius
	if out.length() < dead_zone:
		out = Vector2.ZERO
	_output = out
	queue_redraw()


func _reset() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	_output = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = _center()
	draw_circle(c, base_radius, base_color)
	draw_arc(c, base_radius, 0.0, TAU, 64, ring_color, 3.0, true)
	draw_arc(c, base_radius * 0.55, 0.0, TAU, 48, Color(ring_color, 0.25), 2.0, true)
	draw_circle(c + _knob_offset, knob_radius, knob_color)
	draw_arc(c + _knob_offset, knob_radius, 0.0, TAU, 40, Color(0.3, 0.2, 0.1, 0.9), 2.0, true)
