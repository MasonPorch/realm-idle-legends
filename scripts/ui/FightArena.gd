extends Control
## The battle view: backdrop, hero, enemy, bars and all combat feedback.
## Feedback is pooled (damage numbers, coin bursts, sparks) and capped, and every
## motion effect respects Settings (screen_shake, reduced_motion, damage_numbers).

signal tapped(pos: Vector2)

const UiKit = preload("res://scripts/ui/UiKit.gd")
const Icon = preload("res://scripts/ui/Icon.gd")
const Hud = preload("res://scripts/ui/Chrome.gd")
const StageVariety = preload("res://scripts/data/StageVariety.gd")
const WorldData = preload("res://scripts/data/WorldData.gd")
const ThemeArt = preload("res://scripts/data/ThemeArt.gd")
const CosmeticsData = preload("res://scripts/data/CosmeticsData.gd")
const Balance = preload("res://scripts/data/Balance.gd")
const HeroesData = preload("res://scripts/data/HeroesData.gd")
## Hero volleys: the recruited heroes fight beside you. Each auto hit may send one strike from
## a hero (picked by its share of party DPS) in its own colour and its role's shape: Ranger arrows,
## Mage orbs, Support / Healer light motes, Summoner skull wisps, Tank ground shockwaves, Assassin
## slashes on the foe. Drawn in whole art pixels; reduced motion turns them off.
const VOLLEY_MAX := 6
const VOLLEY_LEN := 0.30
const VOLLEY_COOL := 0.16

const GothicArt = preload("res://scripts/data/GothicArt.gd")
const CROWN_TEX := "res://assets/sprites/realm/ui/crown.png"
const SLASH_TEX := "res://assets/sprites/realm/ui/slash.png"
const SPARK_TEX := "res://assets/sprites/realm/ui/spark.png"
## White silhouette hit flash. COLOR already holds texture * modulate here.
const FLASH_SHADER := "shader_type canvas_item;\nuniform float flash : hint_range(0.0, 1.0) = 0.0;\nuniform vec4 flash_col : source_color = vec4(1.0);\nvoid fragment() {\n\tCOLOR.rgb = mix(COLOR.rgb, flash_col.rgb, flash);\n}\n"
## Hero palette skins: rotates the hue of the cloth band (purple/magenta, saturated) and scales its
## saturation / brightness. Skin, hair, steel and outline pixels are left alone. The node's modulate
## (the hero colour cosmetic) still multiplies the result.
const PALETTE_SHADER := "shader_type canvas_item;\nuniform float hue_shift = 0.0;\nuniform float sat_mul = 1.0;\nuniform float val_mul = 1.0;\nvarying vec4 mod_col;\nvec3 rgb2hsv(vec3 c) {\n\tvec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);\n\tvec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));\n\tvec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));\n\tfloat d = q.x - min(q.w, q.y);\n\treturn vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-10)), d / (q.x + 1.0e-10), q.x);\n}\nvec3 hsv2rgb(vec3 c) {\n\tvec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);\n\treturn c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);\n}\nvoid vertex() {\n\tmod_col = COLOR;\n}\nvoid fragment() {\n\tvec4 t = texture(TEXTURE, UV);\n\tvec3 h = rgb2hsv(t.rgb);\n\tfloat m = step(0.58, h.x) * step(h.x, 0.98) * step(0.35, h.y);\n\tvec3 hs = vec3(fract(h.x + hue_shift), clamp(h.y * sat_mul, 0.0, 1.0), clamp(h.z * val_mul, 0.0, 1.0));\n\tt.rgb = mix(t.rgb, hsv2rgb(hs), m);\n\tCOLOR = t * mod_col;\n}\n"
## Hit reaction for monsters without pack hurt frames: red tint, recoil, squash.
const HURT_TINT := Color(1.0, 0.2, 0.15)
const RECOIL_LEN := 0.14
const SQUASH_LEN := 0.10
## Presence: a regular monster's body is 0.8x-1.2x the hero's height on screen, bosses
## at least 1.4x (where the arena has the room).
const PRESENCE_LO := 0.8
const PRESENCE_HI := 1.2
const BOSS_PRESENCE := 1.4
const SHIELD_TINT := Color(0.62, 0.84, 1.0)
## Damage numbers: one label per channel, never more. Rapid tap hits merge into one
## rising total (and hero auto-hits into another); a crit, the kill gold and a skill hit each
## replace their own label. Channels sit in a fixed ladder beside the enemy, so at most five
## numbers are on screen and they cannot overprint, however fast the player taps.
const CH_SKILL := 0
const CH_CRIT := 1
const CH_TAP := 2
const CH_AUTO := 3
const CH_GOLD := 4
const CHANNELS := 5
const MERGE_HOLD := 0.7      # a total keeps growing while hits land within this window
const SHOW_HOLD := 0.6       # crit / gold / skill labels
const FADE_LEN := 0.32
const LADDER_STEP := 48.0
const HITSTOP_CRIT := 0.05
const HITSTOP_KILL := 0.06
const HITSTOP_BOSS_KILL := 0.14
const HITSTOP_STRIKE := 0.09
const INTRO_LEN := 1.9   # == GameState.BOSS_INTRO_SECONDS (the boss holds its attacks meanwhile)
const FLOATER_POOL := CHANNELS
const ENEMY_TARGET_H := 340.0
## Feet stand on the floor strip's walking line, 80% down the arena.
const GROUND_FRAC := 0.80
## ONE art-pixel size for the whole scene. Backdrop layers, the hero and normal monsters
## are all drawn at art_px (4 on the full Fight arena, 3 in the compact arena above list tabs),
## bosses at art_px + 2 (or + 1) when they fit. Every texture comes from tools/build_gothic_art.py
## at its true art resolution (GothicArt.gd), and every position is a whole logical pixel.
const ART_PX_FULL := 4
const ART_PX_COMPACT := 3
## Seconds the death animation plays before the coin burst leaves the body.
const DEATH_LEAD := 0.3
const SLASH_SCALE := 6
const SPARK_SCALE := 4
const CROWN_SCALE := 4

var _shake_root: Control
var _bg_fill: ColorRect
var _bg: Control              # parallax layer root (Sprite2D children, one per pack layer)
var _layers: Array[Sprite2D] = []
var _layer_info: Array = []    # GothicArt layer dicts, same order as _layers
var _under: ColorRect          # solid ground colour below the floor strip
var _drift_t: float = 0.0
var art_px: int = 4            # the scene's art-pixel size (tests read this)
var hero_px: int = 1       # whole-number art-pixel scales (tests read these)
var enemy_px: int = 1
var death_px: int = 1
var _ground: float = 600.0
var _death_center := Vector2.ZERO
var _flash: ColorRect
var _hurt_edge: ColorRect
var _hero: AnimatedSprite2D
var _enemy: AnimatedSprite2D
var _enemy_art: Dictionary = {}
var _enemy_body := Rect2(0, 0, 32, 32)   # opaque box of the idle frame (art px, in frame space)
var _enemy_frame := Vector2(32, 32)      # frame size (art px)
var _hover_px: float = 0.0
var hero_anim_plays: Dictionary = {}     # tests read these: anim name -> times started
var enemy_anim_plays: Dictionary = {}
var death_started_msec: int = -1
var _enemy_shadow: Sprite2D
var _hero_shadow: Sprite2D
var _death: AnimatedSprite2D
var _crown: Sprite2D
var _spark: CPUParticles2D
var _flash_mat: ShaderMaterial
var _hero_mat: ShaderMaterial   # Palette skin
var _volley_layer: Control
var _volleys: Array = []
var _mech_was_on: bool = true
var _volley_cool: float = 0.0
var _volley_w: Array = []        # [[hero index, cumulative weight], ...]
var _volley_w_t: float = 0.0
var volleys_total: int = 0
var _tap_amount: int = 10
var _theme: Dictionary = {}     # Backdrop theme
var _sky_base: Color = Color("14111c")
var _under_base: Color = Color("14111c")
var _flash_amt: float = 0.0
var _flash_shown: float = 0.0
var _slash: Sprite2D
var _slash_t: float = 0.0
var _hit_spark: Sprite2D
var _hit_spark_t: float = 0.0
var _stop_t: float = 0.0
var _stop_cool: float = 0.0
var hitstops_total: int = 0   # tests read this
var _banner_plate
var _intro_root: Control
var _intro_bar_top: ColorRect
var _intro_bar_bot: ColorRect
var _intro_plate
var _intro_crown: TextureRect
var _intro_kicker: Label
var _intro_name: Label
var _intro_sub: Label
var _intro_t: float = -1.0
var intros_total: int = 0     # tests read this
var _floater_layer: Control
var _floaters: Array[Label] = []
var _ch_total: Array[float] = []
var _ch_hold: Array[float] = []
var _ch_fade: Array[float] = []
var _ch_hits: Array[int] = []
var _ch_hop: Array[float] = []
var merged_hits: int = 0      # tests read this
var _banner: Label
var _banner_sub: Label
var _tap_hint: Label

var _enemy_panel: PanelContainer
var _enemy_name: Label
var _enemy_traits: Label
var _traits_cache: Array = ["", -1.0, ""]   # [source text, label width, fitted text]
var _enemy_bar
var _enemy_hp_text: Label
var _boss_tag: Label
var _wave_dots: HBoxContainer
var _player_bar
var _player_text: Label
var _timer_label: Label
var _frame

var _hero_base := Vector2.ZERO
var _enemy_base := Vector2.ZERO
var _enemy_scale := Vector2.ONE
var _shake_amp: float = 0.0
var _hit_t: float = 0.0
var _lunge_t: float = 0.0
var _kb_t: float = 0.0
var _recoil_t: float = 0.0
var _squash_t: float = 0.0
var _flash_col: Color = Color.WHITE
var _ladder_cache_frame: int = -1
var _ladder_cache: Vector3 = Vector3.ZERO   # x, base_y, candidate id (0 sky, 1 left, 2 under plate)
## Count of taps that hit the boss's entrance shield (tests read it).
var shielded_taps: int = 0
var _time: float = 0.0
var _enemy_dead: bool = false
var _spawn_t: float = 1.0
var _last_theme: String = ""
var _mech_layer: Control = null
var _ambient_layer: Control = null
var _motes: Array = []
var _monster_id: String = ""   # Boss mechanics overlay (weak point, ward bar, heavy-blow ring)
var _last_sprite: String = ""
var _tex_cache: Dictionary = {}
var _built: bool = false
var _timer_plate
var _last_wave: int = -1
var effects_spawned: int = 0   # tests read this
var _enrage_pulse: float = 0.0
var _crit_ring_t: float = 0.0
var _telegraph_t: float = 0.0
var _streak_label: Label
var _skill_tele: ColorRect

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	build()
	resized.connect(_layout)

func _tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_tex_cache[path] = t
	return t

func build() -> void:
	if _built:
		return
	_built = true
	_shake_root = Control.new()
	_shake_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shake_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shake_root)

	# Sky colour behind the layers (the packs' skies are flat at the top edge).
	_bg_fill = ColorRect.new()
	_bg_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_fill.offset_left = -16
	_bg_fill.offset_right = 16
	_bg_fill.offset_top = -16
	_bg_fill.offset_bottom = 16
	_shake_root.add_child(_bg_fill)
	_bg = Control.new()
	_bg.name = "Parallax"
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shake_root.add_child(_bg)
	_under = ColorRect.new()
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shake_root.add_child(_under)
	_ambient_layer = Control.new()
	_ambient_layer.name = "AmbientMotes"
	_ambient_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ambient_layer.draw.connect(_draw_ambient)
	_shake_root.add_child(_ambient_layer)
	for mi in 14:
		_motes.append({"x": fmod(float(mi) * 0.173, 1.0), "y": fmod(float(mi) * 0.291, 0.78), "spd": 0.04 + float(mi % 4) * 0.015, "ph": float(mi) * 1.1, "sz": 1.0 if mi % 3 != 0 else 2.0})

	_hero_shadow = _shadow()
	_enemy_shadow = _shadow()
	_shake_root.add_child(_hero_shadow)
	_shake_root.add_child(_enemy_shadow)

	_hero = AnimatedSprite2D.new()
	_hero.sprite_frames = _frames_from(GothicArt.HERO)
	_hero.animation = "idle"
	_hero.play("idle")
	# Origin at the frame's bottom-left corner so a whole-pixel position is a whole-pixel
	# top-left at any integer scale (all hero frames share one size).
	_hero.centered = false
	_hero.offset = Vector2(0, -float(GothicArt.HERO.size[1]))
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero.animation_finished.connect(_on_hero_anim_done)
	var pal_shader := Shader.new()
	pal_shader.code = PALETTE_SHADER
	_hero_mat = ShaderMaterial.new()
	_hero_mat.shader = pal_shader
	_hero.material = _hero_mat
	_shake_root.add_child(_hero)

	_enemy = AnimatedSprite2D.new()
	_enemy.centered = false   # bottom-centre origin, set per monster in _set_monster()
	_enemy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var flash_shader := Shader.new()
	flash_shader.code = FLASH_SHADER
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = flash_shader
	_enemy.material = _flash_mat
	_enemy.animation_finished.connect(_on_enemy_anim_done)
	_shake_root.add_child(_enemy)
	_crown = Sprite2D.new()
	_crown.texture = _tex(CROWN_TEX)
	_crown.centered = true
	_crown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crown.scale = Vector2(CROWN_SCALE, CROWN_SCALE)
	_crown.visible = false
	_shake_root.add_child(_crown)
	_slash = Sprite2D.new()
	_slash.texture = _tex(SLASH_TEX)
	_slash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_slash.scale = Vector2(SLASH_SCALE, SLASH_SCALE)
	_slash.visible = false
	_shake_root.add_child(_slash)
	_mech_layer = Control.new()
	_mech_layer.name = "Mechanics"
	_mech_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mech_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mech_layer.draw.connect(_draw_mech)
	_shake_root.add_child(_mech_layer)
	_volley_layer = Control.new()
	_volley_layer.name = "Volleys"
	_volley_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_volley_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_volley_layer.draw.connect(_draw_volleys)
	_shake_root.add_child(_volley_layer)
	_hit_spark = Sprite2D.new()
	_hit_spark.texture = _tex(SPARK_TEX)
	_hit_spark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hit_spark.scale = Vector2(SPARK_SCALE, SPARK_SCALE)
	_hit_spark.visible = false
	_shake_root.add_child(_hit_spark)

	# Death: the swamp pack's burst for regular foes, the church pack's larger one for bosses.
	var df := SpriteFrames.new()
	df.remove_animation("default")
	for k in GothicArt.DEATH:
		_add_anim(df, k, GothicArt.DEATH[k])
	_death = AnimatedSprite2D.new()
	_death.sprite_frames = df
	_death.centered = false
	_death.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_death.visible = false
	_death.animation_finished.connect(func() -> void: _death.visible = false)
	_shake_root.add_child(_death)

	_spark = CPUParticles2D.new()
	_spark.emitting = false
	_spark.one_shot = true
	_spark.amount = 10
	_spark.lifetime = 0.35
	_spark.explosiveness = 1.0
	_spark.spread = 180.0
	_spark.initial_velocity_min = 160.0
	_spark.initial_velocity_max = 320.0
	_spark.gravity = Vector2(0, 500)
	_spark.scale_amount_min = 4.0
	_spark.scale_amount_max = 7.0
	_spark.color = Color(1.0, 0.92, 0.6)
	_shake_root.add_child(_spark)

	_hurt_edge = ColorRect.new()
	_hurt_edge.color = Color(0.9, 0.1, 0.1, 0.0)
	_hurt_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_hurt_edge)

	_build_enemy_panel()
	_build_player_bar()

	_floater_layer = Control.new()
	_floater_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floater_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_floater_layer)
	for i in CHANNELS:
		var big: bool = i == CH_CRIT or i == CH_SKILL
		var l := UiKit.label("", UiKit.MD, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		UiKit.apply_font_px(l, 32, big or i == CH_TAP)
		UiKit.outline(l, 6, Color("140c14"))
		l.visible = false
		l.size = Vector2(280, 36)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_floater_layer.add_child(l)
		_floaters.append(l)
		_ch_total.append(0.0)
		_ch_hold.append(0.0)
		_ch_fade.append(0.0)
		_ch_hits.append(0)
		_ch_hop.append(0.0)

	_banner_plate = Hud.new()
	_banner_plate.kind = "ribbon"
	_banner_plate.accent = UiKit.GOLD
	_banner_plate.modulate.a = 0.0
	_banner_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_plate)
	_banner = UiKit.outline(UiKit.label("", UiKit.XL, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER), 10, Color("140c14"))
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	_banner_sub = UiKit.outline(UiKit.label("", UiKit.MD, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER), 7)
	_banner_sub.modulate.a = 0.0
	_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_sub)

	# Gold with a dark outline: it sits on the monster's body, and the first monster is a white wolf.
	_tap_hint = UiKit.outline(UiKit.label("TAP!", UiKit.XL, Color("ffd166"), HORIZONTAL_ALIGNMENT_CENTER), 10)
	UiKit.apply_font_px(_tap_hint, 48, true)
	_tap_hint.visible = false
	_tap_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tap_hint)

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)

	_skill_tele = ColorRect.new()
	_skill_tele.color = Color(1, 0.7, 0.3, 0)
	_skill_tele.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_tele.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_skill_tele)

	_streak_label = UiKit.outline(UiKit.label("", UiKit.MD, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER), 6)
	_streak_label.visible = false
	_streak_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_streak_label)

	_build_boss_intro()

	_frame = Hud.new()
	_frame.kind = "arena"
	_frame.accent = UiKit.GOLD
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	apply_cosmetics()
	_layout()

## Boss / Warlord entrance: letterbox bars and a red ribbon with the crown and the name.
## Built once; boss_intro() only animates it, so no nodes are created per boss.
func _build_boss_intro() -> void:
	_intro_root = Control.new()
	_intro_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_root.visible = false
	add_child(_intro_root)
	_intro_bar_top = ColorRect.new()
	_intro_bar_top.color = Color("07060a")
	_intro_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_root.add_child(_intro_bar_top)
	_intro_bar_bot = ColorRect.new()
	_intro_bar_bot.color = Color("07060a")
	_intro_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_root.add_child(_intro_bar_bot)
	_intro_plate = Hud.new()
	_intro_plate.kind = "ribbon"
	_intro_plate.accent = Color("e23a3a")
	_intro_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_root.add_child(_intro_plate)
	_intro_crown = TextureRect.new()
	_intro_crown.texture = _tex(CROWN_TEX)
	_intro_crown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_intro_crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intro_crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intro_crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_plate.add_child(_intro_crown)
	_intro_kicker = UiKit.outline(UiKit.label("BOSS", UiKit.SM, Color("ff6b5a"), HORIZONTAL_ALIGNMENT_CENTER), 6, Color("140c14"))
	_intro_kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_plate.add_child(_intro_kicker)
	_intro_name = UiKit.outline(UiKit.label("", UiKit.LG, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER), 7, Color("140c14"))
	_intro_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_name.clip_text = true
	_intro_plate.add_child(_intro_name)
	_intro_sub = UiKit.outline(UiKit.label("", UiKit.XS, Color("e8e0f0"), HORIZONTAL_ALIGNMENT_CENTER), 5, Color("140c14"))
	_intro_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_plate.add_child(_intro_sub)

func _layout_intro() -> void:
	if _intro_root == null:
		return
	var w: float = size.x
	var h: float = size.y
	var ph: float = 168.0
	_intro_plate.size = Vector2(w - 40.0, ph)
	_intro_plate.position = Vector2(20.0, floorf(h * 0.40 - ph * 0.5))
	var cw: float = 17.0 * 4.0
	_intro_crown.size = Vector2(cw, 14.0 * 4.0)
	_intro_crown.position = Vector2(floorf((_intro_plate.size.x - cw) * 0.5), 14.0)
	_intro_kicker.position = Vector2(0, 70)
	_intro_kicker.size = Vector2(_intro_plate.size.x, 28)
	_intro_name.position = Vector2(30, 94)
	_intro_name.size = Vector2(_intro_plate.size.x - 60.0, 42)
	_intro_sub.position = Vector2(0, 134)
	_intro_sub.size = Vector2(_intro_plate.size.x, 24)

## Non-blocking entrance moment (combat keeps running underneath; taps pass through).
func boss_intro(name_text: String, warlord: bool, seconds: float) -> void:
	if not _built:
		return
	intros_total += 1
	_intro_kicker.text = "WARLORD" if warlord else "BOSS"
	_intro_plate.accent = Color("b04aff") if warlord else Color("e23a3a")
	_intro_kicker.add_theme_color_override("font_color", Color("d9a6ff") if warlord else Color("ff6b5a"))
	_intro_name.text = name_text
	_intro_sub.text = "Defeat it within %ds" % roundi(seconds) if seconds > 0.0 else ""
	_layout_intro()
	_intro_t = 0.0
	_intro_root.visible = true
	_banner.modulate.a = 0.0
	_banner_sub.modulate.a = 0.0
	_banner_plate.modulate.a = 0.0
	_apply_intro(0.0)

func intro_active() -> bool:
	return _intro_t >= 0.0

func _apply_intro(t: float) -> void:
	var w: float = size.x
	var h: float = size.y
	var reduced: bool = _reduced()
	var inn: float = 1.0 if reduced else clampf(t / 0.22, 0.0, 1.0)
	var out: float = clampf((t - (INTRO_LEN - 0.35)) / 0.35, 0.0, 1.0)
	var bar_h: float = roundf(48.0 * ease(inn, 0.4) * (1.0 - out))
	_intro_bar_top.position = Vector2(0, 0)
	_intro_bar_top.size = Vector2(w, bar_h)
	_intro_bar_bot.position = Vector2(0, h - bar_h)
	_intro_bar_bot.size = Vector2(w, bar_h)
	var slide: float = 0.0 if reduced else roundf((1.0 - ease(inn, 0.3)) * w * 0.6 / 4.0) * 4.0
	_intro_plate.position.x = 20.0 + slide
	_intro_plate.modulate.a = (inn if reduced else 1.0) * (1.0 - out)

func _add_anim(sf: SpriteFrames, anim: String, spec: Dictionary) -> void:
	sf.add_animation(anim)
	sf.set_animation_loop(anim, bool(spec.get("loop", false)))
	sf.set_animation_speed(anim, float(spec.get("fps", 10)))
	for path in spec.get("frames", []):
		var t: Texture2D = _tex(str(path))
		if t != null:
			sf.add_frame(anim, t)

## SpriteFrames for one GothicArt fighter: every animation the pack has (idle, attack, hurt,
## spawn), each at its pack frame rate.
func _frames_from(art: Dictionary) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var anims: Dictionary = art.get("anims", {})
	for k in anims:
		_add_anim(sf, str(k), anims[k])
	return sf

func _play_hero(anim: String) -> void:
	if not _hero.sprite_frames.has_animation(anim):
		return
	_hero.play(anim)
	_hero.frame = 0
	hero_anim_plays[anim] = int(hero_anim_plays.get(anim, 0)) + 1

func _play_enemy(anim: String) -> bool:
	if _enemy.sprite_frames == null or not _enemy.sprite_frames.has_animation(anim):
		return false
	_enemy.play(anim)
	_enemy.frame = 0
	enemy_anim_plays[anim] = int(enemy_anim_plays.get(anim, 0)) + 1
	return true

func _on_hero_anim_done() -> void:
	_hero.play("idle")

func _on_enemy_anim_done() -> void:
	if _enemy.sprite_frames != null and _enemy.sprite_frames.has_animation("idle"):
		_enemy.play("idle")

static var _shadow_tex: Dictionary = {}
## Pixel ellipse shadow at native art resolution (scaled with the fighter it sits under).
static func pixel_shadow(wpx: int, hpx: int) -> Texture2D:
	var key := Vector2i(wpx, hpx)
	if _shadow_tex.has(key):
		return _shadow_tex[key]
	var img := Image.create(wpx, hpx, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rx: float = wpx * 0.5
	var ry: float = hpx * 0.5
	for y in hpx:
		for x in wpx:
			var dx: float = (x + 0.5 - rx) / rx
			var dy: float = (y + 0.5 - ry) / ry
			var d: float = dx * dx + dy * dy
			if d <= 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0.42 if d < 0.45 else 0.26))
	var t := ImageTexture.create_from_image(img)
	_shadow_tex[key] = t
	return t

func _shadow() -> Sprite2D:
	var p := Sprite2D.new()
	p.centered = false
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return p

func _snap(v: Vector2) -> Vector2:
	return Vector2(roundf(v.x), roundf(v.y))

func _build_enemy_panel() -> void:
	var v := UiKit.vbox(5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_panel = UiKit.framed(v, "plaque", UiKit.GOLD, 10)
	_enemy_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_enemy_panel)
	var top := UiKit.hbox(8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	_boss_tag = UiKit.badge(" BOSS ", UiKit.DANGER)
	_boss_tag.add_theme_stylebox_override("normal", UiKit.box(UiKit.DANGER, Color("e6c36a"), 0, 2, 4))
	UiKit.apply_font_px(_boss_tag, 16)
	_boss_tag.visible = false
	top.add_child(_boss_tag)
	_enemy_name = UiKit.label("", UiKit.MD, UiKit.TEXT)
	# The arena plate keeps the Normal pixel sizes at every Text size setting, so a boss
	# name and its HP never collide and the monsters' room under the plate stays the same.
	UiKit.apply_font_px(_enemy_name, 32)
	_enemy_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_name.clip_text = true
	_enemy_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS   # Long boss names end in "…"
	top.add_child(_enemy_name)
	_enemy_hp_text = UiKit.label("", UiKit.SM, UiKit.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	UiKit.apply_font_px(_enemy_hp_text, 32)
	top.add_child(_enemy_hp_text)
	_enemy_bar = Hud.new()
	_enemy_bar.kind = "hp"
	_enemy_bar.bar_mode = "foe"
	_enemy_bar.custom_minimum_size = Vector2(0, 30)
	_enemy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_enemy_bar)
	var bottom := UiKit.hbox(8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bottom)
	_wave_dots = UiKit.hbox(4)
	_wave_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_wave_dots)
	for i in Balance.kills_per_stage():
		var d = Hud.new()
		d.kind = "pip"
		d.accent = UiKit.GOLD
		d.custom_minimum_size = Vector2(22, 16)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_wave_dots.add_child(d)
	_enemy_traits = UiKit.outline(UiKit.label("", UiKit.XS, Color("e8e0f0"), HORIZONTAL_ALIGNMENT_RIGHT), 4)
	UiKit.apply_font_px(_enemy_traits, 16)
	_enemy_traits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_traits.clip_text = true
	# fit_traits() drops whole traits ("+N") so no word is ever cut; the ellipsis is a last resort.
	_enemy_traits.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bottom.add_child(_enemy_traits)

func _build_player_bar() -> void:
	var inner := UiKit.hbox(8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	var p := UiKit.framed(inner, "plaque", Color("3ecf78"), 8)
	p.name = "PlayerHP"
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(p)
	inner.add_child(Icon.make("heart", Color("ff6b6b"), 22))
	var v := UiKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(v)
	_player_text = UiKit.label("", UiKit.XS, UiKit.TEXT)
	UiKit.apply_font_px(_player_text, 16)
	v.add_child(_player_text)
	_player_bar = Hud.new()
	_player_bar.kind = "hp"
	_player_bar.bar_mode = "hero"
	_player_bar.custom_minimum_size = Vector2(120, 16)
	_player_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_player_bar)
	_timer_plate = Hud.new()
	_timer_plate.kind = "plaque"
	_timer_plate.accent = UiKit.DANGER
	_timer_plate.visible = false
	_timer_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_timer_plate)
	_timer_label = UiKit.outline(UiKit.label("", UiKit.SM, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER), 4)
	UiKit.apply_font_px(_timer_label, 32)
	_timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_timer_label)

func _layout() -> void:
	if not _built:
		return
	var w: float = size.x
	var h: float = size.y
	art_px = ART_PX_FULL if h >= 600.0 else ART_PX_COMPACT
	_layout_backdrop()
	hero_px = art_px
	_hero.scale = Vector2(hero_px, hero_px)
	_hero.offset = Vector2(0, -float(GothicArt.HERO.size[1]))
	# Shadows are pixel ellipses drawn at 2x (finer than the fighters so they read as soft).
	var hb: Array = GothicArt.HERO.body
	_hero_shadow.texture = pixel_shadow(int((hb[2] - hb[0]) * 0.6) * hero_px / 2, maxi(4, hero_px * 3 / 2))
	_hero_shadow.scale = Vector2(2, 2)
	_place_chrome()
	_banner.position = _snap(Vector2(0, h * 0.34))
	_banner.size = Vector2(w, 70)
	_banner.pivot_offset = Vector2(roundf(w * 0.5), 35)
	_banner_sub.position = _snap(Vector2(0, h * 0.34 + 66))
	_banner_sub.size = Vector2(w, 40)
	_banner_plate.position = _snap(Vector2(40, h * 0.34 - 10))
	_banner_plate.size = Vector2(w - 80, 124)
	_layout_intro()
	_place_enemy()
	if _streak_label != null:
		# Kill-streak counter: tucked under the enemy plate on the left, clear of the fighters.
		var sy: float = 104.0
		if _enemy_panel != null and is_instance_valid(_enemy_panel):
			sy = _enemy_panel.position.y + _enemy_panel.size.y + 6.0
		_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_streak_label.position = _snap(Vector2(18, sy))
		_streak_label.size = Vector2(220, 32)

## Parallax backdrop: each Gothicvania pack layer is a Sprite2D at the scene's art_px,
## tiled horizontally (texture repeat + region) and anchored by its walking line ("gy" = the
## layer row that sits on the ground; "top" layers hang from the arena top, like a canopy).
## The floor strip is the last layer. Sky colour fills above, a solid ground colour below.
func _layout_backdrop() -> void:
	var w: float = size.x
	var h: float = size.y
	_ground = roundf(h * GROUND_FRAC)
	var cols: float = ceilf(w / float(art_px)) + 2.0
	for i in _layers.size():
		var spr: Sprite2D = _layers[i]
		var info: Dictionary = _layer_info[i]
		var th: float = float(spr.texture.get_height()) if spr.texture != null else 1.0
		spr.scale = Vector2(art_px, art_px)
		var y: float = 0.0 if bool(info.get("top", false)) else _ground - float(info.get("gy", 0)) * art_px
		spr.position = Vector2(-art_px, y)
		spr.region_rect = Rect2(spr.region_rect.position.x, 0, cols, th)
		spr.set_meta("base_x", -float(art_px))
	if _under != null:
		var top: float = _ground - float(_under.get_meta("under_top", -40)) * art_px
		_under.position = Vector2(-16, top)
		_under.size = Vector2(w + 32, maxf(0.0, h - top + 16))
	_apply_drift()

## Slow ambient drift: each layer scrolls at its own art-px/s (far layers slower). The region
## moves by whole texels and the remainder by whole logical pixels, so nothing lands between
## pixels. Reduced motion freezes it.
func _apply_drift() -> void:
	for i in _layers.size():
		var spr: Sprite2D = _layers[i]
		var d: float = float(_layer_info[i].get("drift", 0.0)) * _drift_t
		var tw: float = float(spr.texture.get_width()) if spr.texture != null else 1.0
		var start: float = floorf((tw - size.x / float(art_px)) * 0.5)   # centre the painting
		var whole: float = floorf(d)
		var sub: float = floorf((d - whole) * art_px)
		spr.region_rect = Rect2(fposmod(start + whole, tw), 0, spr.region_rect.size.x, spr.region_rect.size.y)
		spr.position.x = float(spr.get_meta("base_x", -art_px)) - sub

func _set_backdrop(bd: Dictionary) -> void:
	for spr in _layers:
		spr.queue_free()
	_layers.clear()
	_layer_info.clear()
	for info in bd.get("layers", []):
		var spr := Sprite2D.new()
		spr.texture = _tex(str(info.get("tex", "")))
		spr.centered = false
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		spr.region_enabled = true
		_bg.add_child(spr)
		_layers.append(spr)
		_layer_info.append(info)
	_sky_base = bd.get("sky", Color("14111c"))
	_under_base = bd.get("under", Color("14111c"))
	_apply_theme()
	_under.set_meta("under_top", int(bd.get("under_top", -40)))
	_layout_backdrop()

func _place_chrome() -> void:
	if not _built:
		return
	var w: float = size.x
	var h: float = size.y
	var reserve: float = 136.0 if _timer_label.visible else 0.0
	_enemy_panel.position = Vector2(12, 8)
	var pw: float = roundf(maxf(160.0, w - 24.0 - reserve))
	_enemy_panel.size = Vector2(pw, 0)
	_enemy_panel.custom_minimum_size = Vector2(pw, 0)
	var pbar: Control = get_node_or_null("PlayerHP")
	if pbar != null:
		pbar.position = Vector2(12, roundf(h - 78))
		pbar.size = Vector2(236, 68)
	if _timer_plate != null:
		_timer_plate.visible = _timer_label.visible
		_timer_plate.position = Vector2(roundf(w - 140), 8)
		_timer_plate.size = Vector2(126, 52)
	_timer_label.position = Vector2(roundf(w - 132), 16)
	_timer_label.size = Vector2(112, 36)

## On-screen height of the hero's body (idle frame opaque box) at the current hero scale.
func hero_height() -> float:
	var hb: Array = GothicArt.HERO.body
	return float(hb[3] - hb[1]) * float(hero_px)

## Crown scale: 4x on the Fight tab, 3x in the compact arena.
func _crown_scale() -> int:
	return CROWN_SCALE if art_px >= ART_PX_FULL else CROWN_SCALE - 1

func _crown_h() -> float:
	return (float(_crown.texture.get_height()) if _crown != null and _crown.texture != null else 14.0) * _crown_scale()

func _plate_floor() -> float:
	if _enemy_panel != null and is_instance_valid(_enemy_panel):
		return _enemy_panel.position.y + _enemy_panel.size.y + 8.0
	return 104.0

## Per-monster integer scale for presence: a regular monster's body height lands at
## 0.8x-1.2x the hero's (closest whole scale to 1.0x; at most 2x the scene's art_px, so the
## wolf and hound sit at 6x-8x and the big pack sprites at 2x-3x), bosses at 1.4x or at least
## one step above their normal scale. Always a whole number, capped by the room under the
## enemy plate (a boss keeps half the crown's height free above its head). `body_h` is the idle body height in art
## pixels (defaults to the frame height); `top_h` is the height from the feet to the top of the
## idle body including any hover (defaults to the frame height). Only the idle body has to fit:
## a leap frame that rises higher briefly passes behind the plate.
func monster_scale(fw: float, fh: float, boss: bool, body_h: float = -1.0, top_h: float = -1.0) -> int:
	var plate_floor: float = _plate_floor()
	var bh: float = body_h if body_h > 0.0 else fh
	var th: float = top_h if top_h > 0.0 else fh
	var fit: int = maxi(1, mini(floori(size.x * 0.62 / maxf(fw, 1.0)), floori((_ground - plate_floor - 8.0) / maxf(th, 1.0))))
	var ideal: float = hero_height() / maxf(bh, 1.0)
	var lo: int = maxi(1, ceili(PRESENCE_LO * ideal - 0.001))
	var hi: int = floori(PRESENCE_HI * ideal + 0.001)
	var n: int
	if lo <= hi:
		n = clampi(roundi(ideal), lo, hi)
	else:
		var f: int = maxi(1, floori(ideal))
		var c: int = f + 1
		n = f if absf(log(float(f) / ideal)) <= absf(log(float(c) / ideal)) else c
	n = clampi(n, 1, maxi(1, art_px * 2))
	n = mini(n, fit)
	if boss:
		# The crown may rest on the top of the head, so only half its height is kept free.
		var boss_fit: int = maxi(1, mini(floori(size.x * 0.72 / maxf(fw, 1.0)), floori((_ground - plate_floor - _crown_h() * 0.5 - 4.0) / maxf(th, 1.0))))
		var want: int = maxi(n + 1, ceili(BOSS_PRESENCE * ideal - 0.001))
		n = maxi(n, mini(want, boss_fit))
	return n

func _set_monster(tid: String) -> void:
	_enemy_art = GothicArt.MONSTERS.get(tid, GothicArt.MONSTERS["dungeon"])
	_monster_id = tid if GothicArt.MONSTERS.has(tid) else "dungeon"
	# Elite foes wear their affix colour (armored steel-blue, regenerating green, ...).
	var el: String = GameState.enemy_elite
	_enemy.set_meta("tint", WorldData.AFFIXES[el].tint if el != "" and WorldData.AFFIXES.has(el) else Color.WHITE)
	_enemy.sprite_frames = _frames_from(_enemy_art)
	_enemy.play("idle")
	_enemy_frame = Vector2(float(_enemy_art.size[0]), float(_enemy_art.size[1]))
	var b: Array = _enemy_art.get("body", [0, 0, _enemy_art.size[0], _enemy_art.size[1]])
	_enemy_body = Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1])
	_place_enemy()

func _place_enemy() -> void:
	if _enemy.sprite_frames == null:
		return
	var w: float = size.x
	var boss: bool = GameState.boss_look()
	var hov: float = float(_enemy_art.get("hover", 0))
	enemy_px = monster_scale(_enemy_frame.x, _enemy_frame.y + hov, boss, _enemy_body.size.y, _enemy_frame.y - _enemy_body.position.y + hov)
	_hover_px = float(_enemy_art.get("hover", 0)) * enemy_px
	_enemy_scale = Vector2(enemy_px, enemy_px)
	_enemy.scale = _enemy_scale
	# Bottom-centre origin in whole texels: a whole-pixel position is a whole-pixel top-left.
	_enemy.offset = Vector2(-floorf(_enemy_frame.x * 0.5), -_enemy_frame.y)
	# Big scales make wide frames, so the monster slides left until its frame clears the
	# right edge (the hero follows it in _place_hero).
	var half_w: float = floorf(_enemy_frame.x * 0.5) * enemy_px
	var right_room: float = (_enemy_frame.x - floorf(_enemy_frame.x * 0.5)) * enemy_px
	var ex: float = minf(roundf(w * 0.74), w - right_room - 6.0)
	ex = maxf(ex, half_w + w * 0.18)
	_enemy_base = Vector2(roundf(ex), _ground - _hover_px)
	_enemy.position = _enemy_base
	_crown.visible = boss
	_crown.scale = Vector2(_crown_scale(), _crown_scale())
	var crown_h: float = _crown_h()
	var head_y: float = _enemy_base.y - (_enemy_frame.y - _enemy_body.position.y) * enemy_px
	var crown_y: float = head_y - crown_h * 0.5 - 4.0
	var plate_floor: float = _enemy_panel.position.y + _enemy_panel.size.y + crown_h * 0.5 + 4.0 if _enemy_panel != null else 0.0
	var body_cx: float = _enemy_base.x + (_enemy_body.position.x + _enemy_body.size.x * 0.5 - floorf(_enemy_frame.x * 0.5)) * enemy_px
	_crown.position = Vector2(roundf(body_cx) - (1.0 if int(crown_h) % 2 == 1 else 0.0), roundf(maxf(crown_y, plate_floor)))
	var sw: int = maxi(16, int(_enemy_body.size.x * 0.7 * enemy_px * 0.5))
	var sh: int = maxi(4, int(sw / 7))
	_enemy_shadow.texture = pixel_shadow(sw, sh)
	_enemy_shadow.scale = Vector2(2, 2)
	_enemy_shadow.position = Vector2(roundf(body_cx) - sw, _ground - sh)
	_place_hero()
	# The FTUE "TAP!" hint sits on the monster's body (above the head is where the first
	# damage number lands). The number ladder avoids its rect.
	var ec: Vector2 = _enemy_center()
	var hint_x: float = clampf(ec.x - 120.0, 8.0, w - 248.0)
	_tap_hint.position = _snap(Vector2(hint_x, clampf(ec.y - 30.0, _plate_floor(), _ground - 64.0)))
	_tap_hint.size = Vector2(240, 60)
	_tap_hint.pivot_offset = Vector2(120, 30)
	_ladder_cache_frame = -1

## Hero frame left edge: the attack frame's spear tip lands just inside the enemy's near side.
func _place_hero() -> void:
	var ew: float = _enemy_width()
	var enemy_left: float = _enemy_center().x - ew * 0.5
	var x0: float = enemy_left + ew * 0.15 - float(int(GothicArt.HERO.tip) * hero_px)
	x0 = clampf(x0, 0.0, size.x * 0.12)
	_hero_base = Vector2(roundf(x0), _ground)
	_hero.position = _hero_base
	var hb: Array = GothicArt.HERO.body
	var hcx: float = _hero_base.x + (hb[0] + hb[2]) * 0.5 * hero_px
	var tex: Texture2D = _hero_shadow.texture
	var sw: float = float(tex.get_width()) if tex != null else 32.0
	var sh: float = float(tex.get_height()) if tex != null else 4.0
	_hero_shadow.position = Vector2(roundf(hcx - sw), _ground - sh)

## Enemy body centre (from the idle frame's opaque box, so wide attack frames do not shift it).
func _enemy_center() -> Vector2:
	var cx: float = _enemy.position.x + (_enemy_body.position.x + _enemy_body.size.x * 0.5 - floorf(_enemy_frame.x * 0.5)) * enemy_px
	var cy: float = _enemy.position.y - (_enemy_frame.y - _enemy_body.position.y - _enemy_body.size.y * 0.5) * enemy_px
	return Vector2(roundf(cx), roundf(cy))

# ------------------------------------------------------------------ state sync
func sync() -> void:
	if not _built:
		return
	_update_theme()
	var boss_like: bool = GameState.boss_look()
	var mx: float = maxf(GameState.enemy_max_hp, 1.0)
	_enemy_bar.value = clampf(GameState.enemy_hp / mx, 0.0, 1.0)
	_enemy_bar.set_boss_bar(boss_like)
	_enemy_bar.set_hot(boss_like and GameState.enraged)
	var plate = _enemy_panel.get_meta("plate")
	if plate != null:
		plate.accent = Color("e23a3a") if boss_like else UiKit.GOLD
		plate.queue_redraw()
	_enemy_hp_text.text = "%s / %s" % [GameState.format_num(ceilf(maxf(GameState.enemy_hp, 0.0))), GameState.format_num(ceilf(mx))]
	_enemy_name.text = GameState.enemy_name
	_enemy_traits.text = fit_traits(mech_text() if GameState.boss_mech_on() else GameState.enemy_traits)
	_boss_tag.visible = GameState.in_boss or GameState.dungeon_active
	_boss_tag.text = (" TOWER " if GameState.trial_kind == "tower" else (" RUSH " if GameState.trial_kind == "rush" else " DUNGEON ")) if GameState.dungeon_active else (" WARLORD " if Balance.is_warlord(GameState.stage) else " BOSS ")
	var show_dots: bool = not GameState.in_boss and not GameState.dungeon_active
	_wave_dots.visible = show_dots
	if show_dots and GameState.wave != _last_wave:
		_last_wave = GameState.wave
		for i in _wave_dots.get_child_count():
			_wave_dots.get_child(i).set_lit(i < GameState.wave)
	var php: float = clampf(GameState.player_hp / maxf(GameState.player_max_hp, 1.0), 0.0, 1.0)
	_player_bar.value = php
	_player_text.text = "Hero  %d%%" % roundi(php * 100.0)
	if boss_like:
		var left: float = GameState.boss_time_left()
		_timer_label.text = "%ds left" % ceili(left)
		_timer_label.visible = true
		var urg: Color = UiKit.DANGER
		if left < 8.0:
			urg = Color(1.0, 0.35, 0.15)
			if left < 4.0 and not _reduced():
				_timer_label.modulate = Color(1.2, 1.0, 1.0) if fmod(_time, 0.4) < 0.2 else Color.WHITE
			else:
				_timer_label.modulate = Color.WHITE
		elif left < 15.0:
			urg = Color(1.0, 0.65, 0.2)
			_timer_label.modulate = Color.WHITE
		else:
			_timer_label.modulate = Color.WHITE
		_timer_label.add_theme_color_override("font_color", urg)
		if _timer_plate != null:
			_timer_plate.accent = urg
			_timer_plate.queue_redraw()
	else:
		_timer_label.visible = false
		_timer_label.modulate = Color.WHITE
	_place_chrome()
	var low: bool = boss_like and php < 0.3
	var reduced: bool = bool(Settings.get_value("reduced_motion"))
	_hurt_edge.color.a = (0.10 + 0.06 * sin(_time * 6.0)) if (low and not reduced) else (0.08 if low else 0.0)
	_tap_hint.visible = GameState.ftue_step == 0
	if _enemy_dead and GameState.enemy_hp > 0.0:
		_enemy_dead = false
		_on_spawn()

## The backdrop comes from the biome (WorldData bg id, or today's dungeon theme) and the
## monster art from the foe GameState spawned (biome roster, elite, lieutenant, boss, Warlord).
func _update_theme() -> void:
	var biome: Dictionary = StageVariety.get_biome(GameState.stage)
	var tid: String = GameState.dungeon_theme() if GameState.dungeon_active else str(biome.get("bg", "dungeon"))
	if not GothicArt.BACKDROPS.has(tid):
		tid = "dungeon"
	var mid: String = str(GameState.enemy_art)
	if not GothicArt.MONSTERS.has(mid):
		mid = "dungeon"
	var key: String = mid + "|" + GameState.enemy_elite
	if tid != _last_theme:
		_last_theme = tid
		_set_backdrop(GothicArt.BACKDROPS[tid])
		_last_sprite = key
		_set_monster(mid)
	elif _last_sprite != key:
		_last_sprite = key
		_set_monster(mid)

## Monster art id currently drawn (tests read this).
func current_monster() -> String:
	return _monster_id

## Weak point: screen position (arena-local) of the glowing spot on the boss's body.
func weak_point_pos() -> Vector2:
	var r: Rect2 = enemy_body_rect()
	var uv: Vector2 = GameState.weak_point_uv()
	return _snap(r.position + r.size * uv)

func weak_point_radius() -> float:
	return clampf(minf(enemy_body_rect().size.x, enemy_body_rect().size.y) * 0.22, 36.0, 64.0)

## A tap counts as a weak-point hit within 1.4x the drawn radius (fingers are wide).
func is_weak_hit(pos: Vector2) -> bool:
	if not GameState.weak_point_active() or not _enemy.visible:
		return false
	return pos.distance_to(weak_point_pos()) <= weak_point_radius() * 1.4

## Pixel-art overlay for the boss mechanics: a pulsing diamond weak point, the ward bar under
## the enemy plate and a closing ring with block pips during a heavy-blow wind-up.
func _draw_mech() -> void:
	if not GameState.boss_mech_on() or not _enemy.visible:
		return
	var px: float = 4.0
	if GameState.weak_point_active():
		var c: Vector2 = weak_point_pos()
		var r: float = weak_point_radius()
		var pulse: float = 0.0 if _reduced() else (0.5 + 0.5 * sin(_time * 8.0))
		# Pale-cyan ring with a dark outline so it reads on fire and on dark bodies alike.
		var col := Color(0.7, 1.0, 1.0, 0.95)
		var ink := Color(0.04, 0.03, 0.08, 0.85)
		var rr: float = roundf((r * (0.8 + 0.2 * pulse)) / px) * px
		for pass_i in 2:
			for i in 16:
				var a: float = TAU * float(i) / 16.0
				var p: Vector2 = (c + Vector2(cos(a), sin(a)) * rr).snapped(Vector2(px, px))
				if pass_i == 0:
					_mech_layer.draw_rect(Rect2(p - Vector2(px * 2, px * 2), Vector2(px * 4, px * 4)), ink)
				else:
					_mech_layer.draw_rect(Rect2(p - Vector2(px, px), Vector2(px * 2, px * 2)), col)
		_mech_layer.draw_rect(Rect2(c - Vector2(px * 3, px * 3), Vector2(px * 6, px * 6)), ink)
		_mech_layer.draw_rect(Rect2(c - Vector2(px * 2, px * 2), Vector2(px * 4, px * 4)), col)
	var sf: float = GameState.shield_frac()
	if sf > 0.0:
		var pr: Rect2 = enemy_plate_rect()
		var bar := Rect2(pr.position.x + 8.0, pr.position.y + pr.size.y + 4.0, (pr.size.x - 16.0), 12.0)
		_mech_layer.draw_rect(bar, Color(0.05, 0.08, 0.15, 0.85))
		_mech_layer.draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2(roundf((bar.size.x - 4.0) * sf / px) * px, bar.size.y - 4.0)), Color(0.55, 0.8, 1.0))
	var wind: float = GameState.slam_windup()
	if wind > 0.0:
		var c2: Vector2 = _enemy_center()
		var k: float = clampf(wind / GameState.SLAM_WIND, 0.0, 1.0)
		var rad: float = roundf((60.0 + 120.0 * k) / px) * px
		for i in 24:
			var a2: float = TAU * float(i) / 24.0
			var p2: Vector2 = (c2 + Vector2(cos(a2), sin(a2)) * rad).snapped(Vector2(px, px))
			_mech_layer.draw_rect(Rect2(p2 - Vector2(px, px), Vector2(px * 2, px * 2)), Color(1.0, 0.3, 0.2, 0.9))
		var taps: int = int(GameState.mech.get("slam_taps", 0))
		for i in GameState.SLAM_TAPS:
			var q := Rect2(c2 + Vector2((float(i) - 2.0) * 20.0 - 6.0, rad + 12.0), Vector2(12, 12))
			_mech_layer.draw_rect(q, Color(1.0, 0.85, 0.3) if i < taps else Color(0.25, 0.1, 0.1, 0.9))

## Fits a trait line into the trait label: keeps whole traits from the front and replaces the
## rest with "+N"; an elite's "(description)" is dropped first when space is short.
func fit_traits(text: String) -> String:
	if text == "" or _enemy_traits == null:
		return text
	var w: float = _enemy_traits.size.x
	if w < 40.0:
		return text
	if _traits_cache[0] == text and is_equal_approx(float(_traits_cache[1]), w):
		return str(_traits_cache[2])
	var out: String = _fit_traits_uncached(text, w)
	_traits_cache = [text, w, out]
	return out

func _fit_traits_uncached(text: String, w: float) -> String:
	var font: Font = _enemy_traits.get_theme_font("font")
	var fs: int = _enemy_traits.get_theme_font_size("font_size")
	var fits := func(t: String) -> bool:
		return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w - 2.0
	if fits.call(text):
		return text
	var sep: String = "  " if text.find(", ") == -1 and text.find("  ") != -1 else ", "
	var parts: PackedStringArray = text.split(sep, false)
	var p0: String = parts[0]
	if p0.find(" (") != -1:
		parts[0] = p0.substr(0, p0.find(" ("))
		if fits.call(sep.join(parts)):
			return sep.join(parts)
	for k in range(parts.size() - 1, 0, -1):
		var t: String = sep.join(parts.slice(0, k)) + "  +%d" % (parts.size() - k)
		if fits.call(t):
			return t
	return parts[0]

## Text for the boss plate's trait row: live mechanic state.
func mech_text() -> String:
	if not GameState.boss_mech_on():
		return ""
	var parts: PackedStringArray = []
	var ms: Array = GameState.phase_mechanics()
	if GameState.boss_phase > 0 or GameState.phase_mechanics(0).size() > 0 or (GameState.boss_def.get("phases", []) as Array).size() > 1:
		parts.append("Phase %d/%d" % [GameState.boss_phase + 1, (GameState.boss_def.get("phases", [[]]) as Array).size()])
	if GameState.shield_frac() > 0.0:
		parts.append("Ward %d%%" % roundi(GameState.shield_frac() * 100.0))
	if float(GameState.mech.get("stun_t", 0.0)) > 0.0:
		parts.append("Stunned")
	if GameState.weak_point_active():
		parts.append("Weak point!")
	if GameState.slam_windup() > 0.0:
		parts.append("Block: tap!")
	var ec: float = GameState.enrage_clock()
	if ec > 0.0 and not GameState.enraged:
		parts.append("Enrage %ds" % ceili(ec))
	elif GameState.enraged:
		parts.append("Enraged")
	return "  ".join(parts)

func apply_cosmetics() -> void:
	var tint: Dictionary = CosmeticsData.get_item(str(GameState.cosmetics.get("tint", "tint_default")))
	_hero.modulate = tint.get("color", Color.WHITE)
	var fr: Dictionary = CosmeticsData.get_item(str(GameState.cosmetics.get("frame", "frame_default")))
	_frame.accent = fr.get("color", UiKit.GOLD)
	_frame.queue_redraw()
	# Palette skin
	var sk: Dictionary = CosmeticsData.get_item(str(GameState.cosmetics.get("skin", "skin_default")))
	if _hero_mat != null:
		_hero_mat.set_shader_parameter("hue_shift", float(sk.get("hue", 0.0)))
		_hero_mat.set_shader_parameter("sat_mul", float(sk.get("sat", 1.0)))
		_hero_mat.set_shader_parameter("val_mul", float(sk.get("val", 1.0)))
	# Tap effect
	var tp: Dictionary = CosmeticsData.get_item(str(GameState.cosmetics.get("tap", "tap_default")))
	if tp.is_empty():
		tp = CosmeticsData.get_item("tap_default")
	_tap_amount = int(tp.get("amount", 10))
	_spark.color = Color.WHITE
	var ramp := Gradient.new()
	ramp.set_color(0, tp.get("color", Color(1.0, 0.92, 0.6)))
	ramp.set_color(1, (tp.get("c2", tp.get("color", Color.WHITE)) as Color) * Color(1, 1, 1, 0.6))
	_spark.color_ramp = ramp
	_spark.gravity = Vector2(0, float(tp.get("grav", 500.0)))
	var v: float = float(tp.get("vel", 240.0))
	_spark.initial_velocity_min = v * 0.65
	_spark.initial_velocity_max = v * 1.35
	# Backdrop theme
	_theme = CosmeticsData.get_item(str(GameState.cosmetics.get("theme", "theme_default")))
	_apply_theme()

## Grade the current backdrop with the chosen theme (layers tinted, sky mixed).
func _apply_theme() -> void:
	if _bg == null:
		return
	var amt: float = clampf(float(_theme.get("amt", 0.0)), 0.0, 1.0)
	var sky_c: Color = _theme.get("sky", Color.BLACK)
	_bg.modulate = _theme.get("mod", Color.WHITE)
	_bg_fill.color = _sky_base.lerp(sky_c, amt)
	_under.color = _under_base * (_theme.get("mod", Color.WHITE) as Color)

# ------------------------------------------------------------------ input
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit(event.position)
		accept_event()

# ------------------------------------------------------------------ feedback
func _reduced() -> bool:
	return bool(Settings.get_value("reduced_motion"))

func shake(amount: float) -> void:
	if Settings.shake_enabled():
		_shake_amp = minf(maxf(_shake_amp, amount), 14.0)

func flash(alpha: float, col: Color = Color.WHITE) -> void:
	if _reduced():
		return
	_flash.color = Color(col.r, col.g, col.b, alpha)

func on_tap_feedback(pos: Vector2, hit: bool) -> void:
	if not hit:
		return
	_spark.position = pos
	_spark.amount = maxi(3, _tap_amount / 2) if _reduced() else _tap_amount
	_spark.restart()
	_spark.emitting = true
	effects_spawned += 1

## Freeze the fighters for a few frames on heavy hits (crits, kills, Power Strike).
## Visual only: the simulation in GameState keeps its own clock.
func hit_stop(sec: float) -> void:
	if sec < 0.09 and _stop_cool > 0.0:
		return
	_stop_t = maxf(_stop_t, sec)
	_stop_cool = 0.22
	hitstops_total += 1

func enemy_global_center() -> Vector2:
	if not _built:
		return global_position + size * 0.5
	return get_global_transform() * _enemy_center()

func _show_spark(pos: Vector2) -> void:
	if _reduced():
		return
	_hit_spark.position = Vector2(roundf(pos.x / 2.0) * 2.0, roundf(pos.y / 2.0) * 2.0)
	_hit_spark.modulate = Color.WHITE
	_hit_spark.scale = Vector2(SPARK_SCALE, SPARK_SCALE)
	_hit_spark.visible = true
	_hit_spark_t = 0.12

func on_damage(amount: float, is_tap: bool, is_crit: bool) -> void:
	_hit_t = 0.12
	_flash_amt = (0.85 if (is_crit or is_tap) else 0.55) * (0.5 if _reduced() else 1.0)
	# Every tap is a spear thrust (restarted once the thrust is past its strike frame, so
	# fast tapping keeps the hero jabbing); auto hits thrust when the hero is not already.
	var attacking: bool = _hero.animation == "attack" and _hero.is_playing()
	if is_tap:
		_kb_t = 0.12
		if not attacking or _hero.frame >= 2:
			_play_hero("attack")
	else:
		_lunge_t = 0.18
		if not attacking:
			_play_hero("attack")
		_spawn_volley()
	# Monster reaction: its pack hurt frames where it has them (fire skull), otherwise the white
	# flash + knockback. Never interrupts its own attack or spawn.
	var ea: String = str(_enemy.animation)
	if ea == "idle" or ea == "hurt":
		_play_enemy("hurt")
	# Monsters without pack hurt frames recoil 1-2 art pixels away from the hero, squash
	# for a tenth of a second and flash red (crits still flash white).
	if not has_hurt_frames():
		_kb_t = 0.0
		if not _reduced():
			_recoil_t = RECOIL_LEN
			_squash_t = SQUASH_LEN
		_flash_col = Color.WHITE if is_crit else HURT_TINT
		_flash_amt = (0.85 if is_crit else 0.45) * (0.5 if _reduced() else 1.0)
		_flash_mat.set_shader_parameter("flash_col", _flash_col)
	elif _flash_col != Color.WHITE:
		_flash_col = Color.WHITE
		_flash_mat.set_shader_parameter("flash_col", _flash_col)
	if is_crit:
		shake(7.0)
		flash(0.14, Color(1.0, 0.55, 0.2))
		_crit_ring_t = 0.28
		hit_stop(HITSTOP_CRIT)
		_show_spark(_enemy_center() + Vector2(-_enemy_width() * 0.25, -_enemy_height() * 0.1))
	if bool(Settings.get_value("damage_numbers")):
		if is_tap:
			_number_merge(CH_TAP, amount, Color("ffd166"))
		else:
			_number_merge(CH_AUTO, amount, Color(0.92, 0.9, 0.96))
		if is_crit:
			_number_show(CH_CRIT, "CRIT " + _fmt_amount(amount), Color("ff7a45"))

## True when the current monster's pack has hurt frames (only the fire skull does).
func has_hurt_frames() -> bool:
	return _enemy.sprite_frames != null and _enemy.sprite_frames.has_animation("hurt")

## Whole art pixels the monster is currently pushed back by its recoil (tests read it).
func recoil_art_px() -> int:
	if _recoil_t <= 0.0:
		return 0
	return 2 if _recoil_t > RECOIL_LEN * 0.5 else 1

## Current hit-flash colour and strength (tests read them).
func flash_state() -> Dictionary:
	return {"col": _flash_col, "amt": _flash_amt}

## A tap during a boss's entrance banner hits its shield: a small pale-blue spark where
## the finger landed and a "Shielded" note in the tap row, so the tap visibly registers.
func on_shielded_tap(pos: Vector2) -> void:
	shielded_taps += 1
	var ec: Vector2 = _enemy_center()
	var p: Vector2 = pos if Rect2(Vector2.ZERO, size).has_point(pos) else ec
	_hit_spark.position = Vector2(roundf(p.x / 2.0) * 2.0, roundf(p.y / 2.0) * 2.0)
	_hit_spark.modulate = SHIELD_TINT
	_hit_spark.scale = Vector2(maxf(1.0, SPARK_SCALE - 1.0), maxf(1.0, SPARK_SCALE - 1.0))
	_hit_spark.visible = true
	_hit_spark_t = 0.12
	effects_spawned += 1
	_number_show(CH_TAP, "Shielded", SHIELD_TINT)

func on_kill(gold: float, was_boss: bool) -> void:
	_enemy_dead = true
	var eth: float = _enemy_height()
	var anim: String = "boss" if was_boss and _death.sprite_frames.has_animation("boss") else "pop"
	var dtex: Texture2D = _death.sprite_frames.get_frame_texture(anim, 0)
	var dw: float = float(dtex.get_width()) if dtex != null else 42.0
	var dh: float = float(dtex.get_height()) if dtex != null else 52.0
	# The burst sits on the body at the scene's pixel size (one step up for bosses, or down
	# for a tiny foe so the burst is not taller than it).
	death_px = clampi(roundi(eth * 0.9 / dh), maxi(1, art_px - 1), art_px + (1 if was_boss else 0))
	_death.scale = Vector2(death_px, death_px)
	_death.offset = -Vector2(floorf(dw * 0.5), floorf(dh * 0.5))
	_death_center = _snap(_enemy_center())
	_death.position = _death_center
	_death.visible = true
	_death.play(anim)
	death_started_msec = Time.get_ticks_msec()
	_enemy.visible = false
	_flash_amt = 0.0
	var streak: int = int(GameState.kill_streak_count)
	# Coins fly from here to the gold chip (Main's CoinFlight layer, launched with
	# death_lead() of delay so the body bursts first); the arena pauses a beat so the kill lands.
	hit_stop(HITSTOP_BOSS_KILL if was_boss else HITSTOP_KILL)
	effects_spawned += 1
	# Kill gold has its own label at the enemy's feet (with the coin flight to the chip).
	if bool(Settings.get_value("damage_numbers")):
		_number_show(CH_GOLD, "+" + GameState.format_num(floorf(gold) if gold >= 1.0 else gold), UiKit.GOLD)
	# The next foe starts fresh totals.
	_ch_hold[CH_TAP] = minf(_ch_hold[CH_TAP], 0.0)
	_ch_hold[CH_AUTO] = minf(_ch_hold[CH_AUTO], 0.0)
	if was_boss:
		shake(10.0 + mini(4.0, float(streak) * 0.05))
		flash(0.3)
	elif streak >= 5 and not _reduced():
		shake(2.0 + mini(3.0, float(streak) * 0.04))
	_refresh_streak()

func _on_spawn() -> void:
	_enemy.visible = true
	_recoil_t = 0.0
	_squash_t = 0.0
	_flash_col = Color.WHITE
	_flash_mat.set_shader_parameter("flash_col", _flash_col)
	_place_enemy()
	_spawn_t = 0.0
	# Monsters with a rise animation (the dungeon skeleton) climb out of the ground.
	if not _play_enemy("spawn"):
		_enemy.play("idle")

## Seconds Main waits after a kill before the coins leave the body (the death burst leads).
func death_lead() -> float:
	return 0.0 if _reduced() else DEATH_LEAD

## The monster strikes: its pack attack animation (where it has one) and the hero's hurt frame.
func on_player_hurt(_amount: float) -> void:
	if _enemy.visible and str(_enemy.animation) != "spawn":
		_play_enemy("attack")
	if not (_hero.animation == "attack" and _hero.is_playing()):
		_play_hero("hurt")
	if GameState.in_boss or GameState.dungeon_active:
		shake(2.5)

func on_skill(sid: String, amount: float) -> void:
	var tele_col := Color(1.0, 0.75, 0.35, 0.28)
	match sid:
		"meteor":
			tele_col = Color(1.0, 0.45, 0.15, 0.35)
			shake(12.0)
			flash(0.35, Color(1.0, 0.6, 0.3))
			hit_stop(HITSTOP_STRIKE)
			_flash_amt = 1.0
		"power_strike":
			tele_col = Color(0.95, 0.9, 1.0, 0.22)
			shake(9.0)
			flash(0.12)
			_power_strike_fx()
		"gold_rush":
			tele_col = Color(1.0, 0.85, 0.25, 0.28)
			flash(0.25, UiKit.GOLD)
		"berserk":
			tele_col = Color(1.0, 0.25, 0.25, 0.3)
			flash(0.25, UiKit.DANGER)
	if not _reduced():
		_skill_tele.color = tele_col
		_telegraph_t = 0.22
	if amount > 0.0 and bool(Settings.get_value("damage_numbers")):
		_number_show(CH_SKILL, GameState.format_num(amount) + "!", Color("ffb347"))

## Power Strike: a big pixel slash across the enemy, white flash, hero lunge and a short
## freeze so the hit reads as one heavy blow.
func _power_strike_fx() -> void:
	_flash_amt = 1.0
	_lunge_t = 0.18
	if _hero.animation != "attack" or not _hero.is_playing():
		_play_hero("attack")
	hit_stop(HITSTOP_STRIKE)
	if not _reduced():
		var ec: Vector2 = _enemy_center()
		_slash.position = Vector2(roundf(ec.x - 10.0), roundf(ec.y - _enemy_height() * 0.05))
		_slash.visible = true
		_slash.modulate.a = 1.0
		_slash_t = 0.26
	_show_spark(_enemy_center())
	effects_spawned += 1

func on_enrage() -> void:
	_enrage_pulse = 1.2
	banner("ENRAGED!", Color("ff3d2e"), "Hits faster — finish it!")
	shake(8.0)
	flash(0.4, Color(1.0, 0.2, 0.1))

func on_kill_streak(count: int) -> void:
	_refresh_streak()
	if count >= 5:
		banner("%dx streak!" % count, UiKit.GOLD)

func _refresh_streak() -> void:
	if _streak_label == null:
		return
	var n: int = int(GameState.kill_streak_count)
	if n >= 3:
		_streak_label.text = "Streak %dx" % n
		_streak_label.visible = true
	else:
		_streak_label.visible = false

## plate = true puts the text on a ribbon (victory, defeat, new realm); light callouts like
## streaks stay as bare outlined text so they do not cover the fight.
func banner(text: String, col: Color = UiKit.GOLD, sub: String = "", plate: bool = false) -> void:
	if intro_active() and not plate:
		return
	_banner.text = text
	_banner.add_theme_color_override("font_color", col)
	_banner_sub.text = sub
	if _banner_plate != null:
		_banner_plate.accent = col
		_banner_plate.queue_redraw()
	var tw := create_tween()
	_banner.modulate.a = 1.0
	_banner_sub.modulate.a = 1.0 if sub != "" else 0.0
	_banner_plate.modulate.a = 1.0 if plate else 0.0
	# Text never scales (pixel font stays on its grid): the banner drops in by whole pixels.
	var by: float = roundf(size.y * 0.34)
	if not _reduced():
		_banner.modulate.a = 0.0
		tw.tween_property(_banner, "modulate:a", 1.0, 0.12)
		tw.parallel().tween_method(func(v: float) -> void: _banner.position.y = roundf(v / 2.0) * 2.0, by - 16.0, by, 0.18)
	tw.tween_interval(1.25 if plate else 1.1)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(_banner_sub, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(_banner_plate, "modulate:a", 0.0, 0.35)

## On-screen size of the monster's body (idle frame's opaque box).
func _enemy_height() -> float:
	if _enemy.sprite_frames == null:
		return ENEMY_TARGET_H
	return _enemy_body.size.y * absf(_enemy_scale.y)

func _enemy_width() -> float:
	if _enemy.sprite_frames == null:
		return ENEMY_TARGET_H
	return _enemy_body.size.x * absf(_enemy_scale.x)

func _fmt_amount(amount: float) -> String:
	return GameState.format_num(ceilf(amount) if amount < 1000.0 else amount)

## Number row size used for placement (32 px font; the widest common text is ~"CRIT 999.9K").
const LADDER_COL_W := 280.0
const LADDER_ROW_H := 40.0

## Screen rect of the monster's idle body.
func enemy_body_rect() -> Rect2:
	var c: Vector2 = _enemy_center()
	var bw: float = _enemy_width()
	var bh: float = _enemy_height()
	return Rect2(c.x - bw * 0.5, c.y - bh * 0.5, bw, bh)

## Screen rect of the boss crown (empty when hidden).
func crown_rect() -> Rect2:
	if not _crown.visible or _crown.texture == null:
		return Rect2()
	var cs: Vector2 = Vector2(_crown.texture.get_size()) * _crown.scale
	return Rect2(_crown.position - cs * 0.5, cs)

## Screen rect of the enemy name / health plate.
func enemy_plate_rect() -> Rect2:
	if _enemy_panel == null or not is_instance_valid(_enemy_panel):
		return Rect2(12, 8, size.x - 24, 96)
	return Rect2(_enemy_panel.position, _enemy_panel.size)

func tap_hint_rect() -> Rect2:
	if not _tap_hint.visible:
		return Rect2()
	return Rect2(_tap_hint.position, _tap_hint.size)

func _player_plate_rect() -> Rect2:
	var pbar: Control = get_node_or_null("PlayerHP")
	return Rect2(pbar.position, pbar.size) if pbar != null else Rect2(12, size.y - 78, 236, 68)

## Number ladder: four rows (skill, crit, tap, auto) in one column that must stay clear of
## the enemy plate, the boss crown, the monster's body, the TAP! hint and the player plate.
## Tries, in order: open sky above the head (and crown); a column over the hero, left of the
## monster; the strip just under the plate. Returns (x, bottom-row centre y, candidate).
func _ladder() -> Vector3:
	var f: int = Engine.get_process_frames()
	if f == _ladder_cache_frame:
		return _ladder_cache
	var plate: Rect2 = enemy_plate_rect().grow(4.0)
	# Hard limits: plate, crown, hero plate, TAP! hint. Soft: the monster's body.
	var hard: Array = [plate, _player_plate_rect().grow(4.0)]
	var cr: Rect2 = crown_rect()
	if cr.has_area():
		hard.append(cr.grow(6.0))
	var hr: Rect2 = tap_hint_rect()
	if hr.has_area():
		hard.append(hr.grow(4.0))
	var sr: Rect2 = streak_rect()
	if sr.has_area():
		hard.append(sr.grow(4.0))
	var body: Rect2 = enemy_body_rect()
	var hb: Array = GothicArt.HERO.body
	var hero_top: float = _ground - float(hb[3] - hb[1]) * hero_px
	var soft: Array = hard.duplicate()
	soft.append(body.grow(2.0))
	# The hero's body is soft too, so no number sits on the hero's head.
	soft.append(Rect2(_hero_base.x + float(hb[0]) * hero_px, hero_top, float(hb[2] - hb[0]) * hero_px, _ground - hero_top).grow(2.0))
	var w: float = size.x
	var half: float = LADDER_COL_W * 0.5
	var top_y: float = body.position.y
	if cr.has_area():
		top_y = minf(top_y, cr.position.y)
	var cx: float = clampf(body.get_center().x, half + 6.0, w - half - 6.0)
	var lx: float = clampf(minf(body.position.x - half - 6.0, _hero_base.x + (hb[0] + hb[2]) * 0.5 * hero_px), half + 6.0, w - half - 6.0)
	var under: float = plate.end.y + 10.0 + LADDER_STEP * 3.0 + LADDER_ROW_H * 0.5
	var cands: Array = [
		Vector3(cx, top_y - 10.0 - LADDER_ROW_H * 0.5, 0),                                  # sky above head / crown
		Vector3(lx, minf(hero_top - 12.0 - LADDER_ROW_H * 0.5, body.end.y - LADDER_ROW_H * 0.5), 1),   # over the hero
		Vector3(lx, under, 2),                                                              # under the plate, left
	]
	var pick: Vector3 = Vector3(-1, 0, -1)
	for c in cands:
		if _ladder_ok(c.x, c.y, soft):
			pick = c
			break
	if pick.z < 0.0:
		# Under the plate, sliding right in 16 px steps: clear of the body if possible, else
		# clear of the plate / crown / hint only.
		for avoid in [soft, hard]:
			var x: float = half + 6.0
			while x <= w - half - 6.0 and pick.z < 0.0:
				if _ladder_ok(x, under, avoid):
					pick = Vector3(x, under, 3)
				x += 16.0
			if pick.z >= 0.0:
				break
	if pick.z < 0.0:
		pick = Vector3(lx, under, 4)
	_ladder_cache = Vector3(roundf(pick.x / 2.0) * 2.0, roundf(pick.y / 2.0) * 2.0, pick.z)
	_ladder_cache_frame = f
	return _ladder_cache

func _ladder_ok(x: float, base_y: float, avoid: Array) -> bool:
	for slot in 4:
		var r := Rect2(x - LADDER_COL_W * 0.5, base_y - float(slot) * LADDER_STEP - LADDER_ROW_H * 0.5 - 8.0, LADDER_COL_W, LADDER_ROW_H + 8.0)
		if r.position.y < 0.0 or r.end.y > _ground + 20.0 or r.position.x < 0.0 or r.end.x > size.x:
			return false
		for a in avoid:
			if r.intersects(a):
				return false
	return true

## Where a channel's label sits (its centre): the ladder above, gold at the monster's feet.
func channel_anchor(ch: int) -> Vector2:
	if ch == CH_GOLD:
		var gx: float = enemy_body_rect().get_center().x
		var gy: float = minf(_ground + 22.0, size.y - 30.0)
		var pp: Rect2 = _player_plate_rect().grow(4.0)
		if gy + 20.0 > pp.position.y:
			gx = maxf(gx, pp.end.x + 100.0)
		return _snap(Vector2(clampf(gx, 110.0, size.x - 110.0), gy))
	var lad: Vector3 = _ladder()
	var slot: int = [3, 2, 0, 1][ch]
	if lad.z >= 2.0:
		# Hanging from the plate: the same block, read top-down (tap row nearest the plate), so the
		# busiest rows sit above the fighters' heads instead of on them.
		return Vector2(lad.x, lad.y - LADDER_STEP * 3.0 + float(slot) * LADDER_STEP)
	return Vector2(lad.x, lad.y - float(slot) * LADDER_STEP)

## Adds a hit to a merging channel (tap or auto): keeps one rising total while hits keep
## landing, starts a new total after a pause.
func _number_merge(ch: int, amount: float, col: Color) -> void:
	if _ch_hold[ch] > 0.0:
		_ch_total[ch] += amount
		_ch_hits[ch] += 1
		merged_hits += 1
	else:
		_ch_total[ch] = amount
		_ch_hits[ch] = 1
	var txt: String = _fmt_amount(_ch_total[ch])
	if _ch_hits[ch] >= 3:
		txt += "  x%d" % _ch_hits[ch]
	_number_put(ch, txt, col, MERGE_HOLD)

func _number_show(ch: int, txt: String, col: Color) -> void:
	_number_put(ch, txt, col, SHOW_HOLD)

func _number_put(ch: int, txt: String, col: Color, hold: float) -> void:
	var l: Label = _floaters[ch]
	l.text = txt
	l.add_theme_color_override("font_color", col)
	_ch_hold[ch] = hold
	_ch_fade[ch] = FADE_LEN
	_ch_hop[ch] = 0.0 if _reduced() else 0.06
	l.modulate.a = 1.0
	l.visible = true
	_place_number(ch)
	effects_spawned += 1

func _place_number(ch: int) -> void:
	var l: Label = _floaters[ch]
	var c: Vector2 = channel_anchor(ch)
	var rise: float = 0.0
	if _ch_hold[ch] <= 0.0 and not _reduced():
		rise = roundf((1.0 - _ch_fade[ch] / FADE_LEN) * 6.0 / 2.0) * 2.0
	var hop: float = 2.0 if _ch_hop[ch] > 0.0 else 0.0
	l.position = Vector2(roundf(c.x - l.size.x * 0.5), roundf(c.y - l.size.y * 0.5 - rise - hop))

## The kill-streak counter's text box while it shows (numbers keep clear of it).
func streak_rect() -> Rect2:
	if _streak_label == null or not _streak_label.visible or _streak_label.text == "":
		return Rect2()
	var f: Font = _streak_label.get_theme_font("font")
	var tw: float = f.get_string_size(_streak_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _streak_label.get_theme_font_size("font_size")).x
	return Rect2(_streak_label.position, Vector2(minf(_streak_label.size.x, tw + 12.0), _streak_label.size.y))

## Visible damage / gold numbers right now (at most CHANNELS).
func active_floaters() -> int:
	var n: int = 0
	for l in _floaters:
		if l.visible:
			n += 1
	return n

## Screen rects of the visible numbers (tests check they never overlap).
func floater_rects() -> Array:
	var out: Array = []
	for l in _floaters:
		if l.visible:
			var f: Font = l.get_theme_font("font")
			var fsz: int = l.get_theme_font_size("font_size")
			var tw: float = f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x if f != null else 100.0
			var fh: float = f.get_height(fsz) if f != null else l.size.y
			out.append(Rect2(l.position.x + (l.size.x - tw) * 0.5, l.position.y, tw, fh))
	return out

# ------------------------------------------------------------------ per-frame (cheap)
func _process(delta: float) -> void:
	if not _built:
		return
	_tick_volleys(delta)
	if _intro_t >= 0.0:
		_intro_t += delta
		if _intro_t >= INTRO_LEN:
			_intro_t = -1.0
			_intro_root.visible = false
		else:
			_apply_intro(_intro_t)
	if _stop_cool > 0.0:
		_stop_cool -= delta
	if _stop_t > 0.0:
		# Hit-stop: fighters, effects and numbers hold for a few frames.
		_stop_t -= delta
		_hero.speed_scale = 0.0
		_enemy.speed_scale = 0.0
		_death.speed_scale = 0.0
		return
	if _hero.speed_scale != 1.0:
		_hero.speed_scale = 1.0
		_enemy.speed_scale = 1.0
		_death.speed_scale = 1.0
	if _flash_amt > 0.0 or _flash_shown > 0.0:
		_flash_amt = maxf(0.0, _flash_amt - delta * 7.0)
		_flash_shown = _flash_amt
		_flash_mat.set_shader_parameter("flash", _flash_amt)
	if _slash_t > 0.0:
		_slash_t -= delta
		_slash.modulate.a = clampf(_slash_t / 0.12, 0.0, 1.0)
		if _slash_t <= 0.0:
			_slash.visible = false
	if _hit_spark_t > 0.0:
		_hit_spark_t -= delta
		if _hit_spark_t <= 0.0:
			_hit_spark.visible = false
	_time += delta
	var reduced: bool = _reduced()
	# hero lunge
	var lunge: float = 0.0
	if _lunge_t > 0.0:
		_lunge_t -= delta
		lunge = sin(clampf(_lunge_t / 0.18, 0.0, 1.0) * PI) * 26.0
	# The pack idle cycle already breathes, so no extra bob; the lunge moves whole art
	# pixels of the hero's scale so the sprite stays on the scene's pixel grid.
	var hp: float = float(maxi(hero_px, 1))
	_hero.position = _hero_base + Vector2(roundf(lunge / hp) * hp, 0.0)
	# enemy hit flash / knockback / spawn fade
	if _enemy.visible:
		var kb: float = 0.0
		if _kb_t > 0.0:
			_kb_t -= delta
			kb = sin(clampf(_kb_t / 0.12, 0.0, 1.0) * PI) * 14.0
		var bob_e: float = 0.0 if reduced else sin(_time * 2.4)
		# Knockback and the flyers' hover bob move whole art pixels of the monster's scale.
		var ep: float = float(maxi(enemy_px, 1))
		var bob_px: float = ep if (_hover_px > 0.0 and bob_e > 0.5) else 0.0
		var recoil: float = float(recoil_art_px()) * ep
		if _recoil_t > 0.0:
			_recoil_t -= delta
		_enemy.position = _enemy_base + Vector2(roundf(kb / ep) * ep + recoil, -bob_px)
		# Squash: a tenth of a second ~8% wider and ~8% shorter, sized to whole screen pixels and
		# anchored at the feet; the sprite is back on its integer scale afterwards.
		if _squash_t > 0.0:
			_squash_t -= delta
			if _squash_t > 0.0:
				var fw: float = _enemy_frame.x * ep
				var fh: float = _enemy_frame.y * ep
				var sw: float = fw + 2.0 * maxf(ep, roundf(fw * 0.04))
				var sh: float = fh - maxf(ep, roundf(_enemy_body.size.y * ep * 0.08))
				_enemy.scale = Vector2(signf(_enemy_scale.x) * sw / _enemy_frame.x, sh / _enemy_frame.y)
			else:
				_enemy.scale = _enemy_scale
		elif _enemy.scale != _enemy_scale:
			_enemy.scale = _enemy_scale
		var tint: Color = _enemy.get_meta("tint", Color.WHITE)
		if _hit_t > 0.0:
			_hit_t -= delta
		if _enemy.modulate != tint and _enrage_pulse <= 0.0 and _spawn_t >= 1.0:
			_enemy.modulate = tint
		if _spawn_t < 1.0:
			# Spawn: fade in from a white silhouette (no sub-pixel scaling of the sprite).
			_spawn_t = minf(1.0, _spawn_t + delta * 5.0)
			var a: float = 1.0 if reduced else ease(_spawn_t, 0.5)
			_enemy.modulate = Color(tint.r, tint.g, tint.b, tint.a * a)
			if not reduced:
				_flash_amt = maxf(_flash_amt, 1.0 - _spawn_t)
	if not reduced:
		_drift_t += delta
		_apply_drift()
		if _ambient_layer != null:
			_ambient_layer.queue_redraw()
	# screen shake
	if _shake_amp > 0.05:
		_shake_root.position = (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amp / 2.0).round() * 2.0
		_shake_amp = move_toward(_shake_amp, 0.0, delta * 40.0)
	elif _shake_root.position != Vector2.ZERO:
		_shake_root.position = Vector2.ZERO
		_shake_amp = 0.0
	if _flash.color.a > 0.0:
		_flash.color.a = maxf(0.0, _flash.color.a - delta * 2.2)
	if _telegraph_t > 0.0:
		_telegraph_t -= delta
		_skill_tele.color.a = maxf(0.0, _skill_tele.color.a - delta * 1.6)
	elif _skill_tele.color.a > 0.0:
		_skill_tele.color.a = 0.0
	if _enrage_pulse > 0.0:
		_enrage_pulse -= delta
		if GameState.enraged and _enemy.visible and not reduced:
			_enemy.modulate = _enemy.get_meta("tint", Color.WHITE).lerp(Color(1.6, 0.5, 0.4), 0.35 + 0.2 * sin(_time * 10.0))
	if _crit_ring_t > 0.0:
		# Crits read through the white flash, spark and knockback; the sprite keeps its
		# whole-number scale.
		_crit_ring_t -= delta
	if _streak_label != null and _streak_label.visible:
		if int(GameState.kill_streak_count) < 3:
			_streak_label.visible = false
		elif not reduced:
			_streak_label.modulate.a = 0.75 + 0.25 * signf(sin(_time * 8.0))
	# Boss hit telegraph: brief edge pulse when the next hit is <0.35s away
	if GameState.in_boss or GameState.dungeon_active:
		var tel: float = GameState.boss_hit_telegraph()
		if tel > 0.0 and tel < 0.35 and not reduced:
			_hurt_edge.color = Color(0.95, 0.35, 0.15, 0.12 + 0.1 * (1.0 - tel / 0.35))
	if _tap_hint.visible:
		_tap_hint.modulate.a = 1.0 if (reduced or sin(_time * 6.0) > -0.3) else 0.55
	if _mech_layer != null:
		# Perf: only redraw the overlay while a mechanic shows (plus one frame to clear it).
		var mech_on: bool = GameState.boss_mech_on()
		if mech_on or _mech_was_on:
			_mech_layer.queue_redraw()
		_mech_was_on = mech_on
		if mech_on and _enemy.visible and GameState.shield_frac() > 0.0 and _enrage_pulse <= 0.0 and _spawn_t >= 1.0:
			_enemy.modulate = _enemy.get_meta("tint", Color.WHITE).lerp(Color(0.6, 0.85, 1.3), 0.3)
	for ch in CHANNELS:
		var fl: Label = _floaters[ch]
		if not fl.visible:
			continue
		if _ch_hop[ch] > 0.0:
			_ch_hop[ch] -= delta
		if _ch_hold[ch] > 0.0:
			_ch_hold[ch] -= delta
		else:
			_ch_fade[ch] -= delta
			if _ch_fade[ch] <= 0.0:
				fl.visible = false
				continue
			fl.modulate.a = clampf(_ch_fade[ch] / FADE_LEN, 0.0, 1.0)
		_place_number(ch)

# ------------------------------------------------------------------ Hero volleys
## Party heroes (not the Ember Knight you play) weighted by their DPS, refreshed every 2 s.
func _volley_weights() -> Array:
	if _volley_w_t > 0.0:
		return _volley_w
	_volley_w_t = 2.0
	_volley_w = []
	var acc: float = 0.0
	var lv: Array = GameState.hero_levels
	var best: float = 0.0
	var raw: Array = []
	for i in range(1, mini(lv.size(), HeroesData.HEROES.size())):
		if int(lv[i]) > 0:
			var d: float = Balance.hero_dps(i, int(lv[i]))
			raw.append([i, d])
			best = maxf(best, d)
	for r in raw:
		# a floor of 5% of the strongest keeps weaker heroes visible now and then
		acc += maxf(float(r[1]), best * 0.05) / maxf(best, 1e-300)
		_volley_w.append([int(r[0]), acc])
	return _volley_w

func _spawn_volley() -> void:
	if _reduced() or _volley_cool > 0.0 or _volleys.size() >= VOLLEY_MAX or not _enemy.visible:
		return
	var w: Array = _volley_weights()
	if w.is_empty():
		return
	var roll: float = randf() * float(w[w.size() - 1][1])
	var hi: int = int(w[0][0])
	for e in w:
		if roll <= float(e[1]):
			hi = int(e[0])
			break
	var h: Dictionary = HeroesData.HEROES[hi]
	var px: float = float(maxi(1, hero_px))
	var from := _hero_base + Vector2(roundf(randf_range(4.0, 30.0)) * px, -roundf(randf_range(26.0, 44.0)) * px)
	var to := _enemy_center() + Vector2(roundf(randf_range(-6.0, 6.0)) * px, roundf(randf_range(-8.0, 8.0)) * px)
	if str(h.role) == "Tank":
		from = Vector2(_hero_base.x + 40.0 * px, _ground - 3.0 * px)
		to = Vector2(_enemy_center().x, _ground - 3.0 * px)
	_volleys.append({"role": str(h.role), "col": Color(h.color), "from": from, "to": to, "t": 0.0})
	_volley_cool = VOLLEY_COOL
	volleys_total += 1

func _tick_volleys(delta: float) -> void:
	_volley_w_t -= delta
	if _volley_cool > 0.0:
		_volley_cool -= delta
	if _volleys.is_empty():
		return
	# Perf: in place (filter() built a new Array and a lambda call per volley every frame).
	for j in range(_volleys.size() - 1, -1, -1):
		var v: Dictionary = _volleys[j]
		v.t = float(v.t) + delta
		if float(v.t) >= VOLLEY_LEN:
			_volleys.remove_at(j)
	_volley_layer.queue_redraw()

func _px_rect(c: Vector2, w: float, h: float, col: Color) -> void:
	var px: float = float(maxi(1, hero_px))
	w = roundf(w * 1.5)
	h = roundf(h * 1.5)
	_volley_layer.draw_rect(Rect2(Vector2(roundf(c.x / px) * px, roundf(c.y / px) * px) - Vector2(w, h) * px * 0.5, Vector2(w, h) * px), col)

func _draw_volleys() -> void:
	for v in _volleys:
		var k: float = clampf(float(v.t) / VOLLEY_LEN, 0.0, 1.0)
		var col: Color = v.col
		var lite: Color = col.lightened(0.45)
		var from: Vector2 = v.from
		var to: Vector2 = v.to
		var dir: Vector2 = (to - from).normalized()
		var p: Vector2 = from.lerp(to, k)
		match str(v.role):
			"Ranger":
				for j in 5:
					_px_rect(p - dir * float(j) * float(hero_px) * 1.5, 1.5, 1.5, col if j > 0 else lite)
			"Mage":
				_px_rect(p - dir * float(hero_px) * 4.0, 2.0, 2.0, Color(col, 0.45))
				_px_rect(p, 4.0, 4.0, col)
				_px_rect(p, 2.0, 2.0, lite)
			"Support", "Healer":
				_px_rect(p, 2.0, 2.0, lite)
				for o in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
					_px_rect(p + o * float(hero_px) * (1.0 + k), 1.0, 1.0, Color(col, 1.0 - k * 0.6))
			"Summoner":
				_px_rect(p, 4.0, 3.0, lite)
				_px_rect(p + Vector2(-1, 0) * float(hero_px), 1.0, 1.0, Color(0.1, 0.05, 0.12))
				_px_rect(p + Vector2(1, 0) * float(hero_px), 1.0, 1.0, Color(0.1, 0.05, 0.12))
				_px_rect(p - dir * float(hero_px) * 3.0, 2.0, 2.0, Color(col, 0.5))
			"Tank":
				_px_rect(p, 6.0, 2.0, Color(col, 0.9))
				_px_rect(p + Vector2(0, -2) * float(hero_px), 3.0, 1.0, Color(lite, 0.7))
			"Assassin":
				# a crossing slash on the foe, growing then fading
				var a: float = 1.0 - k
				for j in range(-3, 4):
					_px_rect(to + Vector2(j, j) * float(hero_px) * (1.0 + k), 1.0, 1.0, Color(lite, a))
					_px_rect(to + Vector2(j, -j) * float(hero_px) * (1.0 + k), 1.0, 1.0, Color(col, a))

func _draw_ambient() -> void:
	if _reduced() or size.x < 32.0 or size.y < 32.0:
		return
	var px: float = float(maxi(1, art_px))
	var biome: Dictionary = StageVariety.get_biome(GameState.stage)
	var acc: Color = biome.get("accent", Color(0.95, 0.80, 0.40))
	var bg_id: String = _last_theme
	var fall: float = 1.0 if bg_id in ["ice", "sky", "dusk", "cliffs"] else -1.0
	for m in _motes:
		var mx: float = fmod(float(m.x) + sin(_drift_t * 0.8 + float(m.ph)) * 0.04 + 1.0, 1.0) * size.x
		var my: float = fmod(float(m.y) + _drift_t * float(m.spd) * fall + 10.0, 0.78) * size.y
		var tw: float = 0.35 + 0.35 * sin(_drift_t * 2.6 + float(m.ph))
		var sz: float = float(m.sz) * px
		var p := Vector2(roundf(mx / px) * px, roundf(my / px) * px)
		_ambient_layer.draw_rect(Rect2(p, Vector2(sz, sz)), Color(acc.lightened(0.35), tw))
	if (GameState.in_boss or GameState.dungeon_active) and _enemy.visible:
		var ec := Vector2(roundf(_enemy_base.x / px) * px, roundf((_ground - 2.0 * px) / px) * px)
		var aw: float = roundf((_enemy_width() * 0.58) / px) * px
		var pulse: float = 0.35 + 0.20 * sin(_drift_t * 4.5)
		_ambient_layer.draw_rect(Rect2(ec.x - aw, ec.y - px, aw * 2.0, px * 2.0), Color(acc.lightened(0.25), pulse))
	if _crit_ring_t > 0.0 and _enemy.visible:
		var cc: Vector2 = _enemy_center()
		var ck: float = 1.0 - clampf(_crit_ring_t / 0.28, 0.0, 1.0)
		var cr: float = (20.0 + ck * 56.0)
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]:
			var cp: Vector2 = (cc + d * cr).snapped(Vector2(px, px))
			_ambient_layer.draw_rect(Rect2(cp - Vector2(px, px), Vector2(px * 2.0, px * 2.0)), Color(1.0, 0.86, 0.38, 1.0 - ck))
