extends RefCounted
## Texto flutuante 3D (dano, XP, Gold, level up).
## Uso: const FloatingText = preload("res://scripts/fx/floating_text.gd")
##      FloatingText.spawn(get_tree().current_scene, pos, "-10", Color.RED)


static func spawn(parent: Node, world_pos: Vector3, text: String, color: Color, font_size: int = 56) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var label: Label3D = Label3D.new()
	label.text = text
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = font_size
	label.outline_size = 14
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	label.pixel_size = 0.008
	parent.add_child(label)
	label.global_position = world_pos
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position", world_pos + Vector3(0.0, 1.3, 0.0), 0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)
