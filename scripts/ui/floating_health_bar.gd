extends Node3D
## Barra de vida flutuante: um Node3D que projeta um pequeno Control 2D
## acima da cabeça da entidade. Basta chamar set_values() e set_title().

@export var bar_size: Vector2 = Vector2(64.0, 7.0)
@export var fill_color: Color = Color(0.85, 0.15, 0.15)
@export var title_color: Color = Color(1.0, 0.85, 0.55)
@export var show_title: bool = true

var _root: Control
var _fill: ColorRect
var _title: Label


func _ready() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.size = bar_size
	add_child(_root)

	var border: ColorRect = ColorRect.new()
	border.color = Color(0.0, 0.0, 0.0, 0.8)
	border.position = Vector2(-1.0, -1.0)
	border.size = bar_size + Vector2(2.0, 2.0)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(border)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.2, 0.05, 0.05, 0.9)
	bg.size = bar_size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)

	_fill = ColorRect.new()
	_fill.color = fill_color
	_fill.size = bar_size
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fill)

	_title = Label.new()
	_title.visible = show_title
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position = Vector2(-70.0, -22.0)
	_title.size = Vector2(bar_size.x + 140.0, 18.0)
	_title.add_theme_font_size_override("font_size", 13)
	_title.add_theme_color_override("font_color", title_color)
	_title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	_title.add_theme_constant_override("outline_size", 4)
	_root.add_child(_title)


func set_values(current: int, maximum: int) -> void:
	if _fill == null:
		return
	var ratio: float = 0.0
	if maximum > 0:
		ratio = clampf(float(current) / float(maximum), 0.0, 1.0)
	_fill.size = Vector2(bar_size.x * ratio, bar_size.y)


func set_title(text: String) -> void:
	if _title != null:
		_title.text = text


func _process(_delta: float) -> void:
	if _root == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree() or camera.is_position_behind(global_position):
		_root.visible = false
		return
	_root.visible = true
	var screen_pos: Vector2 = camera.unproject_position(global_position)
	_root.position = screen_pos - Vector2(bar_size.x * 0.5, bar_size.y)
