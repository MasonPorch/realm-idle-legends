extends StyleBox
## Pixel-plate StyleBox. Drawn with flat rects on the canvas item, no textures, no
## rounded corners, no anti-aliasing. It is the same visual language as the combat HUD
## plates in Chrome.gd, so every panel, card, button, bar and toast in the game reads as
## one set of chrome.
##
## kinds:
##   window  framed plate: bronze / accent / bronze rings, ink fill, corner rivets (modals, title)
##   card    quieter framed plate for tab cards (rivets, muted accent)
##   row     list row: 2 px bronze frame, 2 px inner rule, flat fill
##   box     generic square box (fill + stepped border)
##   button  bevelled pixel button: ink outline with notched corners, a dark bronze frame,
##           lit top/left edges, a 4 px lip and corner rivets
##   plaque  HUD-plaque button (title FIGHT): bronze / gold / bronze rings, ink well, rivets
##           and a centre stud, exactly the Chrome.gd plaque; pressed sinks 2 px
##   inset   sunken well (bars, slider track)
##   bar     progress fill with a 2 px highlight
##   tab     active tab plate (gold cap on top)
##   strip   full-width bar (tab bar) with a bronze rail along the top

var kind: String = "box"
var fill: Color = Color("100e16")
var edge: Color = Color("4a3820")
var accent: Color = Color("e6c36a")
var border_px: int = 2
var notch: bool = false
var pressed_in: bool = false
var rivets: bool = true

const INK := Color("0c0a10")
const BRONZE := Color("4a3820")
const SHINE := Color("fff6d2")

func _r(ci: RID, x: float, y: float, w: float, h: float, c: Color) -> void:
	if w <= 0.0 or h <= 0.0 or c.a <= 0.0:
		return
	RenderingServer.canvas_item_add_rect(ci, Rect2(x, y, w, h), c)

func _draw(ci: RID, rect: Rect2) -> void:
	var x: float = floorf(rect.position.x)
	var y: float = floorf(rect.position.y)
	var w: float = floorf(rect.size.x)
	var h: float = floorf(rect.size.y)
	if w < 4.0 or h < 4.0:
		return
	match kind:
		"window":
			_window(ci, x, y, w, h, true)
		"card":
			_window(ci, x, y, w, h, false)
		"row":
			_row(ci, x, y, w, h)
		"button":
			_button(ci, x, y, w, h)
		"plaque":
			_plaque_button(ci, x, y, w, h)
		"inset":
			_inset(ci, x, y, w, h)
		"bar":
			_bar(ci, x, y, w, h)
		"tab":
			_tab(ci, x, y, w, h)
		"strip":
			_strip(ci, x, y, w, h)
		_:
			_box(ci, x, y, w, h)

## Stepped frame: a 2 px ring with the four corner pixels knocked out, so the box reads as
## pixel art instead of a vector rectangle.
func _ring(ci: RID, x: float, y: float, w: float, h: float, t: float, c: Color, cut: bool) -> void:
	var o: float = t if cut else 0.0
	_r(ci, x + o, y, w - o * 2.0, t, c)
	_r(ci, x + o, y + h - t, w - o * 2.0, t, c)
	_r(ci, x, y + o, t, h - o * 2.0, c)
	_r(ci, x + w - t, y + o, t, h - o * 2.0, c)

func _box(ci: RID, x: float, y: float, w: float, h: float) -> void:
	var t: float = float(maxi(border_px, 0))
	if t <= 0.0:
		_r(ci, x, y, w, h, fill)
		return
	_r(ci, x + t, y + t, w - t * 2.0, h - t * 2.0, fill)
	_ring(ci, x, y, w, h, t, edge, notch)

func _window(ci: RID, x: float, y: float, w: float, h: float, loud: bool) -> void:
	# Same ring order as Chrome._window: bronze, accent, bronze, then the ink well.
	_r(ci, x + 2, y, w - 4, h, BRONZE)
	_r(ci, x, y + 2, w, h - 4, BRONZE)
	_ring(ci, x + 2, y + 2, w - 4, h - 4, 2, accent, true)
	_r(ci, x + 4, y + 4, w - 8, h - 8, BRONZE)
	_r(ci, x + 6, y + 6, w - 12, h - 12, fill)
	_r(ci, x + 8, y + 7, w - 16, 1, Color(accent.r, accent.g, accent.b, 0.5 if loud else 0.32))
	if rivets and w > 40 and h > 32:
		for p in [Vector2(x + 8, y + 8), Vector2(x + w - 12, y + 8), Vector2(x + 8, y + h - 12), Vector2(x + w - 12, y + h - 12)]:
			_r(ci, p.x, p.y, 4, 4, accent)
			_r(ci, p.x + 1, p.y + 1, 2, 2, SHINE if loud else accent.lightened(0.35))
	if loud and w > 90:
		var cx: float = floorf(x + w * 0.5)
		_r(ci, cx - 18, y + 4, 36, 3, accent)
		_r(ci, cx - 5, y + 3, 10, 5, SHINE)

func _row(ci: RID, x: float, y: float, w: float, h: float) -> void:
	_r(ci, x + 2, y, w - 4, h, edge)
	_r(ci, x, y + 2, w, h - 4, edge)
	_r(ci, x + 2, y + 2, w - 4, h - 4, fill)
	_r(ci, x + 4, y + 3, w - 8, 1, Color(accent.r, accent.g, accent.b, 0.28))
	_r(ci, x + 2, y + h - 4, w - 4, 2, fill.darkened(0.35))

func _button(ci: RID, x: float, y: float, w: float, h: float) -> void:
	var lip: float = 0.0 if pressed_in else 4.0
	var sink: float = 2.0 if pressed_in else 0.0
	var frame: Color = fill.darkened(0.62)
	# ink outline, corners knocked out
	_r(ci, x + 2, y, w - 4, h, INK)
	_r(ci, x, y + 2, w, h - 4, INK)
	# dark bronze frame ring
	_r(ci, x + 2, y + 2, w - 4, h - 4, frame)
	# face: lip first, then the lit face above it
	var fx: float = x + 4
	var fy: float = y + 4 + sink
	var fw: float = w - 8
	var fh: float = h - 8 - sink
	_r(ci, fx, fy, fw, fh, fill.darkened(0.38))
	_r(ci, fx, fy, fw, fh - lip, fill)
	if not pressed_in:
		_r(ci, fx, fy, fw, 2, fill.lightened(0.42))
		_r(ci, fx, fy + 2, 2, maxf(fh - lip - 2.0, 0.0), fill.lightened(0.2))
		_r(ci, fx + fw - 2, fy + 2, 2, maxf(fh - lip - 2.0, 0.0), fill.darkened(0.12))
	else:
		_r(ci, fx, fy, fw, 2, fill.darkened(0.28))
	# corner rivets on roomy buttons
	if rivets and w >= 120 and h >= 56:
		var ry0: float = fy + 4
		var ry1: float = fy + fh - lip - 8
		for rp in [Vector2(fx + 4, ry0), Vector2(fx + fw - 8, ry0), Vector2(fx + 4, ry1), Vector2(fx + fw - 8, ry1)]:
			_r(ci, rp.x, rp.y, 4, 4, fill.darkened(0.5))
			_r(ci, rp.x, rp.y, 2, 2, fill.lightened(0.55))

## The title FIGHT button: a HUD plaque you can press. Same rings as Chrome._window, plus a
## gold lip under the well so it reads as raised; pressed drops the well 2 px.
func _plaque_button(ci: RID, x: float, y: float, w: float, h: float) -> void:
	var sink: float = 2.0 if pressed_in else 0.0
	var lip: float = 0.0 if pressed_in else 4.0
	# drop shadow lip (ink) under the whole plate
	_r(ci, x + 2, y + 4, w - 4, h - 4, INK)
	var py: float = y + sink
	var ph: float = h - 4.0
	_r(ci, x + 2, py, w - 4, ph, BRONZE)
	_r(ci, x, py + 2, w, ph - 4, BRONZE)
	_ring(ci, x + 2, py + 2, w - 4, ph - 4, 2, accent, true)
	_r(ci, x + 4, py + 4, w - 8, ph - 8, BRONZE)
	_r(ci, x + 6, py + 6, w - 12, ph - 12, fill.darkened(0.35))
	_r(ci, x + 6, py + 6, w - 12, ph - 12 - lip, fill)
	_r(ci, x + 8, py + 7, w - 16, 2, Color(accent.r, accent.g, accent.b, 0.55))
	_r(ci, x + 8, py + ph - 8 - lip, w - 16, 2, Color(accent.r, accent.g, accent.b, 0.25))
	if w > 40 and h > 32:
		for rp in [Vector2(x + 10, py + 10), Vector2(x + w - 14, py + 10), Vector2(x + 10, py + ph - 14 - lip), Vector2(x + w - 14, py + ph - 14 - lip)]:
			_r(ci, rp.x, rp.y, 4, 4, accent)
			_r(ci, rp.x + 1, rp.y + 1, 2, 2, SHINE)
	if w > 90:
		var cx: float = floorf(x + w * 0.5)
		_r(ci, cx - 22, py + 4, 44, 3, accent)
		_r(ci, cx - 6, py + 3, 12, 5, SHINE)
		_r(ci, cx - 22, py + ph - 7, 44, 3, accent)
		_r(ci, cx - 6, py + ph - 8, 12, 5, accent.lightened(0.3))
		# side studs (swallow-tail hint, same language as the ribbon)
		var cy: float = floorf(py + ph * 0.5)
		_r(ci, x - 0, cy - 6, 4, 12, accent)
		_r(ci, x + w - 4, cy - 6, 4, 12, accent)

func _inset(ci: RID, x: float, y: float, w: float, h: float) -> void:
	_r(ci, x, y, w, h, edge)
	_r(ci, x + 2, y + 2, w - 4, h - 4, fill)
	_r(ci, x + 2, y + 2, w - 4, minf(2.0, h - 4.0), fill.darkened(0.5))

func _bar(ci: RID, x: float, y: float, w: float, h: float) -> void:
	# The fill sits inside the 2 px well drawn by the "inset" background.
	x += 2.0
	y += 2.0
	w -= 4.0
	h -= 4.0
	if w < 1.0 or h < 1.0:
		return
	_r(ci, x, y, w, h, fill)
	if h >= 6.0:
		_r(ci, x, y, w, 2, fill.lightened(0.45))
		_r(ci, x, y + h - 2, w, 2, fill.darkened(0.3))
	if w >= 4.0:
		_r(ci, x + w - 2, y, 2, h, fill.lightened(0.6))

func _tab(ci: RID, x: float, y: float, w: float, h: float) -> void:
	_r(ci, x + 2, y, w - 4, h, edge)
	_r(ci, x, y + 2, w, h - 2, edge)
	_r(ci, x + 2, y + 2, w - 4, h - 2, fill)
	_r(ci, x + 2, y, w - 4, 4, accent)
	_r(ci, x + 6, y + 1, w - 12, 1, SHINE)

func _strip(ci: RID, x: float, y: float, w: float, h: float) -> void:
	_r(ci, x, y, w, h, fill)
	_r(ci, x, y, w, 2, INK)
	_r(ci, x, y + 2, w, 2, edge)
	_r(ci, x, y + 4, w, 2, Color(accent.r, accent.g, accent.b, 0.35))
