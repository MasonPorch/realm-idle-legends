extends Control
## Vector icons drawn with _draw (crisp at any size, no emoji, no texture atlases).
## kinds: coin gem ticket essence marks sword heroes bolt shield trophy bag cog lock heart
##        clock skull crown star check play plus scroll door hourglass up glove cloak

var kind: String = "coin"
var color: Color = Color.WHITE

static func make(k: String, col: Color, px: int = 34) -> Control:
	var ic: Control = load("res://scripts/ui/Icon.gd").new()
	ic.kind = k
	ic.color = col
	ic.custom_minimum_size = Vector2(px, px)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic

func set_kind(k: String, col: Color) -> void:
	kind = k
	color = col
	queue_redraw()

func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var o: Vector2 = (size - Vector2(s, s)) * 0.5
	var c: Vector2 = o + Vector2(s, s) * 0.5
	var r: float = s * 0.5
	var dark: Color = color.darkened(0.45)
	var lw: float = maxf(2.0, s * 0.09)
	match kind:
		"coin":
			draw_circle(c, r * 0.92, dark)
			draw_circle(c, r * 0.8, color)
			draw_arc(c, r * 0.55, 0, TAU, 24, dark, lw * 0.7, true)
		"gem":
			var pts := PackedVector2Array([c + Vector2(0, -r * 0.9), c + Vector2(r * 0.8, -r * 0.2), c + Vector2(0, r * 0.9), c + Vector2(-r * 0.8, -r * 0.2)])
			draw_colored_polygon(pts, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.9), c + Vector2(r * 0.8, -r * 0.2), c + Vector2(0, -r * 0.05)]), color.lightened(0.35))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), dark, lw * 0.6, true)
		"ticket":
			var rc := Rect2(c - Vector2(r * 0.9, r * 0.55), Vector2(r * 1.8, r * 1.1))
			draw_rect(rc, color)
			draw_line(c + Vector2(r * 0.3, -r * 0.5), c + Vector2(r * 0.3, r * 0.5), dark, lw * 0.6)
			draw_circle(c + Vector2(-r * 0.3, 0), r * 0.18, dark)
		"essence":
			draw_colored_polygon(_teardrop(c, r), color)
			draw_circle(c + Vector2(-r * 0.2, r * 0.25), r * 0.16, color.lightened(0.5))
		"marks", "star":
			draw_colored_polygon(_star(c, r * 0.95, r * 0.42, 5), color)
		"sword":
			draw_line(c + Vector2(-r * 0.7, r * 0.7), c + Vector2(r * 0.75, -r * 0.75), color, lw * 1.3)
			draw_line(c + Vector2(-r * 0.62, r * 0.18), c + Vector2(-r * 0.18, r * 0.62), color, lw * 1.2)
			draw_line(c + Vector2(r * 0.7, r * 0.7), c + Vector2(-r * 0.75, -r * 0.75), color.darkened(0.15), lw * 1.3)
			draw_line(c + Vector2(r * 0.62, r * 0.18), c + Vector2(r * 0.18, r * 0.62), color.darkened(0.15), lw * 1.2)
		"heroes":
			draw_circle(c + Vector2(0, -r * 0.38), r * 0.34, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.75, r * 0.9), c + Vector2(-r * 0.55, r * 0.05), c + Vector2(r * 0.55, r * 0.05), c + Vector2(r * 0.75, r * 0.9)]), color)
		"bolt":
			draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.15, -r * 0.95), c + Vector2(-r * 0.55, r * 0.12), c + Vector2(-r * 0.02, r * 0.12), c + Vector2(-r * 0.2, r * 0.95), c + Vector2(r * 0.55, -r * 0.15), c + Vector2(r * 0.02, -r * 0.15)]), color)
		"shield":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.9), c + Vector2(r * 0.78, -r * 0.6), c + Vector2(r * 0.65, r * 0.3), c + Vector2(0, r * 0.95), c + Vector2(-r * 0.65, r * 0.3), c + Vector2(-r * 0.78, -r * 0.6)]), color)
			draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.6), dark, lw * 0.7)
		"trophy":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.8), c + Vector2(r * 0.6, -r * 0.8), c + Vector2(r * 0.4, r * 0.05), c + Vector2(-r * 0.4, r * 0.05)]), color)
			draw_rect(Rect2(c + Vector2(-r * 0.1, 0), Vector2(r * 0.2, r * 0.5)), color)
			draw_rect(Rect2(c + Vector2(-r * 0.45, r * 0.5), Vector2(r * 0.9, r * 0.3)), color)
			draw_arc(c + Vector2(-r * 0.6, -r * 0.45), r * 0.28, PI * 0.5, PI * 1.5, 12, color, lw * 0.8)
			draw_arc(c + Vector2(r * 0.6, -r * 0.45), r * 0.28, -PI * 0.5, PI * 0.5, 12, color, lw * 0.8)
		"bag":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.75, -r * 0.3), c + Vector2(r * 0.75, -r * 0.3), c + Vector2(r * 0.85, r * 0.9), c + Vector2(-r * 0.85, r * 0.9)]), color)
			draw_arc(c + Vector2(0, -r * 0.3), r * 0.38, PI, TAU, 16, color, lw)
		"cog":
			for i in 8:
				var a: float = TAU * float(i) / 8.0
				draw_line(c + Vector2(cos(a), sin(a)) * r * 0.5, c + Vector2(cos(a), sin(a)) * r * 0.92, color, lw * 1.8)
			draw_circle(c, r * 0.62, color)
			draw_circle(c, r * 0.26, dark)
		"lock":
			draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.1), Vector2(r * 1.24, r * 0.95)), color)
			draw_arc(c + Vector2(0, -r * 0.1), r * 0.4, PI, TAU, 16, color, lw)
		"heart":
			draw_circle(c + Vector2(-r * 0.36, -r * 0.2), r * 0.42, color)
			draw_circle(c + Vector2(r * 0.36, -r * 0.2), r * 0.42, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.76, -r * 0.05), c + Vector2(r * 0.76, -r * 0.05), c + Vector2(0, r * 0.85)]), color)
		"clock", "hourglass":
			draw_arc(c, r * 0.8, 0, TAU, 28, color, lw, true)
			draw_line(c, c + Vector2(0, -r * 0.5), color, lw)
			draw_line(c, c + Vector2(r * 0.38, 0), color, lw)
		"skull":
			draw_circle(c + Vector2(0, -r * 0.12), r * 0.7, color)
			draw_rect(Rect2(c + Vector2(-r * 0.4, r * 0.3), Vector2(r * 0.8, r * 0.5)), color)
			draw_circle(c + Vector2(-r * 0.28, -r * 0.1), r * 0.18, dark)
			draw_circle(c + Vector2(r * 0.28, -r * 0.1), r * 0.18, dark)
		"crown":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.85, r * 0.6), c + Vector2(-r * 0.85, -r * 0.5), c + Vector2(-r * 0.4, r * 0.0), c + Vector2(0, -r * 0.7), c + Vector2(r * 0.4, 0), c + Vector2(r * 0.85, -r * 0.5), c + Vector2(r * 0.85, r * 0.6)]), color)
		"check":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.6, 0), c + Vector2(-r * 0.15, r * 0.5), c + Vector2(r * 0.7, -r * 0.55)]), color, lw * 1.4, true)
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.45, -r * 0.7), c + Vector2(r * 0.7, 0), c + Vector2(-r * 0.45, r * 0.7)]), color)
		"plus", "up":
			if kind == "up":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.85), c + Vector2(r * 0.75, r * 0.05), c + Vector2(r * 0.28, r * 0.05), c + Vector2(r * 0.28, r * 0.8), c + Vector2(-r * 0.28, r * 0.8), c + Vector2(-r * 0.28, r * 0.05), c + Vector2(-r * 0.75, r * 0.05)]), color)
			else:
				draw_line(c + Vector2(-r * 0.7, 0), c + Vector2(r * 0.7, 0), color, lw * 1.6)
				draw_line(c + Vector2(0, -r * 0.7), c + Vector2(0, r * 0.7), color, lw * 1.6)
		"scroll":
			draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.8), Vector2(r * 1.2, r * 1.6)), color)
			for i in 3:
				draw_line(c + Vector2(-r * 0.35, -r * 0.4 + i * r * 0.4), c + Vector2(r * 0.35, -r * 0.4 + i * r * 0.4), dark, lw * 0.6)
		"door":
			draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.35), Vector2(r * 1.2, r * 1.25)), color)
			draw_circle(c + Vector2(0, -r * 0.35), r * 0.6, color)
			draw_circle(c + Vector2(r * 0.3, r * 0.3), r * 0.1, dark)
		"glove":
			draw_rect(Rect2(c + Vector2(-r * 0.5, -r * 0.2), Vector2(r * 1.0, r * 0.9)), color)
			for i in 4:
				draw_rect(Rect2(c + Vector2(-r * 0.5 + float(i) * r * 0.26, -r * 0.8), Vector2(r * 0.2, r * 0.65)), color)
			draw_rect(Rect2(c + Vector2(r * 0.5, -r * 0.05), Vector2(r * 0.3, r * 0.35)), color)
			draw_rect(Rect2(c + Vector2(-r * 0.55, r * 0.55), Vector2(r * 1.1, r * 0.25)), dark)
		"cloak":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.8), c + Vector2(r * 0.3, -r * 0.8), c + Vector2(r * 0.85, r * 0.9), c + Vector2(-r * 0.85, r * 0.9)]), color)
			draw_circle(c + Vector2(0, -r * 0.7), r * 0.22, dark)
			draw_line(c + Vector2(0, -r * 0.45), c + Vector2(0, r * 0.85), dark, lw * 0.6)
		_:
			draw_circle(c, r * 0.6, color)

func _star(c: Vector2, ro: float, ri: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var a: float = -PI / 2.0 + PI * float(i) / float(n)
		var rr: float = ro if i % 2 == 0 else ri
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts

func _teardrop(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(c + Vector2(0, -r * 0.95))
	for i in 17:
		var a: float = -PI * 0.15 + PI * 1.3 * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * r * 0.6, sin(a) * r * 0.6 + r * 0.25))
	return pts
