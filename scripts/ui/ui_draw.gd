extends RefCounted
## Funções de desenho compartilhadas pela HUD (ícones e cooldown).


## Desenha um "relógio" de cooldown (fatia escura) sobre um círculo.
static func draw_cooldown_pie(ci: CanvasItem, center: Vector2, radius: float, ratio: float, color: Color) -> void:
	if ratio <= 0.0:
		return
	var segments: int = 32
	var points: PackedVector2Array = PackedVector2Array()
	points.append(center)
	for i: int in segments + 1:
		var a: float = -PI * 0.5 + TAU * ratio * float(i) / float(segments)
		points.append(center + Vector2(cos(a), sin(a)) * radius)
	ci.draw_colored_polygon(points, color)


## Ícone de arco e flecha centrado em `center` com tamanho `s`.
static func draw_bow_icon(ci: CanvasItem, center: Vector2, s: float, color: Color) -> void:
	var bow_center: Vector2 = center + Vector2(-s * 0.25, 0.0)
	ci.draw_arc(bow_center, s * 0.5, -PI * 0.42, PI * 0.42, 20, color, maxf(2.0, s * 0.09), true)
	var top: Vector2 = bow_center + Vector2(cos(-PI * 0.42), sin(-PI * 0.42)) * s * 0.5
	var bottom: Vector2 = bow_center + Vector2(cos(PI * 0.42), sin(PI * 0.42)) * s * 0.5
	ci.draw_line(top, bottom, Color(1.0, 1.0, 1.0, 0.9), maxf(1.0, s * 0.03), true)
	var tail: Vector2 = center + Vector2(-s * 0.45, 0.0)
	var tip: Vector2 = center + Vector2(s * 0.55, 0.0)
	ci.draw_line(tail, tip, color, maxf(1.5, s * 0.05), true)
	var head: PackedVector2Array = PackedVector2Array([tip + Vector2(s * 0.12, 0.0), tip + Vector2(-s * 0.06, -s * 0.09), tip + Vector2(-s * 0.06, s * 0.09)])
	ci.draw_colored_polygon(head, Color(0.9, 0.3, 0.2))
