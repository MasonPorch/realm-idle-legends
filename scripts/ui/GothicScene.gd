extends Control
## Title scene: one Gothicvania biome (parallax pack layers with slow drift) with the hero
## and a monster standing on its floor, everything at ONE whole-number art-pixel scale and
## playing the packs' own idle cycles. Built once; only the drift moves per frame.

const GothicArt = preload("res://scripts/data/GothicArt.gd")

var theme_id: String = "forest"
var monster_id: String = "blood"
var px: int = 5                    # art-pixel size for layers AND fighters
var ground_frac: float = 0.80
var hero: AnimatedSprite2D
var monster: AnimatedSprite2D
var _sky: ColorRect
var _under: ColorRect
var _layers: Array[Sprite2D] = []
var _info: Array = []
var _t: float = 0.0
var _built: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_build()
	resized.connect(_layout)
	_layout()

func _anim_frames(art: Dictionary, fps_scale: float) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var a: Dictionary = art.anims.idle
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", float(a.fps) * fps_scale)
	for p in a.frames:
		sf.add_frame("idle", load(str(p)))
	return sf

func _build() -> void:
	if _built:
		return
	_built = true
	var bd: Dictionary = GothicArt.BACKDROPS.get(theme_id, GothicArt.BACKDROPS["forest"])
	_sky = ColorRect.new()
	_sky.color = bd.sky
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sky)
	for info in bd.layers:
		var s := Sprite2D.new()
		s.texture = load(str(info.tex))
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		add_child(s)
		_layers.append(s)
		_info.append(info)
	_under = ColorRect.new()
	_under.color = bd.under
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.set_meta("under_top", int(bd.under_top))
	add_child(_under)
	# Slow idle cycles (a touch slower than in battle: the title is a held moment).
	hero = AnimatedSprite2D.new()
	hero.name = "TitleHero"
	hero.sprite_frames = _anim_frames(GothicArt.HERO, 0.75)
	hero.centered = false
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The fighters draw above the title's scrim and dither fade (z 1), so the bottom fade
	# darkens the floor but never eats the hero's spear tip. Nothing else on the title overlaps them.
	hero.z_index = 1
	add_child(hero)
	var m: Dictionary = GothicArt.MONSTERS.get(monster_id, GothicArt.MONSTERS["forest"])
	monster = AnimatedSprite2D.new()
	monster.name = "TitleFoe"
	monster.sprite_frames = _anim_frames(m, 0.75)
	monster.centered = false
	monster.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	monster.z_index = 1
	add_child(monster)
	var reduced: bool = bool(Settings.get_value("reduced_motion"))
	if not reduced:
		hero.play("idle")
		monster.play("idle")
	set_process(not reduced)

func ground_y() -> float:
	return roundf(size.y * ground_frac)

func _layout() -> void:
	if not _built or size.x < 2.0:
		return
	var g: float = ground_y()
	var cols: float = ceilf(size.x / float(px)) + 2.0
	for i in _layers.size():
		var s: Sprite2D = _layers[i]
		var info: Dictionary = _info[i]
		s.scale = Vector2(px, px)
		s.position = Vector2(-px, 0.0 if bool(info.top) else g - float(info.gy) * px)
		s.region_rect = Rect2(0, 0, cols, s.texture.get_height())
	_under.position = Vector2(0, g - float(_under.get_meta("under_top")) * px)
	_under.size = Vector2(size.x, maxf(0.0, size.y - _under.position.y))
	# Hero left of centre facing right, monster right of centre facing left, a spear's length apart.
	var hs: Array = GothicArt.HERO.size
	var hb: Array = GothicArt.HERO.body
	hero.scale = Vector2(px, px)
	hero.position = Vector2(roundf(size.x * 0.30 - (hb[0] + hb[2]) * 0.5 * px), g - float(hs[1]) * px)
	var m: Dictionary = GothicArt.MONSTERS.get(monster_id, GothicArt.MONSTERS["forest"])
	var mb: Array = m.body
	monster.scale = Vector2(px, px)
	monster.position = Vector2(roundf(size.x * 0.72 - (mb[0] + mb[2]) * 0.5 * px), g - float(m.size[1] + int(m.get("hover", 0))) * px)
	_drift()

func _drift() -> void:
	for i in _layers.size():
		var s: Sprite2D = _layers[i]
		var d: float = float(_info[i].drift) * _t
		var tw: float = float(s.texture.get_width())
		var start: float = floorf((tw - size.x / float(px)) * 0.5)
		s.region_rect.position.x = fposmod(start + floorf(d), tw)
		s.position.x = -px - floorf((d - floorf(d)) * px)

func _process(delta: float) -> void:
	_t += delta
	_drift()
