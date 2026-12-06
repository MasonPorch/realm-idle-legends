extends RefCounted
## Realm Idle Legends visual language. One place for colours, type scale, spacing and
## widget factories. All chrome is PixelStyle (square pixel plates drawn with rects,
## the same language as the combat HUD). No StyleBoxTexture, no rounded corners.
## Font sizes scale with Settings.text_size.

const BG := Color("14111c")
const BG_DEEP := Color("0d0b13")
const PANEL := Color("1f1a2b")
const PANEL_HI := Color("2a2338")
const PANEL_LO := Color("181423")
const BORDER := Color("3d3352")
const TEXT := Color("f2ead9")
const MUTED := Color("a79fb2")
const FAINT := Color("6f6780")
const GOLD := Color("f2c14e")
const GEM := Color("6fd3ff")
const TICKET := Color("ff9f6b")
const ESSENCE := Color("b98cff")
const MARKS := Color("ffd98a")
const GOOD := Color("62d48b")
const DANGER := Color("ff5d5d")
const ACCENT_DARK := Color("2a1c05")
const INFO := Color("5aa9ff")

## Type scale (logical px at 720 wide). ~0.57 dp per px on a typical phone.
const XS := 20
const SM := 23
const MD := 27
const LG := 33
const XL := 44

## Spacing scale
const S1 := 6
const S2 := 12
const S3 := 18
const S4 := 26
const RADIUS := 16
const TOUCH := 84     # minimum comfortable touch height (~48 dp)

static var _box_cache: Dictionary = {}
const PixelStyleScript = preload("res://scripts/ui/PixelStyle.gd")
const PLATE_ACCENT := Color("8d7344")   # muted bronze-gold for card frames
const PLATE_EDGE := Color("3a2c1c")     # dark bronze for list rows

static func scale() -> float:
	var st: Node = Engine.get_main_loop().root.get_node_or_null("Settings") if Engine.get_main_loop() is SceneTree else null
	return st.text_scale() if st != null else 1.0

## Pixel type. Pixel Operator (CC0, Jayvee Enaguas) drawn on its own pixel grid:
## the 16 px design at 32 / 48 / 64 and the 8 px design at 16, so one font pixel is always a
## whole number of logical pixels (2, 3 or 4). Requested sizes snap
## to the nearest tier; Settings.text_size still moves text between tiers.
const FONT_REG := "res://assets/fonts/PixelOperator.ttf"
const FONT_BOLD := "res://assets/fonts/PixelOperator-Bold.ttf"
const FONT_SMALL := "res://assets/fonts/PixelOperator8.ttf"
static var _fonts: Dictionary = {}

## Snaps a requested size to a pixel tier: 16 (8 px font at 2x), 32 (16 px font at
## 2x), 48 (3x) or 64 (4x).
static func fs(size: int) -> int:
	var v: float = float(size) * scale()
	if v < 21.5:
		return 16
	if v < 40.0:
		return 32
	if v < 58.0:
		return 48
	return 64

static func _load_font(path: String) -> Font:
	if _fonts.has(path):
		return _fonts[path]
	var f: FontFile = load(path) as FontFile
	if f == null:
		return ThemeDB.fallback_font
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.generate_mipmaps = false
	f.multichannel_signed_distance_field = false
	f.allow_system_fallback = false
	# Glyphs the pixel font lacks (rare symbols) fall back to Godot's built-in font.
	if ThemeDB.fallback_font != null and f.fallbacks.is_empty():
		f.fallbacks = [ThemeDB.fallback_font]
	_fonts[path] = f
	return f

## Font for a snapped pixel size. 16 uses the 8 px design; bold is only cut for the 16 px design.
static func font_for_px(px: int, bold: bool = false) -> Font:
	if px <= 16:
		return _load_font(FONT_SMALL)
	return _load_font(FONT_BOLD if bold else FONT_REG)

static func font(size: int, bold: bool = false) -> Font:
	return font_for_px(fs(size), bold)

## Sets font + size on any Control (Label, Button, LineEdit).
static func apply_font(c: Control, size: int, bold: bool = false) -> void:
	var px: int = fs(size)
	c.add_theme_font_override("font", font_for_px(px, bold))
	c.add_theme_font_size_override("font_size", px)

## A fixed pixel size that ignores the Text size setting (combat numbers and the arena's
## TAP! hint are art, laid out on a fixed 48 px ladder).
static func apply_font_px(c: Control, px: int, bold: bool = false) -> void:
	c.add_theme_font_override("font", font_for_px(px, bold))
	c.add_theme_font_size_override("font_size", px)

## Logical pixels per font pixel at a snapped size (2, 3 or 4). Tests read this.
static func font_pixel(px: int) -> int:
	return 2 if px <= 32 else px / 16

## Every box is a square pixel plate (PixelStyle). `radius` does not round;
## a non-zero radius only notches the four corner pixels so the box still reads as pixel art.
static func box(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = RADIUS, bw: int = 0, pad: int = S2) -> StyleBox:
	var key: String = "box|%s|%s|%d|%d|%d" % [bg.to_html(), border.to_html(), radius, bw, pad]
	if _box_cache.has(key):
		return _box_cache[key]
	var sb = PixelStyleScript.new()
	sb.kind = "box"
	sb.fill = bg
	sb.edge = border
	sb.border_px = 0 if (bw <= 0 or border.a <= 0.0) else maxi(2, bw - bw % 2)
	sb.notch = radius > 0
	_margins(sb, pad, pad, int(pad * 0.75), int(pad * 0.75))
	_box_cache[key] = sb
	return sb

static func _margins(sb: StyleBox, l: int, r: int, t: int, b: int) -> void:
	sb.content_margin_left = l
	sb.content_margin_right = r
	sb.content_margin_top = t
	sb.content_margin_bottom = b

## Pixel plate of any PixelStyle kind (window, card, row, inset, tab ...).
static func plate(kind: String, fill: Color = PANEL, accent: Color = PLATE_ACCENT, pad: int = S3, edge: Color = PLATE_EDGE) -> StyleBox:
	var key: String = "plate|%s|%s|%s|%s|%d" % [kind, fill.to_html(), accent.to_html(), edge.to_html(), pad]
	if _box_cache.has(key):
		return _box_cache[key]
	var sb = PixelStyleScript.new()
	sb.kind = kind
	sb.fill = fill
	sb.accent = accent
	sb.edge = edge
	var frame: int = 6 if kind in ["window", "card"] else 2
	_margins(sb, pad + frame, pad + frame, int(pad * 0.75) + frame, int(pad * 0.75) + frame)
	_box_cache[key] = sb
	return sb

static func label(text: String, size: int = MD, color: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	apply_font(l, size, size >= LG and size < XL)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

static func wrap_label(text: String, size: int = SM, color: Color = MUTED) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## Outline in whole font pixels: a pixel font gets a 1-font-pixel ring (2 logical px at the
## 16/32 tiers, more at 48/64) instead of a soft round stroke. `px` only switches it on/off
## and picks heavy (2 font px) for px >= 9.
static func outline(l: Label, px: int = 6, col: Color = Color(0, 0, 0, 0.85)) -> Label:
	var fsz: int = l.get_theme_font_size("font_size") if l.has_theme_font_size_override("font_size") else 32
	var unit: int = font_pixel(fsz)
	l.add_theme_constant_override("outline_size", 0 if px <= 0 else unit * (4 if px >= 9 else 2))
	l.add_theme_color_override("font_outline_color", col)
	return l

## Cards and rows. A border of BORDER becomes the bronze row frame;
## any other border colour is used as the frame accent (rarity rows, gold dialogs).
static func panel(bg: Color = PANEL, border: Color = BORDER, pad: int = S3) -> PanelContainer:
	var p := PanelContainer.new()
	var edge: Color = PLATE_EDGE if border == BORDER else border.darkened(0.15)
	p.add_theme_stylebox_override("panel", plate("row", bg, PLATE_ACCENT if border == BORDER else border, pad, edge))
	return p

## Framed card with rivets (tab cards).
static func card_panel(bg: Color = PANEL, accent: Color = PLATE_ACCENT, pad: int = S3) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", plate("card", bg, accent, pad))
	return p

## Loud framed window (dialogs, title plate).
static func window_panel(accent: Color = Color("e6c36a"), pad: int = S4, bg: Color = Color("15111d")) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", plate("window", bg, accent, pad))
	return p

static func vbox(sep: int = S2) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep: int = S2) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func spacer(h: int = S2) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

## kind: "primary" | "secondary" | "good" | "danger" | "ghost" | "gem"
static func button(text: String, kind: String = "primary", size: int = MD, min_h: int = TOUCH) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, min_h)
	apply_font(b, size, true)
	style_button(b, kind)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b

const BUTTON_FILLS := {
	"primary": Color("d9a33c"),
	"good": Color("2f8f57"),
	"danger": Color("a8323f"),
	"gem": Color("1f7aa0"),
	"secondary": Color("362b44"),
}

static func _button_box(kind: String, state: String) -> StyleBox:
	var key: String = "btn|%s|%s" % [kind, state]
	if _box_cache.has(key):
		return _box_cache[key]
	var sb
	if kind == "ghost" and state != "disabled":
		sb = PixelStyleScript.new()
		sb.kind = "box"
		sb.fill = Color(1, 1, 1, 0.06) if state == "pressed" else Color(0, 0, 0, 0)
		sb.edge = Color("6e5428") if state != "hover" else Color("8d7344")
		sb.border_px = 2
		sb.notch = true
		_margins(sb, S2, S2, 6, 6)
	else:
		sb = PixelStyleScript.new()
		sb.kind = "button"
		var f: Color = BUTTON_FILLS.get(kind, BUTTON_FILLS["secondary"])
		if state == "disabled":
			f = Color("27222f")
		elif state == "hover":
			f = f.lightened(0.06)
		sb.fill = f
		sb.pressed_in = state == "pressed"
		# Text drops 2 px when pressed: the lip disappears and the face sinks.
		_margins(sb, S2, S2, 10 if state == "pressed" else 8, 8 if state == "pressed" else 10)
	_box_cache[key] = sb
	return sb

## Title FIGHT: the HUD plaque as a button (ink well, gold rings, rivets, gold text).
static func style_plaque_button(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var key: String = "plaquebtn|" + st
		var sb
		if _box_cache.has(key):
			sb = _box_cache[key]
		else:
			sb = PixelStyleScript.new()
			sb.kind = "plaque"
			sb.fill = Color("1a1424") if st != "hover" else Color("231b30")
			sb.accent = Color("e6c36a") if st != "disabled" else Color("6e5428")
			sb.pressed_in = st == "pressed"
			_margins(sb, 24, 24, 12 if st == "pressed" else 10, 12 if st == "pressed" else 14)
			_box_cache[key] = sb
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, GOLD)
	b.add_theme_color_override("font_outline_color", Color("140c14"))
	b.add_theme_constant_override("outline_size", 6)
	b.set_meta("kind", "plaque")

static func style_button(b: Button, kind: String) -> void:
	var fg: Color = ACCENT_DARK if kind == "primary" else TEXT
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, _button_box(kind, st))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color", FAINT)
	b.set_meta("kind", kind)

static func progress(fill: Color, h: int = 16, bg: Color = Color(0, 0, 0, 0.45)) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, maxi(h, 8) + 4)
	p.min_value = 0.0
	p.max_value = 1.0
	p.add_theme_stylebox_override("background", bar_bg())
	p.add_theme_stylebox_override("fill", bar_fill(fill))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func bar_bg() -> StyleBox:
	return plate("inset", Color("07060a"), PLATE_ACCENT, 0, Color("2e2418"))

static func bar_fill(col: Color) -> StyleBox:
	var key: String = "barfill|" + col.to_html()
	if _box_cache.has(key):
		return _box_cache[key]
	var sb = PixelStyleScript.new()
	sb.kind = "bar"
	sb.fill = col
	_margins(sb, 0, 0, 0, 0)
	_box_cache[key] = sb
	return sb

static func badge(text: String, col: Color = DANGER) -> Label:
	var l := label(text, XS, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var key: String = "badge|" + col.to_html()
	var sb
	if _box_cache.has(key):
		sb = _box_cache[key]
	else:
		sb = PixelStyleScript.new()
		sb.kind = "box"
		sb.fill = col
		sb.edge = Color("0c0a10")
		sb.border_px = 2
		sb.notch = true
		_margins(sb, 8, 8, 2, 2)
		_box_cache[key] = sb
	l.add_theme_stylebox_override("normal", sb)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func slider(value: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(0, 56)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	var track = PixelStyleScript.new()
	track.kind = "inset"
	track.fill = Color("07060a")
	track.edge = Color("4a3820")
	_margins(track, 0, 0, 7, 7)
	s.add_theme_stylebox_override("slider", track)
	var fillsb = PixelStyleScript.new()
	fillsb.kind = "bar"
	fillsb.fill = Color("d9a33c")
	_margins(fillsb, 0, 0, 7, 7)
	s.add_theme_stylebox_override("grabber_area", fillsb)
	s.add_theme_stylebox_override("grabber_area_highlight", fillsb)
	s.add_theme_icon_override("grabber", knob_texture(false))
	s.add_theme_icon_override("grabber_highlight", knob_texture(true))
	return s

static var _knobs: Dictionary = {}
## A small gold slider knob built pixel by pixel (no image file, nearest filtering).
static func knob_texture(hot: bool) -> Texture2D:
	if _knobs.has(hot):
		return _knobs[hot]
	var w: int = 24
	var h: int = 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color("0c0a10")
	var face := Color("e6c36a") if not hot else Color("f2d27e")
	img.fill_rect(Rect2i(2, 0, w - 4, h), ink)
	img.fill_rect(Rect2i(0, 2, w, h - 4), ink)
	img.fill_rect(Rect2i(2, 2, w - 4, h - 4), face.darkened(0.4))
	img.fill_rect(Rect2i(2, 2, w - 4, h - 8), face)
	img.fill_rect(Rect2i(4, 2, w - 8, 2), Color("fff6d2"))
	img.fill_rect(Rect2i(8, 12, 2, 12), face.darkened(0.45))
	img.fill_rect(Rect2i(14, 12, 2, 12), face.darkened(0.45))
	var t := ImageTexture.create_from_image(img)
	_knobs[hot] = t
	return t

## Theme defaults so any control that slips past the factories still gets pixel chrome.
static func apply_pixel_theme(t: Theme) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(st, "Button", _button_box("secondary", st))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", plate("row", PANEL, PLATE_ACCENT, S2))
	t.set_stylebox("panel", "Panel", plate("row", PANEL, PLATE_ACCENT, S2))
	t.set_stylebox("panel", "TooltipPanel", box(Color("15111d"), Color("6e5428"), 2, 2, 8))
	t.set_stylebox("background", "ProgressBar", bar_bg())
	t.set_stylebox("fill", "ProgressBar", bar_fill(GOLD))
	var grab: StyleBox = box(Color("6e5428"), Color(0, 0, 0, 0), 0, 0, 0)
	_margins(grab, 3, 3, 3, 3)
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(st, "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())

static var _tab_styles: Dictionary = {}

## Tab bar pieces: the strip behind the tabs, the raised plate under the active tab and an
## empty style for idle tabs.
static func tab_style(which: String) -> StyleBox:
	if _tab_styles.has(which):
		return _tab_styles[which]
	var sb: StyleBox
	match which:
		"strip":
			sb = PixelStyleScript.new()
			sb.kind = "strip"
			sb.fill = BG_DEEP
			sb.edge = Color("4a3820")
			sb.accent = Color("e6c36a")
			_margins(sb, 6, 6, 10, 6)
		"active":
			sb = PixelStyleScript.new()
			sb.kind = "tab"
			sb.fill = Color("221b2e")
			sb.edge = Color("4a3820")
			sb.accent = Color("e6c36a")
			_margins(sb, 4, 4, 6, 4)
		"hover":
			sb = PixelStyleScript.new()
			sb.kind = "box"
			sb.fill = Color("1a1524")
			sb.edge = Color(0, 0, 0, 0)
			sb.border_px = 0
			_margins(sb, 4, 4, 6, 4)
		_:
			sb = StyleBoxEmpty.new()
			_margins(sb, 4, 4, 6, 4)
	_tab_styles[which] = sb
	return sb

const HudChrome = preload("res://scripts/ui/Chrome.gd")

## Pixel frame around one content control. The plate is meta "plate".
static func framed(content: Control, kind: String, accent: Color, pad: int = 12) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var plate = HudChrome.new()
	plate.kind = kind
	plate.accent = accent
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(plate)
	p.set_meta("plate", plate)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := 8 if kind == "quiet" else maxi(pad - 2, 6)
	var left := pad + (8 if kind == "chip" else 2)
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_right", pad)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_bottom", top)
	m.add_child(content)
	p.add_child(m)
	return p

static func clear_button(b: Button) -> void:
	var e := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, e)
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true

static func rarity_color(r: String) -> Color:
	match r:
		"common":
			return Color("b8b4bf")
		"uncommon":
			return Color("6fd37a")
		"rare":
			return Color("5aa9ff")
		"epic":
			return Color("c07bff")
		"legendary":
			return Color("ffb347")
		"mythic":
			return Color("ff5d8f")
	return TEXT
