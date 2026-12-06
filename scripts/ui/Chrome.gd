extends Control
## Pixel-plate HUD chrome drawn with rects. No StyleBoxTexture, no emoji.
## kinds: plaque, chip, quiet, seal, hp, tick, pip, arena, rule, ribbon

var kind: String = "plaque"
var accent: Color = Color("e6c36a")
var lit: bool = false
var hot: bool = false
var boss_bar: bool = false
var pressed_in: bool = false
var bar_mode: String = "foe"
var _value: float = 1.0

var value: float:
	set(v):
		_value = clampf(v, 0.0, 1.0)
		queue_redraw()
	get:
		return _value

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_lit(on: bool) -> void:
	if lit == on:
		return
	lit = on
	queue_redraw()

func set_hot(on: bool) -> void:
	if hot == on:
		return
	hot = on
	queue_redraw()

func set_boss_bar(on: bool) -> void:
	if boss_bar == on:
		return
	boss_bar = on
	queue_redraw()

func set_pressed_in(on: bool) -> void:
	pressed_in = on
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 4.0 or h < 4.0:
		return
	match kind:
		"chip":
			_window(w, h, true)
		"quiet":
			_quiet(w, h)
		"seal":
			_seal(w, h)
		"hp":
			_hp(w, h)
		"tick":
			_tick(w, h)
		"pip":
			_pip(w, h)
		"arena":
			_arena(w, h)
		"rule":
			_rule(w, h)
		"ribbon":
			_ribbon(w, h)
		_:
			_window(w, h, false)

func _window(w: float, h: float, chip: bool) -> void:
	var ink := Color("100e16")
	var bronze := Color("4a3820")
	draw_rect(Rect2(0, 0, w, h), bronze)
	draw_rect(Rect2(2, 2, w - 4, h - 4), accent)
	draw_rect(Rect2(4, 4, w - 8, h - 8), bronze)
	if w > 14 and h > 14:
		draw_rect(Rect2(6, 6, w - 12, h - 12), ink)
		draw_rect(Rect2(8, 7, w - 16, 1), Color(accent.r, accent.g, accent.b, 0.55))
		draw_rect(Rect2(8, h - 8, w - 16, 1), Color(accent.r, accent.g, accent.b, 0.25))
	if w > 40 and h > 32:
		for p in [Vector2(8, 8), Vector2(w - 12, 8), Vector2(8, h - 12), Vector2(w - 12, h - 12)]:
			draw_rect(Rect2(p, Vector2(4, 4)), accent)
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(2, 2)), Color("fff6d2"))
	if chip and h > 20:
		draw_rect(Rect2(8, 9, 3, h - 18), accent)
	elif not chip and w > 90:
		var cx := floorf(w * 0.5)
		draw_rect(Rect2(cx - 22, 4, 44, 3), accent)
		draw_rect(Rect2(cx - 6, 3, 12, 5), Color("fff6d2"))
		draw_rect(Rect2(cx - 2, 4, 4, 3), accent)

func _quiet(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color("100e16"))
	draw_rect(Rect2(0, 0, w, 2), accent)

func _seal(w: float, h: float) -> void:
	var cut := clampf(minf(w, h) * 0.26, 14.0, 24.0)
	var gold := accent.darkened(0.18) if pressed_in else accent
	var fill := Color("2a2018") if pressed_in else Color("1a1424")
	_oct(Rect2(0, 0, w, h), cut, gold)
	_oct(Rect2(3, 3, w - 6, h - 6), maxf(cut - 3.0, 4.0), Color("4a3820"))
	_oct(Rect2(6, 6, w - 12, h - 12), maxf(cut - 5.0, 3.0), fill)
	draw_rect(Rect2(cut, 8, maxf(w - cut * 2.0, 1.0), 2), Color(gold.r, gold.g, gold.b, 0.65))

func _oct(r: Rect2, cut: float, col: Color) -> void:
	if r.size.x <= cut * 2.0 or r.size.y <= cut * 2.0:
		draw_rect(r, col)
		return
	draw_rect(Rect2(r.position.x + cut, r.position.y, r.size.x - cut * 2.0, r.size.y), col)
	draw_rect(Rect2(r.position.x, r.position.y + cut, r.size.x, r.size.y - cut * 2.0), col)

func _hp(w: float, h: float) -> void:
	var border := Color("8a3030") if boss_bar or hot else Color("6e5428")
	if bar_mode == "hero":
		border = Color("1e6a40")
	draw_rect(Rect2(0, 0, w, h), border)
	draw_rect(Rect2(2, 2, w - 4, h - 4), Color("07060a"))
	var inner_x := 4.0
	var inner_y := 3.0
	var inner_w := w - 8.0
	var inner_h := h - 6.0
	if inner_w < 2.0 or inner_h < 2.0:
		return
	var col := Color("c43038")
	var hi := Color("ffb4aa")
	if bar_mode == "hero":
		col = Color("2fa86a")
		hi = Color("d4ffe6")
		if _value < 0.3:
			col = Color("d98a2b")
			hi = Color("ffe0b0")
	elif hot:
		col = Color("ff3b2e")
		hi = Color("ffe0d4")
	elif boss_bar:
		col = Color("e0232c")
		hi = Color("ff9a90")
	var fill_w := inner_w * _value
	var x := inner_x
	# Chunks scale with the bar so a wide foe bar stays a few bold blocks, not a hairline comb.
	var seg := clampf(inner_w / 14.0, 16.0, 48.0)
	var gap := clampf(seg * 0.16, 2.0, 5.0)
	while x < inner_x + fill_w - 0.4:
		var sw := minf(seg - gap, inner_x + fill_w - x)
		if sw > 0.6:
			draw_rect(Rect2(x, inner_y, sw, inner_h), col)
			var gloss_h := clampf(inner_h * 0.34, 2.0, 6.0)
			draw_rect(Rect2(x, inner_y, sw, gloss_h), hi)
		x += seg
	if _value > 0.03 and _value < 0.99:
		var tip := inner_x + fill_w - 3.0
		draw_rect(Rect2(tip, inner_y, 3.0, inner_h), hi.lightened(0.15))
	var cap := Color("7dffa8") if bar_mode == "hero" else Color("e6c36a")
	draw_rect(Rect2(0, 0, 2, h), cap)
	draw_rect(Rect2(w - 2, 0, 2, h), cap)

func _tick(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color("07060a"))
	var fw := (w - 2.0) * _value
	if fw > 0.5:
		draw_rect(Rect2(1, 1, fw, maxf(h - 2.0, 1.0)), accent)
		if h >= 4.0:
			draw_rect(Rect2(1, 1, fw, 1), accent.lightened(0.35))

func _pip(w: float, h: float) -> void:
	var edge := Color("e6c36a") if lit else Color("7a6238")
	var col := Color("f0d48a") if lit else Color("2c261c")
	draw_rect(Rect2(0, 1, w, h - 2), edge)
	draw_rect(Rect2(1, 2, maxf(w - 2, 1), maxf(h - 4, 1)), col)
	if lit and w > 6:
		draw_rect(Rect2(2, 2, w - 4, 2), Color("fff6d2"))

func _arena(w: float, h: float) -> void:
	var c := accent
	var t := 4.0
	draw_rect(Rect2(0, 0, w, t), c)
	draw_rect(Rect2(0, h - t, w, t), c)
	draw_rect(Rect2(0, 0, t, h), c)
	draw_rect(Rect2(w - t, 0, t, h), c)
	var hi := c.lightened(0.28)
	var L := 26.0
	draw_rect(Rect2(0, 0, L, 6), hi)
	draw_rect(Rect2(0, 0, 6, L), hi)
	draw_rect(Rect2(w - L, 0, L, 6), hi)
	draw_rect(Rect2(w - 6, 0, 6, L), hi)
	draw_rect(Rect2(0, h - 6, L, 6), hi)
	draw_rect(Rect2(0, h - L, 6, L), hi)
	draw_rect(Rect2(w - L, h - 6, L, 6), hi)
	draw_rect(Rect2(w - 6, h - L, 6, L), hi)
	var dim := Color(c.r, c.g, c.b, 0.45)
	draw_rect(Rect2(8, 8, w - 16, 1), dim)
	draw_rect(Rect2(8, h - 9, w - 16, 1), dim)
	draw_rect(Rect2(8, 8, 1, h - 16), dim)
	draw_rect(Rect2(w - 9, 8, 1, h - 16), dim)

## Title divider: stepped gold rule with a centre stud.
func _rule(w: float, h: float) -> void:
	var cy := floorf(h * 0.5) - 1.0
	var cx := floorf(w * 0.5)
	var dim := Color(accent.r, accent.g, accent.b, 0.45)
	draw_rect(Rect2(0, cy, 16, 2), dim)
	draw_rect(Rect2(w - 16, cy, 16, 2), dim)
	draw_rect(Rect2(18, cy, w - 36, 2), accent)
	draw_rect(Rect2(18, cy + 2, w - 36, 2), Color("4a3820"))
	draw_rect(Rect2(cx - 2, cy - 4, 4, 10), accent)
	draw_rect(Rect2(cx - 6, cy - 2, 12, 6), accent)
	draw_rect(Rect2(cx - 2, cy - 2, 4, 4), Color("fff6d2"))

## Banner ribbon for big combat moments (boss intro, victory, defeat): ink plate with
## accent rails top and bottom and swallow-tail ends.
func _ribbon(w: float, h: float) -> void:
	var ink := Color("100e16")
	var tail := 18.0
	draw_rect(Rect2(tail, 0, w - tail * 2.0, h), Color("4a3820"))
	draw_rect(Rect2(tail, 4, w - tail * 2.0, h - 8), ink)
	draw_rect(Rect2(tail, 4, w - tail * 2.0, 2), accent)
	draw_rect(Rect2(tail, h - 6, w - tail * 2.0, 2), accent)
	# stepped swallow tails: darker accent cloth with a V notch that narrows inward
	var steps := 6
	var cw := tail / float(steps)
	var cloth := accent.darkened(0.55)
	var mid := floorf(h * 0.5)
	for i in steps:
		var notch := floorf((h * 0.5 - 6.0) * (1.0 - float(i) / float(steps)) / 2.0) * 2.0
		var x_l := float(i) * cw
		var x_r := w - x_l - cw
		for xx in [x_l, x_r]:
			draw_rect(Rect2(xx, 6, cw, mid - notch - 6), cloth)
			draw_rect(Rect2(xx, mid + notch, cw, h - 6 - mid - notch), cloth)
			draw_rect(Rect2(xx, 6, cw, 2), accent)
			draw_rect(Rect2(xx, h - 8, cw, 2), accent)
	draw_rect(Rect2(tail + 6, 10, 4, 4), accent)
	draw_rect(Rect2(w - tail - 10, 10, 4, 4), accent)
	draw_rect(Rect2(tail + 6, h - 14, 4, 4), accent)
	draw_rect(Rect2(w - tail - 10, h - 14, 4, 4), accent)
