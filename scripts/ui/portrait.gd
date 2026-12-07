extends Control
## Retrato do personagem (placeholder desenhado). Troque por um TextureRect
## com a arte do personagem quando houver.

var level: int = 1:
	set(value):
		level = value
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 2.0
	draw_circle(c, r, Color(0.18, 0.28, 0.14))
	# Silhueta encapuzada do arqueiro.
	draw_circle(c + Vector2(0.0, r * 0.55), r * 0.62, Color(0.22, 0.4, 0.2))
	var hood: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -r * 0.75),
		c + Vector2(r * 0.42, r * 0.1),
		c + Vector2(-r * 0.42, r * 0.1),
	])
	draw_colored_polygon(hood, Color(0.16, 0.32, 0.15))
	draw_circle(c + Vector2(0.0, -r * 0.05), r * 0.24, Color(0.93, 0.76, 0.6))
	draw_arc(c, r, 0.0, TAU, 64, Color(0.85, 0.68, 0.35), 3.0, true)
	# Selo de nível.
	var badge: Vector2 = c + Vector2(r * 0.68, r * 0.68)
	draw_circle(badge, 13.0, Color(0.1, 0.08, 0.05))
	draw_arc(badge, 13.0, 0.0, TAU, 32, Color(0.85, 0.68, 0.35), 2.0, true)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, badge + Vector2(-13.0, 5.0), str(level), HORIZONTAL_ALIGNMENT_CENTER, 26.0, 14, Color(1.0, 0.92, 0.65))
