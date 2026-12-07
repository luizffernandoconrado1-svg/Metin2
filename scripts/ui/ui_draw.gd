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


## Ícone de item dentro de `rect`. Usa a textura do item se existir.
static func draw_item_icon(ci: CanvasItem, rect: Rect2, item_data: Resource) -> void:
	if item_data == null:
		return
	var icon: Texture2D = item_data.get("icon") as Texture2D
	if icon != null:
		ci.draw_texture_rect(icon, rect, false)
		return
	var kind: String = str(item_data.get("icon_kind"))
	if kind == "bow":
		var c: Vector2 = rect.get_center()
		var s: float = minf(rect.size.x, rect.size.y)
		# Arco vertical estilizado (madeira escura com detalhes vermelhos).
		ci.draw_arc(c + Vector2(s * 0.12, 0.0), s * 0.4, PI * 0.58, PI * 1.42, 20, Color(0.45, 0.2, 0.08), maxf(3.0, s * 0.1), true)
		ci.draw_arc(c + Vector2(s * 0.12, 0.0), s * 0.4, PI * 0.9, PI * 1.1, 8, Color(0.85, 0.2, 0.15), maxf(3.0, s * 0.12), true)
		var top: Vector2 = c + Vector2(s * 0.12, 0.0) + Vector2(cos(PI * 1.42), sin(PI * 1.42)) * s * 0.4
		var bottom: Vector2 = c + Vector2(s * 0.12, 0.0) + Vector2(cos(PI * 0.58), sin(PI * 0.58)) * s * 0.4
		ci.draw_line(top, bottom, Color(0.95, 0.92, 0.85), maxf(1.0, s * 0.025), true)
	else:
		ci.draw_rect(rect.grow(-rect.size.x * 0.25), Color(0.7, 0.7, 0.7))
