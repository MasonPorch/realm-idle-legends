extends Control
## Realm Idle Legends main screen.
## Layout (portrait, safe-area aware): header (stage + currencies + settings)
## -> persistent battle arena (skills overlay) -> goal strip -> tab content -> tab bar.
## Tabs unlock progressively; content refreshes in place at 5 Hz and only rebuilds
## when its structure changes, so scroll position and taps are never lost.

const UiKit = preload("res://scripts/ui/UiKit.gd")
const Icon = preload("res://scripts/ui/Icon.gd")
const Hud = preload("res://scripts/ui/Chrome.gd")
const FightArenaScript = preload("res://scripts/ui/FightArena.gd")
const CoinFlightScript = preload("res://scripts/ui/CoinFlight.gd")
const GothicSceneScript = preload("res://scripts/ui/GothicScene.gd")
const Balance = preload("res://scripts/data/Balance.gd")
const HeroesData = preload("res://scripts/data/HeroesData.gd")
const GearData = preload("res://scripts/data/GearData.gd")
const SkillsData = preload("res://scripts/data/SkillsData.gd")
const PublisherConfig = preload("res://scripts/data/PublisherConfig.gd")
const AchievementsData = preload("res://scripts/data/AchievementsData.gd")
const DailyData = preload("res://scripts/data/DailyData.gd")
const DungeonsData = preload("res://scripts/data/DungeonsData.gd")
const GothicArt = preload("res://scripts/data/GothicArt.gd")
const WorldData = preload("res://scripts/data/WorldData.gd")
const LegionData = preload("res://scripts/data/LegionData.gd")
const ModesData = preload("res://scripts/data/ModesData.gd")
const MetaData = preload("res://scripts/data/MetaData.gd")
const StageVariety = preload("res://scripts/data/StageVariety.gd")
const CosmeticsData = preload("res://scripts/data/CosmeticsData.gd")
const MonetizationConfig = preload("res://scripts/data/MonetizationConfig.gd")
const MissionsDataRef = preload("res://scripts/data/MissionsData.gd")
const RetentionData = preload("res://scripts/data/RetentionData.gd")

const TABS := [
	{"id": "fight", "label": "Fight", "icon": "sword", "feature": ""},
	{"id": "heroes", "label": "Heroes", "icon": "heroes", "feature": "heroes"},
	{"id": "skills", "label": "Skills", "icon": "bolt", "feature": "skills"},
	{"id": "gear", "label": "Gear", "icon": "shield", "feature": "gear"},
	{"id": "goals", "label": "Goals", "icon": "trophy", "feature": "goals"},
	{"id": "realm", "label": "Realm", "icon": "scroll", "feature": "realm"},
	{"id": "shop", "label": "Shop", "icon": "bag", "feature": "shop"},
]
const ARENA_H := 760
## On list tabs (Heroes, Skills, Gear, Goals, Shop) the arena shrinks so the list gets
## room on 16:9 screens.
const ARENA_COMPACT := 470
const SLOT_ICONS := {"weapon": "sword", "armor": "shield", "helmet": "crown", "boots": "up", "ring": "star", "amulet": "gem", "gloves": "glove", "cloak": "cloak"}

static var reopen_settings: bool = false   # survives a scene reload (text size change)

var _safe: MarginContainer
var _root_v: VBoxContainer
var _arena: Control
var _stage_kicker: Label
var _stage_label: Label
var _biome_label: Label
var _gold_label: Label
var _gold_pill: Control
var _gold_pulse_t: float = 0.0
var _coin_fx
var _gem_label: Label
var _ticket_pill: Control
var _ticket_label: Label
var _boost_pill: Control
var _boost_label: Label
var _skill_bar: HBoxContainer
var _skill_dock: PanelContainer
var _skill_btns: Dictionary = {}
var _goal_strip: PanelContainer
var _goal_label: Label
var _goal_reward_label: Label
var _goal_major_label: Label
var _build_chip: Label
var _weekly_chip: Label
var _daily_mod_btn: Button
var _goal_bar
var _goal_icon: Control
var _scroll: ScrollContainer
var _content: VBoxContainer
var _tab_bar: HBoxContainer
var _tab_btns: Array = []
var _tab_badges: Array = []
var _tab: String = "fight"
var _tab_sig: String = ""
var _live: Dictionary = {}
var _new_tabs: Dictionary = {}
var _toast_layer: CanvasLayer
var _toast_box: VBoxContainer
var _modal_layer: CanvasLayer
var _modal_queue: Array = []
var _modal_open: Control = null
var _settings_page: Control = null
var _account_page: Control = null
var _account_signup_mode: bool = false
var _account_delete_confirm: bool = false
var _title: Control = null
var _title_tweens: Array[Tween] = []
var _booted_ui: bool = false
var _last_stage: int = -1
var _pulse_t: float = 0.0
var _goal_target: String = ""
var _startup_done: bool = false
## The Fight tab shows the battle plus one tidy action row; "Power" opens the full
## card list (dungeon, Time Warp, Ascension, stats, Mark Path) with the compact arena.
var _fight_more: bool = false
const QUICK_ROW_H := 104

func _ready() -> void:
	theme = _make_theme()
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_safe = MarginContainer.new()
	_safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_safe)
	_root_v = UiKit.vbox(0)
	_safe.add_child(_root_v)
	_build_header()
	_build_arena()
	_build_goal_strip()
	_build_content()
	_build_tab_bar()
	# Kill coins fly over the UI (above the tabs, below dialogs, toasts and the title).
	_coin_fx = CoinFlightScript.new()
	add_child(_coin_fx)
	_coin_fx.coin_landed.connect(_on_coin_landed)
	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 20
	add_child(_toast_layer)
	_toast_box = UiKit.vbox(8)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.add_child(_toast_box)
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 10
	add_child(_modal_layer)
	_connect_signals()
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	if reopen_settings:
		reopen_settings = false
		_booted_ui = true
		_startup_done = true
		_refresh_all(true)
		call_deferred("_open_settings")
	else:
		_build_title()
	AudioManager.play_music("title" if _title != null else _music_for_stage())

func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = UiKit.font(UiKit.MD)
	t.default_font_size = UiKit.fs(UiKit.MD)
	# Every default Button / Panel / ProgressBar / scrollbar is the pixel-plate look,
	# so nothing falls back to Godot's rounded defaults.
	UiKit.apply_pixel_theme(t)
	t.set_color("font_color", "Label", UiKit.TEXT)
	return t

## Safe-area insets in canvas units [top, bottom, left, right]; when set (layout audit and
## screenshots), they replace the device's safe area so notch layouts can be checked on desktop.
var safe_insets_override: Array = []

func _apply_safe_area() -> void:
	## Converts the device safe area (notches, punch holes, gesture bar) to canvas units.
	var vp: Vector2 = get_viewport_rect().size
	var win: Vector2 = Vector2(DisplayServer.window_get_size())
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var top: float = 0.0
	var bottom: float = 0.0
	var left: float = 0.0
	var right: float = 0.0
	if win.x > 0 and win.y > 0 and safe.size.x > 0 and OS.has_feature("mobile"):
		var sx: float = vp.x / win.x
		var sy: float = vp.y / win.y
		top = maxf(0.0, float(safe.position.y) * sy)
		left = maxf(0.0, float(safe.position.x) * sx)
		right = maxf(0.0, (win.x - float(safe.end.x)) * sx)
		bottom = maxf(0.0, (win.y - float(safe.end.y)) * sy)
	if safe_insets_override.size() == 4:
		top = float(safe_insets_override[0])
		bottom = float(safe_insets_override[1])
		left = float(safe_insets_override[2])
		right = float(safe_insets_override[3])
	_safe.add_theme_constant_override("margin_top", int(top))
	_safe.add_theme_constant_override("margin_bottom", int(bottom))
	_safe.add_theme_constant_override("margin_left", int(left))
	_safe.add_theme_constant_override("margin_right", int(right))
	if _toast_box != null:
		_place_toasts.call_deferred()
	if _arena != null:
		_apply_arena_height()

# ================================================================== layout pieces
func _pill(icon_kind: String, col: Color) -> Array:
	var h := UiKit.hbox(6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(Icon.make(icon_kind, col, 28))
	var l := UiKit.label("0", UiKit.SM, UiKit.TEXT)
	h.add_child(l)
	var p := UiKit.framed(h, "chip", col, 8)
	return [p, l]

func _build_header() -> void:
	var hp := MarginContainer.new()
	hp.add_theme_constant_override("margin_left", 10)
	hp.add_theme_constant_override("margin_right", 10)
	hp.add_theme_constant_override("margin_top", 8)
	hp.add_theme_constant_override("margin_bottom", 6)
	hp.custom_minimum_size = Vector2(0, 96)
	_root_v.add_child(hp)
	var h := UiKit.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	hp.add_child(h)
	var sv := UiKit.vbox(0)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UiKit.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.add_child(row)
	_stage_kicker = UiKit.label("STAGE", UiKit.XS, UiKit.GOLD)
	_stage_kicker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_stage_kicker)
	_stage_label = UiKit.label("1", UiKit.XL, UiKit.TEXT)
	row.add_child(_stage_label)
	_biome_label = UiKit.label("", UiKit.XS, UiKit.MUTED)
	_biome_label.clip_text = true
	sv.add_child(_biome_label)
	var plaque := UiKit.framed(sv, "plaque", UiKit.GOLD, 12)
	plaque.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(plaque)
	var g: Array = _pill("coin", UiKit.GOLD)
	h.add_child(g[0])
	_gold_label = g[1]
	_gold_pill = g[0]
	_gold_label.custom_minimum_size = Vector2(78, 0)
	var gm: Array = _pill("gem", UiKit.GEM)
	h.add_child(gm[0])
	_gem_label = gm[1]
	_gem_label.custom_minimum_size = Vector2(48, 0)
	var tk: Array = _pill("ticket", UiKit.TICKET)
	_ticket_pill = tk[0]
	_ticket_label = tk[1]
	h.add_child(_ticket_pill)
	var cog := Button.new()
	UiKit.clear_button(cog)
	cog.custom_minimum_size = Vector2(72, 72)
	cog.tooltip_text = "Settings"
	var plate = Hud.new()
	plate.kind = "plaque"
	plate.accent = Color("8d7344")
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cog.add_child(plate)
	var ci: Control = Icon.make("cog", UiKit.TEXT, 34)
	ci.position = Vector2(19, 19)
	ci.size = Vector2(34, 34)
	cog.add_child(ci)
	cog.pressed.connect(func() -> void:
		AudioManager.play_sfx("open")
		_open_settings())
	h.add_child(cog)

func _build_arena() -> void:
	_arena = FightArenaScript.new()
	_arena.custom_minimum_size = Vector2(0, ARENA_H)
	_root_v.add_child(_arena)
	_arena.tapped.connect(_on_arena_tapped)
	# Skills sit under the battle, not on top of the fighters.
	_skill_dock = PanelContainer.new()
	_skill_dock.visible = false
	_skill_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	var dock_box := StyleBoxEmpty.new()
	dock_box.content_margin_left = 12
	dock_box.content_margin_right = 12
	dock_box.content_margin_top = 6
	dock_box.content_margin_bottom = 2
	_skill_dock.add_theme_stylebox_override("panel", dock_box)
	_root_v.add_child(_skill_dock)
	_skill_bar = UiKit.hbox(8)
	_skill_bar.alignment = BoxContainer.ALIGNMENT_END
	_skill_dock.add_child(_skill_bar)
	_build_skill_seals()

## The dock shows the 4 skills in the loadout; rebuilt when the loadout changes.
var _seal_sig: String = ""
func _build_skill_seals() -> void:
	_seal_sig = ",".join(PackedStringArray(GameState.loadout()))
	for c in _skill_bar.get_children():
		c.queue_free()
	_skill_btns = {}
	for sid in GameState.loadout():
		var s: Dictionary = SkillsData.get_skill(sid)
		var b := Button.new()
		UiKit.clear_button(b)
		b.custom_minimum_size = Vector2(112, 100)
		b.clip_text = true
		b.text = ""
		var seal = Hud.new()
		seal.kind = "seal"
		seal.accent = UiKit.GOLD
		seal.set_anchors_preset(Control.PRESET_FULL_RECT)
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(seal)
		var inset := MarginContainer.new()
		inset.set_anchors_preset(Control.PRESET_FULL_RECT)
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in ["left", "right", "top", "bottom"]:
			inset.add_theme_constant_override("margin_" + side, 12)
		b.add_child(inset)
		var v := UiKit.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		inset.add_child(v)
		var icon_kind: String = str(SkillsData.ICONS.get(sid, "bolt"))
		var ic: Control = Icon.make(icon_kind, UiKit.GOLD, 32)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var cd := UiKit.label(str(s.name).split(" ")[0], UiKit.XS, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		UiKit.apply_font_px(cd, 16)   # Fixed-size seal button; Large text would spill past it
		cd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(cd)
		b.button_down.connect(seal.set_pressed_in.bind(true))
		b.button_up.connect(seal.set_pressed_in.bind(false))
		b.pressed.connect(_on_skill_pressed.bind(sid))
		_skill_bar.add_child(b)
		_skill_btns[sid] = {"btn": b, "label": cd, "icon": ic, "seal": seal, "name": str(s.name).split(" ")[0]}

func _build_goal_strip() -> void:
	var inner := UiKit.hbox(8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	_goal_strip = UiKit.framed(inner, "quiet", Color("8d7344"), 10)
	_goal_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	_goal_strip.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_on_goal_strip_pressed())
	_root_v.add_child(_goal_strip)
	_goal_icon = Icon.make("star", Color("8d7344"), 22)
	inner.add_child(_goal_icon)
	var v := UiKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(v)
	_goal_label = UiKit.label("", UiKit.SM, UiKit.MUTED)
	_goal_label.clip_text = true
	_goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_goal_label)
	_goal_bar = Hud.new()
	_goal_bar.kind = "tick"
	_goal_bar.accent = Color("8d7344")
	_goal_bar.custom_minimum_size = Vector2(0, 6)
	_goal_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_goal_bar)
	var bp: Array = _pill("clock", UiKit.GOLD)
	_boost_pill = bp[0]
	_boost_label = bp[1]
	_boost_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_boost_pill)

func _build_content() -> void:
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root_v.add_child(_scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16 if side in ["left", "right"] else 14)
	_scroll.add_child(m)
	_content = UiKit.vbox(UiKit.S2)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(_content)

func _build_tab_bar() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.tab_style("strip"))
	_root_v.add_child(p)
	_tab_bar = UiKit.hbox(4)
	_tab_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(_tab_bar)
	for i in TABS.size():
		var t: Dictionary = TABS[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(96, 96)   # Seven tabs fit 720 px
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = false
		_style_tab(b, false)
		var v := UiKit.vbox(2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		var ic: Control = Icon.make(str(t.icon), UiKit.MUTED, 36)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := UiKit.label(str(t.label), UiKit.XS, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		var badge := UiKit.badge("", UiKit.DANGER)
		badge.anchor_left = 1.0
		badge.anchor_right = 1.0
		badge.offset_left = -6.0
		badge.offset_right = -6.0
		badge.offset_top = 4.0
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN   # stays inside the tab button
		badge.visible = false
		b.add_child(badge)
		b.pressed.connect(_select_tab.bind(str(t.id)))
		_tab_bar.add_child(b)
		_tab_btns.append({"btn": b, "icon": ic, "label": l, "id": str(t.id), "feature": str(t.feature)})
		_tab_badges.append(badge)

func _style_tab(b: Button, active: bool) -> void:
	if b.has_meta("tab_active") and bool(b.get_meta("tab_active")) == active:
		return
	b.set_meta("tab_active", active)
	var base: StyleBox = UiKit.tab_style("active" if active else "idle")
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", base if active else UiKit.tab_style("hover"))
	b.add_theme_stylebox_override("pressed", UiKit.tab_style("active"))
	b.add_theme_stylebox_override("disabled", base)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

# ================================================================== title / boot
func _build_title() -> void:
	_title = ColorRect.new()
	(_title as ColorRect).color = UiKit.BG_DEEP
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_STOP
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	layer.add_child(_title)
	# The title is a held moment of the fight: the forest's parallax pack layers, the hero
	# and a hell-beast squaring off mid-scene, all at one 5x art-pixel scale with slow idle cycles.
	var art = GothicSceneScript.new()
	art.name = "TitleArt"
	art.theme_id = "forest"
	art.monster_id = "blood"
	art.px = 5
	art.ground_frac = 0.80
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.add_child(art)
	var scrimtex: Texture2D = load("res://assets/sprites/themes/title_scrim.png")
	if scrimtex != null:
		var scrim := TextureRect.new()
		scrim.texture = scrimtex
		scrim.stretch_mode = TextureRect.STRETCH_SCALE
		scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title.add_child(scrim)
	# Ordered-dither fade to ink at top and bottom (pixel art at a whole-number scale).
	var vig: TextureRect = _pixel_layer(load("res://assets/sprites/realm/ui/title_vignette.png"), "TitleVignette")
	_title.add_child(vig)
	_title.resized.connect(_layout_title_vignette.bind(vig))
	_layout_title_vignette.call_deferred(vig)
	var v := UiKit.vbox(10)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(v)
	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, 70)
	top_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top_pad)
	# Crest and wordmark are native-resolution pixel art scaled by whole numbers with
	# nearest filtering, so they share the Gothicvania sprites' pixel grid.
	var crest_holder := Control.new()
	crest_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(crest_holder)
	var crest: TextureRect = _pixel_rect("res://assets/sprites/realm/ui/crest.png", 4)
	crest.name = "TitleCrest"
	crest_holder.custom_minimum_size = crest.custom_minimum_size + Vector2(0, 6)
	crest_holder.add_child(crest)
	v.add_child(UiKit.spacer(4))
	var realm: TextureRect = _pixel_rect("res://assets/sprites/realm/ui/logo_realm.png", 4)
	realm.name = "TitleWordRealm"
	realm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(realm)
	var legends: TextureRect = _pixel_rect("res://assets/sprites/realm/ui/logo_legends.png", 6)
	legends.name = "TitleWordLegends"
	legends.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(legends)
	v.add_child(_pixel_rule(300))
	var sub := UiKit.outline(UiKit.label("Tap. Recruit. Conquer.", UiKit.SM, Color("e8e2f0"), HORIZONTAL_ALIGNMENT_CENTER), 6, Color("140c14"))
	v.add_child(sub)
	v.add_child(UiKit.spacer(26))
	var slot := CenterContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(slot)
	var bar := UiKit.progress(UiKit.GOLD, 14)
	bar.custom_minimum_size = Vector2(420, 18)
	bar.name = "LoadBar"
	slot.add_child(bar)
	var fight := UiKit.button("FIGHT", "primary", UiKit.LG, 112)
	fight.custom_minimum_size = Vector2(440, 112)
	UiKit.apply_font(fight, 50, true)
	UiKit.style_plaque_button(fight)
	fight.name = "FightButton"
	fight.visible = false
	fight.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fight.pressed.connect(_on_title_fight_pressed)
	v.add_child(fight)
	var acct_btn := UiKit.button("Account", "secondary", UiKit.SM, 68)
	acct_btn.custom_minimum_size = Vector2(300, 68)
	acct_btn.name = "AccountTitleButton"
	acct_btn.visible = false
	acct_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	acct_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("open")
		_open_account_page(false))
	v.add_child(acct_btn)
	var ver := UiKit.outline(UiKit.label("v" + str(ProjectSettings.get_setting("application/config/version", "")), UiKit.XS, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER), 4)
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ver.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ver.offset_left = -120
	ver.offset_right = 120
	ver.offset_top = -52
	ver.offset_bottom = -22
	_title.add_child(ver)
	_title_tweens.clear()
	if not bool(Settings.get_value("reduced_motion")):
		# The crest bobs on whole pixels (no sub-pixel scaling of pixel art).
		var ctw := create_tween().set_loops(8)
		ctw.tween_method(func(y: float) -> void: crest.position.y = roundf(y / 4.0) * 4.0, 0.0, 6.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		ctw.tween_method(func(y: float) -> void: crest.position.y = roundf(y / 4.0) * 4.0, 6.0, 0.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_title_tweens.append(ctw)
	var tw := bar.create_tween()
	tw.tween_property(bar, "value", 0.7, 0.55)
	tw.tween_callback(_finish_title.bind(bar))

func _pixel_layer(tex: Texture2D, nm: String) -> TextureRect:
	var r := TextureRect.new()
	r.name = nm
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _layout_title_vignette(vig: TextureRect) -> void:
	if not is_instance_valid(vig) or vig.texture == null or _title == null:
		return
	var w: float = _title.size.x
	var h: float = _title.size.y
	var tw: float = float(vig.texture.get_width())
	var th: float = float(vig.texture.get_height())
	var sc: float = maxf(ceilf(w / tw), ceilf(h / th))
	vig.size = Vector2(tw, th) * sc
	vig.position = Vector2(floorf((w - vig.size.x) / 4.0) * 2.0, floorf((h - vig.size.y) / 4.0) * 2.0)

## Native pixel art shown at a whole-number scale with nearest filtering.
func _pixel_rect(path: String, scale_i: int) -> TextureRect:
	var r := TextureRect.new()
	var tex: Texture2D = load(path)
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tex != null:
		r.custom_minimum_size = Vector2(tex.get_width(), tex.get_height()) * scale_i
		r.size = r.custom_minimum_size
	return r

## A short gold rule with a centre stud, drawn in 2 px steps (title divider).
func _pixel_rule(width: int) -> Control:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line = Hud.new()
	line.kind = "rule"
	line.accent = UiKit.GOLD
	line.custom_minimum_size = Vector2(width, 12)
	c.add_child(line)
	return c

func _finish_title(bar: Variant) -> void:
	if _title == null or not is_instance_valid(bar):
		return
	if not GameState._booted:
		get_tree().create_timer(0.1).timeout.connect(_finish_title.bind(bar))
		return
	_booted_ui = true
	_refresh_all(true)
	var tw: Tween = (bar as Node).create_tween()
	tw.tween_property(bar, "value", 1.0, 0.25)
	tw.tween_callback(func() -> void:
		if _title == null or not is_instance_valid(bar):
			return
		bar.visible = false
		var fight_btn: Button = _title.find_child("FightButton", true, false) as Button
		if fight_btn != null:
			fight_btn.visible = true
		var acct_tbtn: Button = _title.find_child("AccountTitleButton", true, false) as Button
		if acct_tbtn != null:
			acct_tbtn.visible = true
		_title.gui_input.connect(_on_title_tap)
		# Phones and the web build hold the title until the player taps FIGHT. Desktop
		# test runs (headless suites, shot scripts) still auto-enter so nothing stalls there.
		if title_auto_enter():
			get_tree().create_timer(1.6).timeout.connect(func() -> void:
				if _title != null:
					_dismiss_title()))

## Whether the title enters the game on its own (desktop/test runs only; never on a phone or
## the web build, where the player sees the title and presses FIGHT).
static func title_auto_enter() -> bool:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		return false
	return not OS.get_cmdline_user_args().has("--hold-title")

func _on_title_fight_pressed() -> void:
	if not title_auto_enter() and not AuthService.has_chosen_mode():
		AudioManager.play_sfx("open")
		_open_account_page(true)
		return
	_dismiss_title()

func _on_title_tap(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_on_title_fight_pressed()

func _dismiss_title() -> void:
	if _title == null:
		return
	for twx in _title_tweens:
		if twx != null and twx.is_valid():
			twx.kill()
	_title_tweens.clear()
	var layer: Node = _title.get_parent()
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		_title = null
		if is_instance_valid(layer):
			layer.queue_free()
		AudioManager.play_music(_music_for_stage())
		_startup_flow())

func _startup_flow() -> void:
	_startup_done = true
	if GameState.migration_notice != "":
		var msg: String = GameState.migration_notice
		GameState.migration_notice = ""
		_queue_modal("Welcome back, Legend", msg, [{"text": "Let's go", "kind": "primary"}])
	if SaveManager.last_load_source != "" and SaveManager.last_load_source != "main":
		_toast("Your save was restored from a backup.", UiKit.INFO)
	if not GameState.pending_offline.is_empty():
		_show_offline_modal()
	if GameState.pending_comeback_gems > 0:
		_show_comeback_modal()
	if GameState.ftue_step >= GameState.FTUE_DONE and GameState.can_claim_daily() and GameState.feature("goals"):
		_show_daily_modal()

# ================================================================== signals
func _connect_signals() -> void:
	GameState.tick.connect(_on_tick)
	GameState.state_changed.connect(_on_state_changed)
	GameState.toast.connect(func(m: String) -> void: _toast(m))
	GameState.damage_dealt.connect(_on_damage)
	GameState.enemy_defeated.connect(_on_enemy_defeated)
	GameState.stage_cleared.connect(_on_stage_cleared)
	GameState.boss_started.connect(_on_boss_started)
	GameState.boss_failed.connect(_on_boss_failed)
	GameState.enemy_enraged.connect(func(_s: int) -> void:
		_arena.on_enrage()
		AudioManager.play_sfx("enrage")
		AudioManager.haptic_medium())
	GameState.kill_streak.connect(func(n: int) -> void:
		_arena.on_kill_streak(n)
		AudioManager.play_sfx("streak")
		AudioManager.haptic_light())
	GameState.player_hurt.connect(_on_player_hurt)
	GameState.hero_upgraded.connect(_on_hero_upgraded)
	GameState.skill_used.connect(_on_skill_used)
	GameState.gear_dropped.connect(_on_gear_dropped)
	GameState.ascended.connect(_on_ascended)
	GameState.offline_ready.connect(func(_s: float, _g: float) -> void:
		if _startup_done:
			_show_offline_modal())
	GameState.feature_unlocked.connect(_on_feature_unlocked)
	GameState.mission_completed.connect(func(i: int) -> void:
		var m: Dictionary = GameState.mission_info(i)
		_toast("Mission complete! Claim it in Goals.", UiKit.GOOD)
		AudioManager.play_sfx("claim"))
	GameState.achievement_ready.connect(_on_achievement_ready)
	GameState.dungeon_room_cleared.connect(func(room: int) -> void:
		if room < DungeonsData.ROOM_COUNT:
			_arena.banner("Room %d cleared" % room, UiKit.TEXT))
	GameState.dungeon_finished.connect(_on_dungeon_finished)
	GameState.trial_floor_cleared.connect(_on_trial_floor)
	GameState.trial_finished.connect(_on_trial_finished)
	GameState.expedition_done.connect(func(_rid: String, rw: Dictionary) -> void:
		_toast("Expedition home: +%d Essence%s" % [int(rw.get("essence", 0)), (", +%d Soulstone%s" % [int(rw.souls), "" if int(rw.souls) == 1 else "s"]) if int(rw.get("souls", 0)) > 0 else ""], UiKit.ESSENCE))
	GameState.relic_found.connect(func(rid: String, lv: int) -> void:
		_toast(("Relic found: %s!" if lv == 1 else "Relic raised: %s Lv %d") % ([str(MetaData.relic(rid).name)] if lv == 1 else [str(MetaData.relic(rid).name), lv]), UiKit.MARKS))
	GameState.transcended.connect(func(g: int) -> void:
		_queue_modal("Transcended", "+%d Sigil%s. You now hold %d: +%d%% Marks per Ascension and +%d%% hero DPS, forever." % [g, "" if g == 1 else "s", GameState.sigils(), roundi(GameState.sigils() * MetaData.SIGIL_MARKS * 100.0), roundi(GameState.sigils() * MetaData.SIGIL_DPS * 100.0)],
			[{"text": "Onward", "kind": "primary"}]))
	GameState.event_milestone.connect(func(_eid: String, pts: int) -> void:
		_toast("%s: %d pts! Claim in Modes." % [str(GameState.current_event().name), pts], UiKit.GOLD))
	GameState.best_stage_reached.connect(func(_s: int, sp: int) -> void:
		if sp > 0:
			_toast("New best stage! +%d Skill Point" % sp, UiKit.ESSENCE))
	GameState.reward_granted.connect(func(s: String) -> void:
		_toast(s, UiKit.GOOD)
		AudioManager.play_sfx("claim"))
	AdService.reward_result.connect(func(k: String, ok: bool, msg: String) -> void:
		if not ok and msg != "":
			_toast(msg, UiKit.MUTED)
		if k == "offline_x2" and not ok:
			_show_offline_modal()   # the gold is still waiting; offer a normal collect
		_tab_sig = "")
	IAPService.purchase_result.connect(func(_pid: String, ok: bool, msg: String) -> void:
		if msg != "":
			_toast(msg, UiKit.GOOD if ok else UiKit.MUTED)
		if ok:
			AudioManager.play_sfx("levelup")
			_arena.apply_cosmetics()
		_tab_sig = "")
	IAPService.store_changed.connect(func() -> void: _tab_sig = "")
	SaveManager.save_restored.connect(func(_src: String) -> void:
		if _startup_done:
			_toast("Your save was restored from a backup.", UiKit.INFO))
	Settings.changed.connect(_on_setting_changed)
	# World feedback
	GameState.boss_mechanic.connect(_on_boss_mechanic)
	GameState.boss_phase_changed.connect(func(ph: int, ms: Array) -> void:
		var names: PackedStringArray = []
		for m in ms:
			names.append(str(WorldData.MECHANICS.get(m, {}).get("name", m)))
		_arena.banner("Phase %d" % (ph + 1), UiKit.DANGER, " · ".join(names) if not names.is_empty() else "It grows desperate", true)
		AudioManager.play_sfx("enrage"))
	GameState.soulstones_gained.connect(func(n: int) -> void:
		_toast("+%d Soulstone%s for the Legion" % [n, "" if n == 1 else "s"], UiKit.GOLD))
	GameState.skill_combo.connect(func(_cid: String) -> void:
		AudioManager.play_sfx("upgrade"))
	GameState.codex_new.connect(func(mid: String) -> void:
		if _startup_done:
			_toast("New codex entry: %s" % str(WorldData.species(mid).name), UiKit.INFO))

func _on_arena_tapped(pos: Vector2) -> void:
	var hit: bool = GameState.tap(_arena.is_weak_hit(pos))
	_arena.on_tap_feedback(pos, hit)
	if hit:
		AudioManager.play_sfx("tap", 0.08)
	elif is_boss_shield_up():
		# The boss is invulnerable during its entrance banner; the tap still answers
		# with a small shield spark and a soft clink instead of nothing.
		_arena.on_shielded_tap(pos)
		AudioManager.play_sfx("shield", 0.06)

func _on_boss_mechanic(ev: String) -> void:
	match ev:
		"weak_hit":
			AudioManager.play_sfx("crit", 0.05)
		"shield_up":
			_toast(str(WorldData.MECHANICS.shield.hint), UiKit.INFO)
		"shield_break":
			_arena.banner("Ward broken!", Color(0.55, 0.8, 1.0), "The boss is stunned", true)
			AudioManager.play_sfx("shield")
			AudioManager.haptic_medium()
		"slam_wind":
			_arena.banner("Heavy blow!", UiKit.DANGER, "Tap 5 times to block", false)
			AudioManager.play_sfx("enrage")
		"slam_interrupt":
			_arena.banner("Blocked!", UiKit.GOOD, "The boss staggers", true)
			AudioManager.play_sfx("streak")
		"slam_hit":
			_arena.shake(10.0)
			AudioManager.haptic_medium()
		"enrage_clock":
			_toast(str(WorldData.MECHANICS.enrage.hint), UiKit.MUTED)

## True while a boss's entrance banner is up (taps bounce off its shield).
func is_boss_shield_up() -> bool:
	return GameState.boss_grace > 0.0 and (GameState.in_boss or GameState.dungeon_active) and not GameState.paused and GameState.player_hp > 0.0

func _on_damage(amount: float, is_tap: bool, is_crit: bool) -> void:
	_arena.on_damage(amount, is_tap, is_crit)
	_arena.sync()
	if is_crit:
		AudioManager.play_sfx("crit")
		AudioManager.haptic_light()
	elif is_tap:
		AudioManager.play_sfx("hit", 0.1)

func _on_enemy_defeated(gold: float, was_boss: bool) -> void:
	_arena.on_kill(gold, was_boss)
	AudioManager.play_sfx("kill", 0.08)
	var n: int = 7 if was_boss else 3
	if bool(Settings.get_value("reduced_motion")) or _coin_fx == null or _gold_pill == null:
		_on_coin_landed()
	else:
		_coin_fx.launch(_arena.enemy_global_center() + Vector2(0, -40), _gold_pill.get_global_rect().position + Vector2(30, _gold_pill.size.y * 0.5), n, _arena.death_lead())
	if was_boss:
		AudioManager.play_sfx("claim")
		AudioManager.haptic_medium()

## A coin reached the gold chip: brighten the chip for a moment and chink.
func _on_coin_landed() -> void:
	_gold_pulse_t = 0.16
	AudioManager.play_sfx("coin", 0.1)

func _on_stage_cleared(cleared: int) -> void:
	if GameState.farming:
		return
	if Balance.is_warlord(cleared):
		_arena.banner("Warlord defeated!", UiKit.GOLD, "Stage %d cleared" % cleared, true)
	elif Balance.is_boss(cleared):
		_arena.banner("Boss defeated!", UiKit.GOLD, "Stage %d cleared" % cleared, true)
	var new_biome: bool = StageVariety.biome_index(cleared + 1) != StageVariety.biome_index(cleared)
	if new_biome:
		var nb: Dictionary = StageVariety.get_biome(cleared + 1)
		var rl: Dictionary = WorldData.RULES.get(str(nb.get("rule", "none")), {})
		_arena.banner(str(nb.get("name", "")), UiKit.TEXT, str(rl.get("name", "A new realm")), true)
		_toast("%s  %s" % [str(nb.get("intro", "")), str(rl.get("desc", ""))], UiKit.MUTED)
		AudioManager.play_sfx("stinger")
		AudioManager.play_music(_music_for_stage())

func _on_boss_started(s: int) -> void:
	var warlord: bool = Balance.is_warlord(s)
	_arena.sync()
	_arena.boss_intro(GameState.enemy_name, warlord, GameState.boss_time_left())
	AudioManager.play_sfx("boss")
	AudioManager.haptic_medium()

func _on_boss_failed(_s: int) -> void:
	_arena.banner("Retreat!", UiKit.DANGER, "Grow stronger, then challenge again", true)
	AudioManager.play_sfx("defeat")
	AudioManager.haptic_heavy()
	_toast("Boss too strong. Level up heroes, then retry.", UiKit.MUTED)

func _on_player_hurt(amount: float) -> void:
	_arena.on_player_hurt(amount)
	if GameState.in_boss or GameState.dungeon_active:
		AudioManager.play_sfx("hurt", 0.1)

func _on_hero_upgraded(i: int, level: int, milestone: bool) -> void:
	if milestone:
		AudioManager.play_sfx("levelup")
		AudioManager.haptic_light()
		_toast("%s reached Lv %d: DPS doubled!" % [HeroesData.HEROES[i].name, level] if level <= int(Balance.num("heroes", "milestone_late_from", 100)) else "%s reached Lv %d: DPS tripled!" % [HeroesData.HEROES[i].name, level], UiKit.GOLD)
	else:
		AudioManager.play_sfx("upgrade", 0.08)
	if level == 1:
		_toast("%s joined your party!" % HeroesData.HEROES[i].name, UiKit.GOOD)
		AudioManager.play_sfx("levelup")

func _on_skill_used(sid: String, amount: float) -> void:
	_arena.on_skill(sid, amount)
	AudioManager.play_sfx({"meteor": "meteor", "gold_rush": "claim", "power_strike": "slash"}.get(sid, "crit"))
	AudioManager.haptic_medium()

func _on_gear_dropped(item: Dictionary, source: String) -> void:
	var r: String = str(item.get("rarity", "common"))
	var col: Color = UiKit.rarity_color(r)
	if source == "summon":
		AudioManager.play_sfx("summon")
	else:
		AudioManager.play_sfx("drop")
	var up: String = "  (upgrade!)" if GameState.is_upgrade(item) else ""
	_toast("Found %s %s%s" % [r.capitalize(), str(item.get("name", "item")), up], col)
	if GearData.rarity_index(r) >= GearData.rarity_index("rare"):
		_arena.banner(r.capitalize() + "!", col, str(item.get("name", "")))
		if GearData.rarity_index(r) >= GearData.rarity_index("epic"):
			_arena.flash(0.3, col)
			AudioManager.haptic_medium()
		else:
			AudioManager.haptic_light()

func _on_ascended(gain: float) -> void:
	AudioManager.play_sfx("ascend")
	AudioManager.haptic_heavy()
	_arena.flash(0.6, UiKit.MARKS)
	_arena.banner("Ascended!", UiKit.MARKS, "+%s Legend Marks" % GameState.format_num(gain))
	_select_tab("fight")

var _pending_unlocks: PackedStringArray = []

func _on_feature_unlocked(f: String) -> void:
	var names := {"heroes": "Heroes", "skills": "Skills", "goals": "Goals & daily rewards", "gear": "Gear", "shop": "Shop", "dungeon": "Daily Dungeon", "ascend": "Ascension", "realm": "The Realm"}
	var blurbs := {
		"heroes": "Recruit and level a roster. Gold spends here.",
		"skills": "Active bursts on the fight screen, passives that define your build.",
		"goals": "Daily missions, calendar, weekly personal bests, and your Journey.",
		"gear": "Equip drops and upgrade with Essence.",
		"shop": "Summons, cosmetics, and optional packs — never required.",
		"dungeon": "A short daily challenge with Essence and gear.",
		"ascend": "Reset the run for permanent Legend Marks — and the Mark Path.",
		"realm": "Your Journey through 25 biomes: a codex of every monster and boss, filled as you play.",
	}
	var label: String = str(names.get(f, f.capitalize()))
	for tb in _tab_btns:
		if str(tb.feature) == f:
			_new_tabs[str(tb.id)] = true
	if f == "dungeon" or f == "ascend":
		_new_tabs["fight"] = true
	_tab_sig = ""
	_refresh_tab_bar()
	var tab_map := {"heroes": "heroes", "skills": "skills", "goals": "goals", "gear": "gear", "shop": "shop", "dungeon": "fight", "ascend": "fight", "realm": "realm"}
	var go_tab: String = str(tab_map.get(f, "fight"))
	# Ceremony: banner + non-blocking card so combat keeps flowing (no early-game pause).
	if _arena != null:
		_arena.banner("Unlocked!", UiKit.GOLD, label)
	_queue_modal("Unlocked: " + label, str(blurbs.get(f, "A new tool for your legend.")), [
		{"text": "Later", "kind": "secondary"},
		{"text": "Try it now", "kind": "primary", "cb": func() -> void: _select_tab(go_tab)},
	], "unlock", true, "", false)
	AudioManager.play_sfx("levelup")

var _ach_toasted: Dictionary = {}
func _on_achievement_ready(line_id: String) -> void:
	var st: Dictionary = GameState.achievement_status(line_id)
	var key: String = "%s_%d" % [line_id, int(st.get("tier_index", 0))]
	if _ach_toasted.has(key):
		return
	_ach_toasted[key] = true
	if _startup_done:
		_toast("Achievement ready: %s" % str(st.line.name), UiKit.GOLD)

func _on_trial_floor(kind: String, f: int, r: Dictionary) -> void:
	AudioManager.play_sfx("levelup")
	var bits: PackedStringArray = []
	if int(r.get("essence", 0)) > 0:
		bits.append("+%d Essence" % int(r.essence))
	if int(r.get("souls", 0)) > 0:
		bits.append("+%d Soulstone%s" % [int(r.souls), "" if int(r.souls) == 1 else "s"])
	if int(r.get("gems", 0)) > 0:
		bits.append("+%d gems" % int(r.gems))
	_toast(("Floor %d cleared  " % f if kind == "tower" else "Boss %d down  " % f) + "  ".join(bits), UiKit.ESSENCE)

func _on_trial_finished(kind: String, sm: Dictionary) -> void:
	AudioManager.play_music(_music_for_stage())
	var n: int = int(sm.get("floors", 0))
	var lines: PackedStringArray = []
	if kind == "tower":
		lines.append("Floors cleared this climb: %d (best floor %d)" % [n, GameState.tower_best()])
	else:
		lines.append("Bosses beaten: %d of %d" % [n, ModesData.RUSH_LEN])
	if int(sm.get("essence", 0)) > 0:
		lines.append("+%d Essence" % int(sm.essence))
	if int(sm.get("souls", 0)) > 0:
		lines.append("+%d Soulstones" % int(sm.souls))
	if int(sm.get("gems", 0)) > 0:
		lines.append("+%d gems" % int(sm.gems))
	var title: String = ("Climb over" if not bool(sm.get("full", false)) else "Top of the open Tower") if kind == "tower" else ("Boss Rush cleared!" if bool(sm.get("full", false)) else "Rush over")
	_queue_modal(title, "\n".join(lines), [{"text": "Continue", "kind": "primary"}])

func _on_dungeon_finished(success: bool, r: Dictionary) -> void:
	AudioManager.play_sfx("levelup" if success else "defeat")
	AudioManager.play_music(_music_for_stage())
	var lines: PackedStringArray = []
	lines.append("+%d Essence" % int(r.get("essence", 0)))
	if int(r.get("gems", 0)) > 0:
		lines.append("+%d gems" % int(r.gems))
	if float(r.get("gold", 0.0)) > 0.0:
		lines.append("+%s gold" % GameState.format_num(float(r.gold)))
	var it: Variant = r.get("item", {})
	if it is Dictionary and not it.is_empty():
		lines.append("%s %s" % [str(it.rarity).capitalize(), str(it.name)])
	if str(r.get("new_depth", "")) != "":
		lines.append(str(r.new_depth))
	_queue_modal("Dungeon cleared!" if success else "Driven back", ("The guardian falls. Rewards:\n" if success else "Your hero retreated. You keep what you earned:\n") + "\n".join(lines), [{"text": "Continue", "kind": "primary"}])

func _on_setting_changed(key: String) -> void:
	if key == "text_size":
		reopen_settings = _settings_page != null
		get_tree().call_deferred("reload_current_scene")
	elif key == "number_format":
		_tab_sig = ""
		_refresh_all(true)

func _music_for_stage() -> String:
	if GameState.dungeon_active:
		return "deep"
	return "combat"

# ================================================================== refresh
func _on_tick() -> void:
	if not _booted_ui:
		return
	if _toast_cur != null:
		_place_toasts()
	_refresh_header()
	_arena.sync()
	_refresh_skills()
	_refresh_goal_strip()
	_refresh_tab_bar()
	_refresh_tab()

func _on_state_changed() -> void:
	# Perf: a kill can emit state_changed several times in one frame (kill, stage, drop);
	# the tab bar (badges walk every achievement line) refreshes once, next frame.
	if _booted_ui:
		_tabbar_dirty = true

func _refresh_all(force: bool) -> void:
	if force:
		_tab_sig = ""
	_refresh_header()
	_arena.sync()
	_arena.apply_cosmetics()
	_refresh_skills()
	_refresh_goal_strip()
	_refresh_tab_bar()
	_refresh_tab()

func _exit_tree() -> void:
	GameState.paused = false

func close_all_modals() -> void:
	## Used by the headless test suites to dismiss the startup dialogs.
	_modal_queue.clear()
	_close_modal(false)

var _tabbar_dirty: bool = false

func _process(delta: float) -> void:
	_pulse_t += delta
	if _tabbar_dirty:
		_tabbar_dirty = false
		_refresh_tab_bar()
	# Combat (and boss timers) hold while a blocking modal or Settings covers the arena,
	# so reading a dialog can never cost the player a boss fight.
	var modal_blocks: bool = _modal_open != null and bool(_modal_open.get_meta("blocks_combat", true))
	var hold: bool = modal_blocks or _settings_page != null or _title != null
	if GameState.paused != hold:
		GameState.paused = hold
	if _gold_pulse_t > 0.0 and _gold_pill != null:
		_gold_pulse_t = maxf(0.0, _gold_pulse_t - delta)
		var k: float = _gold_pulse_t / 0.16
		_gold_pill.modulate = Color(1.0 + 0.5 * k, 1.0 + 0.4 * k, 1.0 + 0.1 * k)

func _refresh_header() -> void:
	var s: int = GameState.stage
	if GameState.trial_kind == "tower":
		_stage_kicker.text = "TOWER"
		_stage_label.text = str(GameState.trial_floor)
		_biome_label.text = str(ModesData.tower_biome(GameState.trial_floor).name)
	elif GameState.trial_kind == "rush":
		_stage_kicker.text = "RUSH"
		_stage_label.text = "%d/%d" % [GameState.trial_floor, ModesData.RUSH_LEN]
		_biome_label.text = "Boss Rush"
	elif GameState.dungeon_active:
		_stage_kicker.text = "DUNGEON"
		_stage_label.text = "%d/%d" % [GameState.dungeon_room, DungeonsData.ROOM_COUNT]
		_biome_label.text = str(DungeonsData.dungeon_for_day(GameState.day_index()).name) + (" · D%d" % GameState.dungeon_depth if GameState.dungeon_depth > 1 else "")
	else:
		_stage_kicker.text = "STAGE"
		_stage_label.text = str(s)
		var biome: String = str(StageVariety.get_biome(s).get("name", ""))
		_biome_label.text = biome + ("  ·  farming" if GameState.farming else "")
	if s != _last_stage:
		if _last_stage != -1 and not bool(Settings.get_value("reduced_motion")):
			_stage_label.pivot_offset = _stage_label.size * Vector2(0.0, 0.5)
			var tw := create_tween()
			_stage_label.scale = Vector2(1.15, 1.15)
			tw.tween_property(_stage_label, "scale", Vector2.ONE, 0.2)
		_last_stage = s
	_gold_label.text = GameState.format_num(floorf(GameState.gold))   # whole coins in the HUD
	_gem_label.text = GameState.format_num(float(GameState.gems))
	_ticket_pill.visible = GameState.feature("dungeon")
	_ticket_label.text = str(GameState.tickets)

func _refresh_skills() -> void:
	if _skill_bar != null and _seal_sig != ",".join(PackedStringArray(GameState.loadout())):
		_build_skill_seals()
	var any: bool = false
	for sid in _skill_btns.keys():
		var d: Dictionary = _skill_btns[sid]
		var b: Button = d.btn
		var owned: bool = GameState.skill_level(sid) > 0
		b.visible = owned and (sid == "power_strike" or GameState.feature("skills"))
		if b.visible:
			any = true
		var cd: float = GameState.skill_cooldown(sid)
		var ready: bool = GameState.can_use_skill(sid)
		b.disabled = not ready
		(d.label as Label).text = (str(ceili(cd)) + "s") if cd > 0.0 else str(d.name)
		(d.label as Label).add_theme_color_override("font_color", UiKit.GOLD if ready else UiKit.FAINT)
		(d.icon as Control).modulate.a = 1.0 if ready else 0.35
		var seal = d.get("seal")
		if seal != null:
			seal.accent = UiKit.GOLD if ready else Color("5c5140")
			seal.queue_redraw()
		var pulse: bool = _goal_target == "skill_" + sid and ready
		b.modulate = Color(1.25, 1.2, 0.9) if (pulse and fmod(_pulse_t, 0.8) < 0.4) else Color.WHITE
	_skill_bar.visible = any and GameState.ftue_step >= 4
	if _skill_dock != null:
		_skill_dock.visible = _skill_bar.visible

func _refresh_goal_strip() -> void:
	var stack: Dictionary = GameState.goal_hierarchy()
	var cur: Dictionary = stack.get("current", {})
	var nxt: Dictionary = stack.get("next_reward", {})
	var maj: Dictionary = stack.get("major", {})
	var micro: Dictionary = stack.get("micro", {})
	_goal_label.text = str(cur.get("text", micro.get("text", "")))
	if _goal_reward_label != null:
		_goal_reward_label.text = "Next: " + str(nxt.get("text", ""))
	if _goal_major_label != null:
		_goal_major_label.text = "Major: " + str(maj.get("text", ""))
	_goal_target = str(cur.get("target", ""))
	if _goal_target == "" and GameState.farming:
		_goal_target = "boss"
	var ftue: Dictionary = GameState.ftue_hint()
	if not ftue.is_empty():
		_goal_bar.visible = false
		(_goal_icon as Control).call("set_kind", "play", UiKit.GOLD)
	else:
		_goal_bar.visible = true
		_goal_bar.value = clampf(float(micro.get("progress", cur.get("progress", 0.0))), 0.0, 1.0)
		(_goal_icon as Control).call("set_kind", "skull" if GameState.farming else "star", UiKit.DANGER if GameState.farming else UiKit.GOLD)
	if _build_chip != null:
		var ident: Dictionary = GameState.build_identity()
		_build_chip.text = "Build: " + str(ident.get("name", "Adventurer"))
	if _weekly_chip != null and GameState.feature("goals"):
		var wi: Dictionary = GameState.weekly_info()
		_weekly_chip.text = "Weekly: %s %d" % [str(wi.get("name", "")), int(wi.get("progress", 0))]
		_weekly_chip.visible = str(wi.get("name", "")) != ""
	elif _weekly_chip != null:
		_weekly_chip.visible = false
	_boost_pill.visible = GameState.boost_seconds > 0.0
	if _boost_pill.visible:
		_boost_label.text = "2x " + GameState.format_duration(GameState.boost_seconds)

func _on_goal_strip_pressed() -> void:
	AudioManager.play_sfx("ui")
	if _goal_target.begins_with("tab_"):
		_select_tab(_goal_target.substr(4))
	elif _goal_target == "boss":
		_select_tab("fight")

func _refresh_tab_bar() -> void:
	var any_extra: bool = false
	for i in _tab_btns.size():
		var tb: Dictionary = _tab_btns[i]
		var f: String = str(tb.feature)
		var vis: bool = f == "" or GameState.feature(f)
		(tb.btn as Button).visible = vis
		if f != "" and vis:
			any_extra = true
		var active: bool = str(tb.id) == _tab
		_style_tab(tb.btn as Button, active)
		var col: Color = UiKit.GOLD if active else UiKit.MUTED
		(tb.icon as Control).modulate = Color.WHITE
		if (tb.icon as Control).get("color") != col:
			(tb.icon as Control).call("set_kind", (tb.icon as Control).get("kind"), col)
		if (tb.label as Label).get_theme_color("font_color") != col:   # No theme churn per refresh
			(tb.label as Label).add_theme_color_override("font_color", col)
		var n: int = 0
		match str(tb.id):
			"goals":
				n = GameState.goals_attention()
			"heroes":
				n = 1 if (_hero_affordable() and _tab != "heroes") else 0
			"skills":
				n = 1 if (_skill_affordable() and _tab != "skills") else 0
		var badge: Label = _tab_badges[i]
		var is_new: bool = _new_tabs.has(str(tb.id))
		badge.visible = vis and (n > 0 or is_new)
		badge.text = "NEW" if is_new else (str(n) if str(tb.id) == "goals" else "!")
		var pulse: bool = _goal_target == "tab_" + str(tb.id) and not active
		(tb.btn as Button).modulate = Color(1.3, 1.25, 0.9) if (pulse and fmod(_pulse_t, 0.8) < 0.4) else Color.WHITE
	_tab_bar.get_parent().visible = any_extra

func _on_skill_pressed(sid: String) -> void:
	if not GameState.use_skill(sid):
		AudioManager.play_sfx("error")
	_refresh_skills()

func _hero_affordable() -> bool:
	for i in GameState.hero_levels.size():
		if GameState.hero_unlocked(i) and GameState.gold >= GameState.hero_cost(i, 1):
			return true
	return false

func _skill_affordable() -> bool:
	for s in SkillsData.SKILLS:
		var sid: String = str(s.id)
		if GameState.skill_unlocked(sid) and GameState.skill_level(sid) < int(s.max_level) and GameState.skill_points >= SkillsData.upgrade_cost(sid, GameState.skill_level(sid)):
			return true
	return false

func _select_tab(id: String) -> void:
	if id != _tab:
		AudioManager.play_sfx("tab")
		Analytics.count("tab_" + id)   # on-device feature-use counter
	_new_tabs.erase(id)
	_tab = id
	_fight_more = false
	_tab_sig = ""
	_scroll.scroll_vertical = 0
	_apply_arena_height()
	_refresh_tab_bar()
	_refresh_tab()

## Full battle on the Fight tab, compact everywhere else (and in the Fight details view).
## On short screens the battle gives up height so the action row always fits whole.
func _apply_arena_height() -> void:
	var h: int = ARENA_COMPACT
	if _tab == "fight" and not _fight_more:
		var vp_h: float = get_viewport_rect().size.y if is_inside_tree() else 1280.0
		var chrome: float = 96.0 + 108.0 + 52.0 + 112.0 + 28.0 + float(QUICK_ROW_H)
		var safe_v: float = float(_safe.get_theme_constant("margin_top") + _safe.get_theme_constant("margin_bottom")) if _safe != null else 0.0
		h = clampi(int(vp_h - chrome - safe_v), ARENA_COMPACT, ARENA_H)
		h -= h % 2
	_arena.custom_minimum_size = Vector2(0, h)

func _set_fight_more(on: bool) -> void:
	_fight_more = on
	_tab_sig = ""
	_scroll.scroll_vertical = 0
	_apply_arena_height()
	_refresh_tab()

func _refresh_tab() -> void:
	var sig: String = _tab + "|" + _signature()
	if sig != _tab_sig:
		var keep: int = _scroll.scroll_vertical if sig.get_slice("|", 0) == _tab_sig.get_slice("|", 0) else 0
		_tab_sig = sig
		for c in _content.get_children():
			c.queue_free()
		_live = {}
		match _tab:
			"fight":
				_build_fight()
			"heroes":
				_build_heroes()
			"skills":
				_build_skills()
			"gear":
				_build_gear()
			"goals":
				_build_goals()
			"realm":
				_build_realm()
			"shop":
				_build_shop()
		# Keep the last CTA clear of the tab bar on short phones (the battle view's single
		# action row is sized to fit and needs no tail).
		if not (_tab == "fight" and not _fight_more):
			var pad := Control.new()
			pad.custom_minimum_size = Vector2(0, 28)
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_content.add_child(pad)
		if keep > 0:
			_restore_scroll.call_deferred(keep)
	_update_live()

func _restore_scroll(v: int) -> void:
	_scroll.scroll_vertical = v

func _signature() -> String:
	## Anything that changes the STRUCTURE of the current tab (rows appearing/disappearing).
	match _tab:
		"fight":
			return "%s%s%s%s%s%d%s%s%s%s" % [GameState.farming, GameState.dungeon_active, GameState.feature("dungeon"), GameState.feature("ascend"), GameState.can_ascend(), GameState.ad_uses_left("boost"), GameState.is_supporter(), GameState.feature("heroes"), GameState.feature("goals"), _fight_more] + str(GameState.can_transcend()) + str(GameState.sigils())
		"heroes":
			var n: int = 0
			for i in GameState.hero_levels.size():
				if GameState.hero_unlocked(i):
					n += 1
			var tiers: int = 0
			for i in GameState.hero_levels.size():
				tiers += GameState.hero_tier(i)
			return "%d|%d|%d|%s|%d" % [n, GameState.heroes_owned(), int(Settings.get_value("buy_mode")), _bonds_open, tiers]
		"skills":
			var u: int = 0
			for s in SkillsData.SKILLS:
				if GameState.skill_unlocked(str(s.id)):
					u += 1
			return str(u)
		"gear":
			var parts: PackedStringArray = [str(GameState.inventory.size())]
			for s in GearData.SLOTS:
				var it: Variant = GameState.equipped.get(s)
				parts.append(str(it.get("uid", it.get("name", ""))) + str(it.get("level", 0)) + "r" + str(it.get("reforges", 0)) if it is Dictionary else "-")
			parts.append(str(GameState.boss_loot_found()))
			return ",".join(parts)
		"goals":
			return "%d|%s|%s|%s|%s|%d" % [GameState.day_index(), str(GameState.missions.get("claimed", [])), GameState.can_claim_daily(), str(GameState.achievements), str(GameState.cosmetics.title), (GameState.cosmetics.owned as Array).size()]
		"shop":
			return "%s|%s|%s|%s|%s" % [str(GameState.entitlements), str(GameState.cosmetics), str(IAPService.prices.size()), IAPService.status_text, _cos_kind]
		"realm":
			return "%d|%d|%d|%d|%s|%d|%d|%d|%d|%d|%d" % [_realm_page, GameState.codex_found(), (GameState.v4.get("biomes_seen", []) as Array).size(), GameState.bosses_beaten() * 1000 + GameState.lieutenants_beaten(),
				GameState.dungeon_active, GameState.tower_best(), GameState.rush_runs_left(), GameState.expeditions().size(), GameState.expeditions_ready(), GameState.event_claimable(), GameState.expedition_candidates().size()] + "|%s|%d" % [_realm_section, (GameState.v4.get("relics", {}) as Dictionary).size()]
	return ""

# ================================================================== tab helpers
var _hero_tick: Dictionary = {}   # per-tick values shared by the hero rows

func _add_updater(f: Callable) -> void:
	if not _live.has("u"):
		_live["u"] = []
	_live["u"].append(f)

func _update_live() -> void:
	for f in _live.get("u", []):
		f.call()

func _card(title: String, icon_kind: String = "", icon_col: Color = UiKit.GOLD, parent: Control = null) -> VBoxContainer:
	var p := UiKit.card_panel(UiKit.PANEL, UiKit.PLATE_ACCENT, UiKit.S3)
	(parent if parent != null else _content).add_child(p)
	var v := UiKit.vbox(UiKit.S2)
	p.add_child(v)
	if title != "":
		var h := UiKit.hbox(10)
		v.add_child(h)
		if icon_kind != "":
			h.add_child(Icon.make(icon_kind, icon_col, 32))
		var l := UiKit.label(title, UiKit.LG, UiKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # Large text (48 px) wraps instead of widening the tab
		h.add_child(l)
	return v

func _section(title: String) -> void:
	var l := UiKit.label(title.to_upper(), UiKit.XS, UiKit.MUTED)
	_content.add_child(l)

func _cost_button(icon_kind: String, col: Color, text: String, kind: String = "primary", min_w: int = 200) -> Array:
	var b := UiKit.button("", kind, UiKit.MD)
	b.set_meta("kind", kind)
	b.custom_minimum_size = Vector2(min_w, UiKit.TOUCH)
	var h := UiKit.hbox(6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(h)
	if icon_kind != "":
		h.add_child(Icon.make(icon_kind, col, 28))
	var l := UiKit.label(text, UiKit.MD, UiKit.ACCENT_DARK if kind == "primary" else UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	# The button widens with its price (Large text puts it on the 48 px tier), so the
	# icon + price never spill past the button edge.
	h.minimum_size_changed.connect(func() -> void:
		if is_instance_valid(b) and is_instance_valid(h):
			b.custom_minimum_size.x = maxf(float(min_w), h.get_combined_minimum_size().x + 20.0))
	return [b, l]

func _set_cost_state(b: Button, l: Label, can: bool) -> void:
	b.disabled = not can
	var on_col: Color = UiKit.ACCENT_DARK if str(b.get_meta("kind", "primary")) == "primary" else UiKit.TEXT
	l.add_theme_color_override("font_color", on_col if can else UiKit.FAINT)

func _press(f: Callable, sfx: String = "ui") -> Callable:
	return func() -> void:
		if sfx != "":
			AudioManager.play_sfx(sfx)
		f.call()
		_tab_sig = ""
		_on_tick()

# ================================================================== FIGHT tab
func _build_fight() -> void:
	if GameState.feature("heroes") and not _fight_more:
		_build_fight_quick()
		return
	if _fight_more:
		var back := UiKit.button("Back to battle", "ghost", UiKit.SM, 64)
		back.name = "BackToBattle"
		back.pressed.connect(func() -> void:
			AudioManager.play_sfx("tab")
			_set_fight_more(false))
		_content.add_child(back)
	if not GameState.feature("heroes"):
		var hint := UiKit.label("Tap to strike. Gold hires a hero.", UiKit.SM, UiKit.MUTED)
		_content.add_child(hint)
		var fl := UiKit.label("", UiKit.XS, UiKit.FAINT)
		_content.add_child(fl)
		_add_updater(func() -> void:
			fl.text = "Defeated %d / 3" % mini(int(GameState.stats.kills), 3))
		return
	if GameState.dungeon_active:
		var dv := _card("In the Tower" if GameState.trial_kind == "tower" else ("Boss Rush" if GameState.trial_kind == "rush" else "In the dungeon"), "door", UiKit.ESSENCE)
		var dl := UiKit.wrap_label("", UiKit.SM, UiKit.TEXT)
		dv.add_child(dl)
		var leave := UiKit.button("Leave" if GameState.trial_kind != "" else "Leave dungeon", "secondary")
		leave.pressed.connect(_press(func() -> void: GameState.abandon_dungeon()))
		dv.add_child(leave)
		_add_updater(func() -> void:
			if GameState.trial_kind == "tower":
				dl.text = "Floor %d of %d open. Each floor cleared pays at once; the climb goes on until you fall or leave." % [GameState.trial_floor, GameState.tower_open()]
			elif GameState.trial_kind == "rush":
				dl.text = "Boss %d of %d. Each boss beaten gives a Soulstone; beat all %d for one more. Half your health returns between bosses." % [GameState.trial_floor, ModesData.RUSH_LEN, ModesData.RUSH_LEN]
			else:
				dl.text = "%sRoom %d of %d. Clear the guardian in room %d for gems, gold and a %s item. Leaving keeps the Essence earned so far." % [("Depth %d. " % GameState.dungeon_depth) if GameState.dungeon_depth > 1 else "", GameState.dungeon_room, DungeonsData.ROOM_COUNT, DungeonsData.ROOM_COUNT, "Epic+" if GameState.dungeon_depth >= 5 else "Rare+"])
	if GameState.farming and not GameState.dungeon_active:
		var bv := _card("Boss waiting", "skull", UiKit.DANGER)
		var bl := UiKit.wrap_label("", UiKit.SM, UiKit.TEXT)
		bv.add_child(bl)
		var bb := UiKit.button("Challenge boss", "primary")
		bb.pressed.connect(_press(func() -> void: GameState.challenge_boss(), "boss"))
		bv.add_child(bb)
		_add_updater(func() -> void:
			var est: float = GameState.boss_ready_estimate()
			var pct: int = clampi(roundi(0.8 / maxf(est, 0.01) * 100.0), 0, 999)
			bl.text = ("You look strong enough. Go for it!" if est < 0.8 else "Estimated strength: %d%% of what you need. You are farming stage %d for gold meanwhile." % [mini(pct, 99), GameState.stage])
			UiKit.style_button(bb, "primary" if est < 0.8 else "secondary"))

	if not GameState.feature("goals"):
		_build_power_card()
		return
	# Gold boost + time warp
	var ads_on: bool = AdService.ads_visible()
	var gv := _card("Gold boost" if ads_on else "Time Warp", "coin", UiKit.GOLD)
	var gl := UiKit.wrap_label("", UiKit.SM, UiKit.MUTED)
	gv.add_child(gl)
	var row := UiKit.hbox(10)
	gv.add_child(row)
	var boost := UiKit.button("", "gem", UiKit.SM)
	boost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # Shares the row with a price button that grows at Large text
	boost.pressed.connect(_press(func() -> void: AdService.request_reward("boost")))
	boost.visible = ads_on
	row.add_child(boost)
	var warp_arr: Array = _cost_button("gem", UiKit.GEM, "Time Warp  %d" % int(Balance.num("gems", "time_warp_cost", 60)), "secondary", 250)
	var warp: Button = warp_arr[0]
	warp.pressed.connect(_press(func() -> void:
		var g: float = GameState.time_warp()
		if g > 0.0:
			_toast("Time Warp: +%s gold" % GameState.format_num(g), UiKit.GOLD)
			AudioManager.play_sfx("coin"), "ui"))
	row.add_child(warp)
	_add_updater(func() -> void:
		var mins: int = int(Balance.num("ads", "boost_minutes", 30))
		var left: int = GameState.ad_uses_left("boost")
		var active_txt: String = ("Active: %s left. " % GameState.format_duration(GameState.boost_seconds)) if GameState.boost_seconds > 0.0 else ""
		if ads_on:
			gl.text = active_txt + "2x gold from kills for %d min (%d left today). Time Warp grants 2 hours of offline gold instantly." % [mins, left]
		else:
			gl.text = active_txt + "Time Warp grants 2 hours of offline gold instantly."
		boost.text = AdService.button_label("boost", "+%d min 2x gold" % mins)
		boost.disabled = not AdService.can_offer("boost") or AdService.busy
		_set_cost_state(warp, warp_arr[1], GameState.gems >= int(Balance.num("gems", "time_warp_cost", 60))))

	if GameState.feature("dungeon"):
		var dd: Dictionary = DungeonsData.dungeon_for_day(GameState.day_index())
		var dv2 := _card("Daily Dungeon: %s" % str(dd.name), "door", UiKit.ESSENCE)
		dv2.add_child(UiKit.wrap_label("%s 8 rooms of tougher foes. Rewards Essence for gear upgrades, gems, and a Rare-or-better item on a full clear." % str(dd.desc), UiKit.SM))
		var dopen: int = GameState.dungeon_depth_open()
		_dungeon_pick = clampi(_dungeon_pick, 1, dopen) if _dungeon_pick > 0 else dopen
		if dopen > 1:
			var drow := UiKit.hbox(8)
			dv2.add_child(drow)
			var dm := UiKit.button("-", "secondary", UiKit.SM)
			dm.custom_minimum_size = Vector2(88, UiKit.TOUCH)
			var dlab := UiKit.label("", UiKit.SM, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
			dlab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var dp := UiKit.button("+", "secondary", UiKit.SM)
			dp.custom_minimum_size = Vector2(88, UiKit.TOUCH)
			dm.pressed.connect(_press(func() -> void: _dungeon_pick = maxi(1, _dungeon_pick - 1)))
			dp.pressed.connect(_press(func() -> void: _dungeon_pick = mini(GameState.dungeon_depth_open(), _dungeon_pick + 1)))
			drow.add_child(dm)
			drow.add_child(dlab)
			drow.add_child(dp)
			var dinfo := UiKit.wrap_label("", UiKit.XS, UiKit.MUTED)
			dv2.add_child(dinfo)
			_add_updater(func() -> void:
				dlab.text = "Depth %d of %d" % [_dungeon_pick, GameState.dungeon_depth_open()]
				dm.disabled = _dungeon_pick <= 1
				dp.disabled = _dungeon_pick >= GameState.dungeon_depth_open()
				var rid: String = ModesData.depth_rule_id(_dungeon_pick)
				dinfo.text = "Foes x%s HP · rewards x%s%s%s" % [str(snappedf(ModesData.depth_hp(_dungeon_pick), 0.1)), str(snappedf(ModesData.depth_reward_mult(_dungeon_pick), 0.01)), (" · " + str(WorldData.RULES[rid].name)) if rid != "none" else "", " · Epic+ guardian loot" if _dungeon_pick >= 5 else ""])
		var enter := UiKit.button("", "primary")
		enter.clip_text = true   # A long state text never widens the page (Large text)
		enter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		enter.pressed.connect(_press(func() -> void:
			if GameState.enter_dungeon(clampi(_dungeon_pick, 1, GameState.dungeon_depth_open())):
				AudioManager.play_music("deep")
				_arena.banner(str(dd.name), UiKit.ESSENCE, ("Depth %d · " % GameState.dungeon_depth if GameState.dungeon_depth > 1 else "") + "Room 1 of 8"), "open"))
		dv2.add_child(enter)
		_add_updater(func() -> void:
			var free: int = GameState.dungeon_runs_left()
			if GameState.dungeon_active:
				enter.text = "In progress"
			elif GameState.in_boss and (free > 0 or GameState.tickets > 0):
				enter.text = "After this boss fight"
			else:
				enter.text = "Enter (free today)" if free > 0 else ("Enter (1 ticket, %d owned)" % GameState.tickets if GameState.tickets > 0 else "Next free run tomorrow")
			enter.disabled = not GameState.can_enter_dungeon())

	if GameState.feature("ascend"):
		var av := _card("Ascension", "marks", UiKit.MARKS)
		var al := UiKit.wrap_label("", UiKit.SM, UiKit.TEXT)
		av.add_child(al)
		var ab := UiKit.button("", "primary")
		ab.pressed.connect(_press(_confirm_ascend, "open"))
		av.add_child(ab)
		_add_updater(func() -> void:
			var gain: float = GameState.ascend_preview()
			if GameState.can_ascend():
				al.text = "Restart from stage 1 with +%s Legend Marks. Each Mark adds +%d%% hero DPS forever (you have %s: +%s%%). Gold and hero levels reset; gear, skills, gems and Marks stay." % [GameState.format_num(gain), roundi(Balance.mark_bonus() * 100.0), GameState.format_num(GameState.marks), GameState.format_num(GameState.marks * Balance.mark_bonus() * 100.0)]
				ab.text = "Ascend for %s Marks" % GameState.format_num(gain)
				ab.disabled = false
			else:
				al.text = "Reach stage %d in this run to Ascend: restart stronger with Legend Marks (+%d%% DPS each, permanent)." % [Balance.ascend_min_stage(), roundi(Balance.mark_bonus() * 100.0)]
				ab.text = "Reach stage %d" % Balance.ascend_min_stage()
				ab.disabled = true)
		# Transcendence: the second prestige tier
		if GameState.ascensions >= 3 or GameState.sigils() > 0:
			var tv := _card("Transcendence", "crown", UiKit.ESSENCE)
			var tl := UiKit.wrap_label("", UiKit.SM, UiKit.TEXT)
			tv.add_child(tl)
			var tb := UiKit.button("", "primary")
			tb.pressed.connect(_press(_confirm_transcend, "open"))
			tv.add_child(tb)
			_add_updater(func() -> void:
				var since: int = int(GameState.v4.get("asc_since", 0))
				var sg: int = GameState.sigils()
				var have: String = "Sigils: %d (+%d%% Marks per Ascension, +%d%% hero DPS)." % [sg, roundi(sg * MetaData.SIGIL_MARKS * 100.0), roundi(sg * MetaData.SIGIL_DPS * 100.0)]
				if GameState.can_transcend():
					tl.text = "Ascend and give up half your Marks for %d Sigil%s. The Mark Path you bought stays. %s" % [GameState.transcend_preview(), "" if GameState.transcend_preview() == 1 else "s", have]
					tb.text = "Transcend for %d Sigil%s" % [GameState.transcend_preview(), "" if GameState.transcend_preview() == 1 else "s"]
					tb.disabled = false
				else:
					tl.text = "Needs %d Ascensions since your last Transcendence (%d so far), best stage %d, and 200K+ Marks. %s" % [MetaData.TRANSCEND_ASCENSIONS, since, MetaData.TRANSCEND_STAGE, have]
					tb.text = "Not ready yet"
					tb.disabled = true)

	_build_power_card()

## The battle view's only content: one framed row of up to three action tiles that fits the
## space under the skills on a 16:9 phone (QUICK_ROW_H), so nothing is ever cut off.
func _build_fight_quick() -> void:
	var p := PanelContainer.new()
	p.name = "QuickRow"
	p.add_theme_stylebox_override("panel", UiKit.plate("row", UiKit.PANEL_LO, UiKit.PLATE_ACCENT, 8))
	p.custom_minimum_size = Vector2(0, QUICK_ROW_H)
	_content.add_child(p)
	var row := UiKit.hbox(8)
	p.add_child(row)
	# 1) the moment's main action: boss, dungeon, or nothing
	if GameState.dungeon_active:
		var t1: Array = _quick_tile(row, "door", UiKit.ESSENCE, "Tower" if GameState.trial_kind == "tower" else ("Rush" if GameState.trial_kind == "rush" else "Dungeon"), "secondary")
		t1[0].pressed.connect(_press(func() -> void: GameState.abandon_dungeon()))
		# Progress goes in the tile title and the status line is just the action, so both fit.
		_add_updater(func() -> void:
			t1[1].text = ("Floor %d" % GameState.trial_floor) if GameState.trial_kind == "tower" else ("Rush %d/%d" % [GameState.trial_floor, ModesData.RUSH_LEN] if GameState.trial_kind == "rush" else "Room %d/%d" % [GameState.dungeon_room, DungeonsData.ROOM_COUNT])
			t1[2].text = "Tap to leave")
	elif GameState.farming:
		var t2: Array = _quick_tile(row, "skull", UiKit.DANGER, "Boss", "primary")
		t2[0].pressed.connect(_press(func() -> void: GameState.challenge_boss(), "boss"))
		_add_updater(func() -> void:
			var est: float = GameState.boss_ready_estimate()
			var pct: int = clampi(roundi(0.8 / maxf(est, 0.01) * 100.0), 0, 99)
			t2[2].text = "Challenge!" if est < 0.8 else "%d%% strength" % pct
			_quick_kind(t2, "primary" if est < 0.8 else "secondary"))
	elif GameState.feature("dungeon"):
		var t3: Array = _quick_tile(row, "door", UiKit.ESSENCE, "Dungeon", "primary")
		t3[0].pressed.connect(_press(func() -> void:
			var dd: Dictionary = DungeonsData.dungeon_for_day(GameState.day_index())
			if GameState.enter_dungeon(GameState.dungeon_depth_open()):
				AudioManager.play_music("deep")
				_arena.banner(str(dd.name), UiKit.ESSENCE, ("Depth %d · " % GameState.dungeon_depth if GameState.dungeon_depth > 1 else "") + "Room 1 of 8"), "open"))
		_add_updater(func() -> void:
			var free: int = GameState.dungeon_runs_left()
			if GameState.in_boss and (free > 0 or GameState.tickets > 0):
				t3[2].text = "After boss"
			else:
				t3[2].text = "Free today" if free > 0 else ("1 ticket" if GameState.tickets > 0 else "Tomorrow")
			t3[0].disabled = not GameState.can_enter_dungeon()
			_quick_kind(t3, "primary" if GameState.can_enter_dungeon() else "secondary"))
	# 2) gold: Time Warp (or the ad boost in builds with ads)
	if GameState.feature("goals"):
		var cost: int = int(Balance.num("gems", "time_warp_cost", 60))
		if AdService.ads_visible():
			var tb: Array = _quick_tile(row, "coin", UiKit.GOLD, "2x Gold", "gem")
			tb[0].name = "BoostTile"
			tb[0].pressed.connect(_press(func() -> void: AdService.request_reward("boost")))
			_add_updater(func() -> void:
				tb[2].text = ("%s left" % GameState.format_duration(GameState.boost_seconds)) if GameState.boost_seconds > 0.0 else AdService.button_label("boost", "%d min" % int(Balance.num("ads", "boost_minutes", 30)))
				tb[0].disabled = not AdService.can_offer("boost") or AdService.busy)
		else:
			var tw: Array = _quick_tile(row, "gem", UiKit.GEM, "Time Warp", "secondary")
			tw[0].name = "TimeWarpTile"
			tw[0].pressed.connect(_press(func() -> void:
				var g: float = GameState.time_warp()
				if g > 0.0:
					_toast("Time Warp: +%s gold" % GameState.format_num(g), UiKit.GOLD)
					AudioManager.play_sfx("coin"), "ui"))
			_add_updater(func() -> void:
				tw[2].text = "2h gold · %d" % cost
				tw[0].disabled = GameState.gems < cost)
	# 3) everything else lives one tap away
	var tm: Array = _quick_tile(row, "sword", UiKit.TEXT, "Power", "secondary")
	tm[0].name = "PowerTile"
	tm[0].pressed.connect(func() -> void:
		AudioManager.play_sfx("open")
		_set_fight_more(true))
	_add_updater(func() -> void:
		if GameState.feature("ascend") and GameState.can_ascend():
			tm[2].text = "Ascend ready"
			tm[2].add_theme_color_override("font_color", UiKit.MARKS)
		else:
			tm[2].text = "Marks, stats" if GameState.feature("ascend") else "Your stats"
			tm[2].add_theme_color_override("font_color", UiKit.MUTED))

## One action tile: pixel button with an icon, a bold title and a small status line.
## Returns [button, title, status].
func _quick_tile(parent: Control, icon_kind: String, icon_col: Color, title: String, kind: String) -> Array:
	var b := UiKit.button("", kind, UiKit.SM, QUICK_ROW_H - 20)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	parent.add_child(b)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 4)
	m.add_theme_constant_override("margin_bottom", 8)
	b.add_child(m)
	var h := UiKit.hbox(8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(h)
	var ic: Control = Icon.make(icon_kind, icon_col if kind != "primary" else UiKit.ACCENT_DARK, 28)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var v := UiKit.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var fg: Color = UiKit.ACCENT_DARK if kind == "primary" else UiKit.TEXT
	var tl := UiKit.label(title, UiKit.SM, fg)
	UiKit.apply_font(tl, UiKit.SM, true)
	tl.clip_text = true
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tl)
	var sl := UiKit.label("", UiKit.XS, fg.darkened(0.15) if kind == "primary" else UiKit.MUTED)
	sl.clip_text = true
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sl)
	return [b, tl, sl, ic]

func _quick_kind(tile: Array, kind: String) -> void:
	var b: Button = tile[0]
	if str(b.get_meta("kind", "")) == kind:
		return
	UiKit.style_button(b, kind)
	var fg: Color = UiKit.ACCENT_DARK if kind == "primary" else UiKit.TEXT
	(tile[1] as Label).add_theme_color_override("font_color", fg)
	(tile[2] as Label).add_theme_color_override("font_color", fg.darkened(0.15) if kind == "primary" else UiKit.MUTED)

func _build_power_card() -> void:
	var sv := _card("Your power", "sword", UiKit.TEXT)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	sv.add_child(grid)
	var stat_labels: Dictionary = {}
	for k in ["Hero DPS", "Tap damage", "Crit chance", "Toughness", "Gold bonus", "Legend Marks"]:
		var kl := UiKit.label(k, UiKit.SM, UiKit.MUTED)
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(kl)
		var vl := UiKit.label("", UiKit.SM, UiKit.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		grid.add_child(vl)
		stat_labels[k] = vl
	var bl2 := UiKit.wrap_label("", UiKit.XS, UiKit.MUTED)
	sv.add_child(bl2)
	_add_updater(func() -> void:
		stat_labels["Hero DPS"].text = GameState.format_num(GameState.get_dps())
		stat_labels["Tap damage"].text = GameState.format_num(GameState.get_tap_damage())
		stat_labels["Crit chance"].text = "%d%%" % roundi(GameState.get_crit_chance() * 100.0)
		stat_labels["Toughness"].text = "%d%%" % roundi(GameState.get_toughness() * 100.0)
		stat_labels["Gold bonus"].text = "x%.2f" % GameState.get_gold_mult()
		stat_labels["Legend Marks"].text = GameState.format_num(GameState.marks)
		var b: Dictionary = GameState.blessing()
		bl2.text = "This week: %s (%s)." % [str(b.name), str(b.desc)])
	if GameState.feature("ascend"):
		_build_mark_path_card()


func _build_mark_path_card() -> void:
	if not GameState.feature("ascend"):
		return
	var pv := _card("Legend Mark Path", "marks", UiKit.MARKS)
	pv.add_child(UiKit.wrap_label("Spend Marks for specialized power. Marks spent here no longer count toward raw DPS — a real choice.", UiKit.SM, UiKit.MUTED))
	pv.add_child(UiKit.label("Available Marks: %s" % GameState.format_num(GameState.marks), UiKit.SM, UiKit.GOLD))
	var ident: Dictionary = GameState.build_identity()
	pv.add_child(UiKit.wrap_label("Build identity: %s — %s" % [str(ident.get("name", "")), str(ident.get("blurb", ""))], UiKit.XS, UiKit.MUTED))
	for n in RetentionData.mark_nodes():
		var nid: String = str(n.id)
		var row := UiKit.hbox(8)
		pv.add_child(row)
		var col := UiKit.vbox(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var owned: bool = GameState.mark_path.has(nid)
		col.add_child(UiKit.wrap_label("%s · %s" % [str(n.get("name", "")), str(n.get("branch", ""))], UiKit.SM, UiKit.GOLD if owned else UiKit.TEXT))
		col.add_child(UiKit.wrap_label(str(n.get("desc", "")), UiKit.XS, UiKit.MUTED))
		var b := UiKit.button("", "primary" if not owned else "secondary", UiKit.SM, 72)
		b.custom_minimum_size.x = 150
		b.pressed.connect(_press(func() -> void:
			if GameState.buy_mark_node(nid):
				AudioManager.play_sfx("levelup")
				_toast("Mark Path: %s" % str(n.get("name", "")), UiKit.MARKS)
				_tab_sig = ""
			else:
				_toast("Need Marks or prior nodes", UiKit.DANGER), ""))
		row.add_child(b)
		_add_updater(func() -> void:
			var has: bool = GameState.mark_path.has(nid)
			b.text = "Owned" if has else "Spend %s" % str(int(n.get("cost", 0)))
			b.disabled = has or not GameState.can_buy_mark_node(nid))

## True if a dialog with this tag is open or waiting (stops a double-pressed button queueing two).
func _modal_tagged(tag: String) -> bool:
	if _modal_open != null and str(_modal_open.get_meta("tag", "")) == tag:
		return true
	for m in _modal_queue:
		if str((m as Dictionary).get("tag", "")) == tag:
			return true
	return false

func _confirm_ascend() -> void:
	if _modal_tagged("prestige"):
		return
	var gain: float = GameState.ascend_preview()
	_queue_modal("Ascend?", "You will return to stage 1 and your heroes reset to level 0 (Ember Knight stays at 1).\n\nYou gain +%s Legend Marks: +%s%% hero DPS forever.\nGear, skills, gems, Essence and achievements are kept." % [GameState.format_num(gain), GameState.format_num(gain * Balance.mark_bonus() * 100.0)],
		[{"text": "Not yet", "kind": "secondary"}, {"text": "Ascend", "kind": "primary", "cb": func() -> void:
			if not GameState.ascend():
				_toast("Leave the current mode to Ascend.", UiKit.MUTED)}], "prestige")

func _confirm_transcend() -> void:
	if _modal_tagged("prestige"):
		return
	var g: int = GameState.transcend_preview()
	_queue_modal("Transcend?", "This Ascends you as usual, then gives up half your Legend Marks.\n\nYou gain %d Sigil%s. Each Sigil is permanent: +%d%% Marks from every Ascension and +%d%% hero DPS, so the Marks come back fast.\nYour Mark Path, gear, relics, skills, gems and Essence are kept." % [g, "" if g == 1 else "s", roundi(MetaData.SIGIL_MARKS * 100.0), roundi(MetaData.SIGIL_DPS * 100.0)],
		[{"text": "Not yet", "kind": "secondary"}, {"text": "Transcend", "kind": "primary", "cb": func() -> void:
			if not GameState.transcend():
				_toast("Leave the current mode to Transcend.", UiKit.MUTED)}], "prestige")

# ================================================================== HEROES tab
func _build_heroes() -> void:
	# Perf: one DPS multiplier + best-buy pass per tick, shared by every row of the list.
	_add_updater(func() -> void:
		_hero_tick["mult"] = GameState.dps_multiplier()
		_hero_tick["best"] = GameState.best_hero_purchase())
	var top := UiKit.hbox(8)
	_content.add_child(top)
	var info := UiKit.label("Buy", UiKit.SM, UiKit.MUTED)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	var mode: int = int(Settings.get_value("buy_mode"))
	for m in [1, 10, 0]:
		var b := UiKit.button("x%d" % m if m > 0 else "Max", "primary" if m == mode else "secondary", UiKit.SM, 64)
		b.custom_minimum_size.x = 96
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("toggle")
			Settings.set_value("buy_mode", m)
			_tab_sig = "")
		top.add_child(b)
	var hint := UiKit.wrap_label("Every 25 levels a hero's DPS doubles (triples after Lv 100). Each new role adds +5% party DPS.", UiKit.XS)
	_content.add_child(hint)
	_build_legion_card()
	var shown_locked: int = 0
	for i in GameState.hero_levels.size():
		var unlocked: bool = GameState.hero_unlocked(i)
		if not unlocked:
			if shown_locked >= 1:
				break
			shown_locked += 1
		_hero_row(i, unlocked)

## Pixel portrait (assets/sprites/realm/portraits/<id>.png);
## a locked hero shows as a dark silhouette.
func _hero_portrait(i: int, unlocked: bool, px: int) -> Control:
	var path: String = "res://assets/sprites/realm/portraits/%s.png" % str(HeroesData.HEROES[i].id)
	if not ResourceLoader.exists(path):
		return Icon.make("heroes" if unlocked else "lock", Color(HeroesData.HEROES[i].color) if unlocked else UiKit.FAINT, 44)
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(px, px)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		tr.modulate = Color(0, 0, 0, 0.8)
	return tr

func _hero_row(i: int, unlocked: bool) -> void:
	var h: Dictionary = HeroesData.HEROES[i]
	var p := UiKit.panel(UiKit.PANEL if unlocked else UiKit.PANEL_LO, UiKit.BORDER, UiKit.S2)
	_content.add_child(p)
	var pv := UiKit.vbox(6)
	p.add_child(pv)
	var row := UiKit.hbox(12)
	pv.add_child(row)
	var portrait := PanelContainer.new()
	portrait.add_theme_stylebox_override("panel", UiKit.box(Color(h.color).darkened(0.55), Color(h.color), 36, 3, 8))
	portrait.custom_minimum_size = Vector2(72, 72)
	row.add_child(portrait)
	portrait.add_child(_hero_portrait(i, unlocked, 64))
	var v := UiKit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var name_row := UiKit.hbox(8)
	v.add_child(name_row)
	var nl := UiKit.label(str(h.name), UiKit.MD, UiKit.TEXT if unlocked else UiKit.MUTED)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(nl)
	var best := UiKit.badge(" BEST ", UiKit.GOOD)
	best.visible = false
	name_row.add_child(best)
	var sub := UiKit.label("", UiKit.XS, UiKit.MUTED)
	sub.clip_text = true
	v.add_child(sub)
	var sub2 := UiKit.label("", UiKit.XS, UiKit.GOLD)
	sub2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub2)
	if not unlocked:
		sub.text = "%s · %s" % [str(h.role), str(h.desc)]
		sub2.text = "Reach stage %d to recruit" % Balance.hero_unlock_stage(i)
		sub2.add_theme_color_override("font_color", UiKit.MUTED)
		return
	var arr: Array = _cost_button("coin", UiKit.ACCENT_DARK, "", "primary", 190)
	var btn: Button = arr[0]
	var bl: Label = arr[1]
	row.add_child(btn)
	btn.pressed.connect(func() -> void:
		var n: int = GameState.hero_buy(i, int(Settings.get_value("buy_mode")))
		if n > 0 and not bool(Settings.get_value("reduced_motion")):
			p.pivot_offset = p.size * 0.5
			var tw := p.create_tween()
			p.scale = Vector2(1.02, 1.02)
			tw.tween_property(p, "scale", Vector2.ONE, 0.12)
		elif n == 0:
			AudioManager.play_sfx("error")
		_on_tick())
	_add_updater(func() -> void:
		var lvl: int = int(GameState.hero_levels[i])
		var mode: int = int(Settings.get_value("buy_mode"))
		var count: int = GameState.hero_buy_count(i, mode)
		var cost: float = GameState.hero_cost(i, count)
		nl.text = "%s  Lv %d" % [str(h.name), lvl] if lvl > 0 else str(h.name)
		var dps: float = Balance.hero_dps(i, lvl) * float(_hero_tick.get("mult", 1.0))
		sub.text = "%s · %s DPS" % [str(h.role), GameState.format_num(dps)] if lvl > 0 else "%s · %s" % [str(h.role), str(h.desc)]
		var nm: int = Balance.next_milestone_level(lvl)
		sub2.text = ("Next x%d at Lv %d" % [roundi(Balance.milestone_mult_at(nm)), nm]) if lvl > 0 else "Recruit to add a new role (+5% party DPS)"
		bl.text = ("Recruit " if lvl == 0 else "+%d  " % count) + GameState.format_num(ceilf(cost) if cost < 1000.0 else cost)   # never show a price lower than what is charged
		_set_cost_state(btn, bl, GameState.gold >= cost)
		best.visible = int(_hero_tick.get("best", -1)) == i and GameState.gold >= cost)
	if int(GameState.hero_levels[i]) > 0:
		_hero_legion_rows(i, pv)

# Legion: Soulstones, promotion tiers, role bonuses, talents and bonds.
func _build_legion_card() -> void:
	var lv := _card("Legion", "crown", UiKit.GOLD)
	var sl := UiKit.label("", UiKit.MD, UiKit.GOLD)
	lv.add_child(sl)
	lv.add_child(UiKit.wrap_label("Bosses drop Soulstones (first clears 1-6, repeats sometimes 1). Promote heroes for x1.25 DPS per tier, their role bonus and talent rows at Bronze, Gold and Legend. Promotions and talents survive Ascension; talents can be changed for free.", UiKit.XS))
	# Bonds: a header with a Show/Hide toggle and one readable row per bond (name + effect,
	# then each member coloured by whether they are recruited and Bronze or better).
	var bh := UiKit.hbox(8)
	lv.add_child(bh)
	var bl := UiKit.label("", UiKit.SM, UiKit.TEXT)
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(bl)
	var bt := UiKit.button("Hide" if _bonds_open else "Show", "ghost", UiKit.XS, 52)
	bt.custom_minimum_size.x = 110
	bt.pressed.connect(_press(func() -> void:
		_bonds_open = not _bonds_open
		_tab_sig = "", "toggle"))
	bh.add_child(bt)
	lv.add_child(UiKit.wrap_label("A bond turns on when every member is recruited and Bronze or better.", UiKit.XS, UiKit.MUTED))
	if _bonds_open:
		for b in LegionData.BONDS:
			var on: bool = GameState.bond_active(b)
			var bp := UiKit.panel(UiKit.PANEL if on else UiKit.PANEL_LO, UiKit.GOLD if on else UiKit.BORDER, UiKit.S1)
			lv.add_child(bp)
			var bv := UiKit.vbox(2)
			bp.add_child(bv)
			var top := UiKit.hbox(8)
			bv.add_child(top)
			var nl := UiKit.label(str(b.name), UiKit.SM, UiKit.GOLD if on else UiKit.TEXT)
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(nl)
			top.add_child(UiKit.label(("Active: " if on else "") + str(b.desc), UiKit.XS, UiKit.ESSENCE if on else UiKit.MUTED))
			var mem := HFlowContainer.new()
			mem.add_theme_constant_override("h_separation", 14)
			bv.add_child(mem)
			for hid in b.heroes:
				var hi: int = HeroesData.index_of(str(hid))
				var ok_m: bool = hi >= 0 and hi < GameState.hero_levels.size() and int(GameState.hero_levels[hi]) > 0 and GameState.hero_tier(hi) >= 1
				var have: bool = hi >= 0 and hi < GameState.hero_levels.size() and int(GameState.hero_levels[hi]) > 0
				var nm: String = str(HeroesData.HEROES[hi].name) if hi >= 0 else str(hid)
				var st: String = "Bronze+" if ok_m else ("needs Bronze" if have else "not recruited")
				mem.add_child(UiKit.label("%s (%s)" % [nm, st], UiKit.XS, UiKit.GOOD if ok_m else (UiKit.TEXT if have else UiKit.FAINT)))
	_add_updater(func() -> void:
		sl.text = "Soulstones: %d" % GameState.soulstones()
		var n: int = 0
		for b in LegionData.BONDS:
			if GameState.bond_active(b):
				n += 1
		bl.text = "Bonds %d/%d active" % [n, LegionData.BONDS.size()])

func _hero_legion_rows(i: int, pv: VBoxContainer) -> void:
	var h: Dictionary = HeroesData.HEROES[i]
	var role: String = str(h.role)
	var t: int = GameState.hero_tier(i)
	var lr := UiKit.hbox(8)
	pv.add_child(lr)
	var tl := UiKit.label("", UiKit.XS, LegionData.TIER_COLORS[t])
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lr.add_child(tl)
	var pb := UiKit.button("", "secondary", UiKit.XS)
	pb.custom_minimum_size = Vector2(190, 56)
	lr.add_child(pb)
	pb.pressed.connect(func() -> void:
		if GameState.promote_hero(i):
			AudioManager.play_sfx("upgrade")
			_toast("%s is now %s!" % [str(h.name), LegionData.tier_name(GameState.hero_tier(i))], UiKit.GOLD)
			_tab_sig = ""
		else:
			AudioManager.play_sfx("error"))
	_add_updater(func() -> void:
		var tt: int = GameState.hero_tier(i)
		tl.text = "%s · %s%s" % [LegionData.tier_name(tt), str(LegionData.ROLE_BONUS[role].desc), ("  (x%s DPS)" % str(snappedf(GameState.promo_mult(i), 0.01))) if tt > 0 else ""]
		var why: String = GameState.promote_check(i)
		if tt >= LegionData.TIERS.size() - 1:
			pb.text = "Legend"
			pb.disabled = true
		elif why == "":
			pb.text = "Promote  %d souls" % int(LegionData.TIER_COST[tt + 1])
			pb.disabled = false
		else:
			pb.text = why
			pb.disabled = true)
	for r in 3:
		if t < int(LegionData.TALENT_ROW_TIER[r]):
			continue
		var tr := UiKit.hbox(8)
		pv.add_child(tr)
		var picks: Array = GameState.talent_picks(i)
		for c in 2:
			var tal: Dictionary = LegionData.talent(role, r, c)
			var chosen: bool = int(picks[r]) == c
			var tb := UiKit.button("%s: %s" % [str(tal.name), LegionData.describe_fx(tal.fx)], "primary" if chosen else "secondary", UiKit.XS)
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.custom_minimum_size.y = 56
			tb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tr.add_child(tb)
			tb.pressed.connect(func() -> void:
				GameState.set_talent(i, r, -1 if chosen else c)
				AudioManager.play_sfx("toggle")
				_tab_sig = "")

# ================================================================== REALM tab
var _realm_page: int = -1          # codex biome page (-1 = the current biome)
var _realm_section: String = "codex"
var _dungeon_pick: int = 0               # Chosen dungeon depth (0 = deepest open)

func _build_realm() -> void:
	var cur: int = WorldData.biome_index(GameState.stage)
	var page: int = cur if _realm_page < 0 else _realm_page
	var b: Dictionary = WorldData.BIOMES[page]
	# Journey summary
	var jv := _card("The Journey", "scroll", UiKit.GOLD)
	var tier: int = WorldData.realm_tier(GameState.best_stage)
	var seen: int = (GameState.v4.get("biomes_seen", []) as Array).size()
	# Past the Journey the best stage is shown without "of 500".
	var best_txt: String = ("Best stage %d of %d" % [GameState.best_stage, WorldData.JOURNEY_STAGES]) if GameState.best_stage <= WorldData.JOURNEY_STAGES else ("Best stage %d\u00a0· Journey complete" % GameState.best_stage)
	# A no-break space keeps each "·" on the line of the item before it, so no line starts with one.
	jv.add_child(UiKit.wrap_label("Biome %d of %d\u00a0· %s\n%s%s" % [cur + 1, WorldData.BIOMES.size(), str(WorldData.biome(GameState.stage).name), best_txt, (" (Realm %d)" % tier) if tier > 1 else ""], UiKit.SM, UiKit.TEXT))
	jv.add_child(UiKit.wrap_label("Biomes discovered %d/%d\u00a0· Codex %d/%d\u00a0· Bosses beaten %d/%d\u00a0· Lieutenants %d/%d" % [seen, WorldData.BIOMES.size(), GameState.codex_found(), WorldData.codex_order().size(), GameState.bosses_beaten(), WorldData.boss_count(), GameState.lieutenants_beaten(), WorldData.BIOMES.size()], UiKit.XS, UiKit.MUTED))
	var tabs := UiKit.hbox(8)
	jv.add_child(tabs)
	for sec in [["codex", "Codex"], ["modes", "Modes"], ["relics", "Relics"], ["stats", "Stats"]]:
		var tb := UiKit.button(str(sec[1]), "primary" if _realm_section == str(sec[0]) else "secondary", UiKit.SM)
		tb.custom_minimum_size = Vector2(136, UiKit.TOUCH)
		tb.pressed.connect(_press(func() -> void:
			_realm_section = str(sec[0])
			_tab_sig = ""
			_refresh_tab()))
		tabs.add_child(tb)
	if _realm_section == "stats":
		_build_realm_stats()
		return
	if _realm_section == "modes":
		_build_realm_modes()
		return
	if _realm_section == "relics":
		_build_realm_relics()
		return
	# Biome page selector
	var known: bool = GameState.biome_seen(str(b.id)) or page <= cur or page == 0
	var bv := _card(str(b.name) if known else "Unknown land", "door", b.get("accent", UiKit.GOLD))
	var nav := UiKit.hbox(8)
	bv.add_child(nav)
	var prev := UiKit.button("<", "secondary", UiKit.SM)
	prev.custom_minimum_size = Vector2(88, UiKit.TOUCH)
	prev.disabled = page <= 0
	prev.pressed.connect(_press(func() -> void:
		_realm_page = maxi(0, page - 1)
		_refresh_tab()))
	nav.add_child(prev)
	var pl := UiKit.label("Biome %d / %d" % [page + 1, WorldData.BIOMES.size()], UiKit.SM, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(pl)
	var nxt := UiKit.button(">", "secondary", UiKit.SM)
	nxt.custom_minimum_size = Vector2(88, UiKit.TOUCH)
	nxt.disabled = page >= WorldData.BIOMES.size() - 1
	nxt.pressed.connect(_press(func() -> void:
		_realm_page = mini(WorldData.BIOMES.size() - 1, page + 1)
		_refresh_tab()))
	nav.add_child(nxt)
	if not known:
		bv.add_child(UiKit.wrap_label("Reach stage %d to discover this biome." % (page * WorldData.BIOME_LEN + 1), UiKit.SM, UiKit.MUTED))
		return
	var rl: Dictionary = WorldData.RULES.get(str(b.rule), {})
	bv.add_child(UiKit.wrap_label(str(b.intro), UiKit.SM, UiKit.TEXT))
	bv.add_child(UiKit.wrap_label("Rule: %s. %s" % [str(rl.get("name", "")), str(rl.get("desc", ""))], UiKit.XS, UiKit.GOLD))
	bv.add_child(UiKit.wrap_label("Stages %d-%d · Lieutenant at stage %d · Boss at stage %d" % [page * 20 + 1, page * 20 + 20, page * 20 + 10, page * 20 + 20], UiKit.XS, UiKit.MUTED))
	# Boss record
	var bd: Dictionary = b.boss
	var bk: int = GameState.boss_kills(str(bd.name))
	var boss_p := _card("Boss: %s, %s" % [str(bd.name), str(bd.title)], "crown", UiKit.DANGER)
	boss_p.add_child(_codex_sprite_row(str(bd.art), bk > 0, "Beaten %d time%s" % [bk, "" if bk == 1 else "s"] if bk > 0 else "Not yet beaten"))
	var mnames: PackedStringArray = []
	var ph_i: int = 0
	for ph in bd.phases:
		ph_i += 1
		var nm: PackedStringArray = []
		for m in ph:
			nm.append(str(WorldData.MECHANICS[m].name))
		mnames.append("P%d: %s" % [ph_i, ", ".join(nm) if not nm.is_empty() else "plain"])
	boss_p.add_child(UiKit.wrap_label("  ·  ".join(mnames), UiKit.XS, UiKit.MUTED))
	boss_p.add_child(UiKit.wrap_label(str(bd.lore) if bk > 0 else "Defeat this boss to read its lore.", UiKit.XS, UiKit.TEXT if bk > 0 else UiKit.FAINT))
	# The biome's lieutenant (stage 10), counted per biome
	var lkc: int = GameState.lieutenant_kills(str(b.id))
	var lt_p := UiKit.panel(UiKit.PANEL if lkc > 0 else UiKit.PANEL_LO, UiKit.BORDER, UiKit.S2)
	_content.add_child(lt_p)
	var ltv := UiKit.vbox(4)
	lt_p.add_child(ltv)
	ltv.add_child(_codex_sprite_row(str(b.lt), lkc > 0, ("Lieutenant · defeated %s" % GameState.format_num(float(lkc))) if lkc > 0 else "Lieutenant · stage 10 of this biome", ("%s, %s" % [str(WorldData.species(str(b.lt)).name), str(b.lt_title)]) if lkc > 0 else "Lieutenant ???"))
	# Species of this biome
	_section("Bestiary")
	var shown: Array = []
	for mid in (b.roster as Array) + [str(b.lt)]:
		if shown.has(str(mid)):
			continue
		shown.append(str(mid))
		_codex_entry(str(mid))

## Realm > Modes: Tower, Boss Rush, the weekly event and companion expeditions.
const RELIC_FX_NAMES := {"dps": "hero DPS", "tap": "tap damage", "gold": "gold", "offline": "offline gold", "btime": "boss time",
	"crit": "crit chance", "boss": "boss damage", "elite": "elite damage", "exec": "execute", "ward": "ward damage", "weak": "weak-point damage",
	"tough": "toughness", "pierce": "pierce", "cdr": "skill cooldowns", "soul": "Soulstone chance", "ess": "Essence"}

static func relic_fx_text(fx: Dictionary, lv: int) -> String:
	var parts: Array = []
	for k in fx.keys():
		parts.append("+%s%% %s" % [str(snappedf(float(fx[k]) * maxi(1, lv) * 100.0, 0.1)), str(RELIC_FX_NAMES.get(k, k))])
	return ", ".join(parts)

func _build_realm_relics() -> void:
	var cv := _card("Astral Constellations  ·  %d Soulstones" % GameState.soulstones(), "star", UiKit.ESSENCE)
	cv.add_child(UiKit.wrap_label("Spend Soulstones to attune the six eternal Constellations. Ranks have no cap and persist across every Ascension and Transcendence.", UiKit.XS, UiKit.MUTED))
	for c in MetaData.CONSTELLATIONS:
		var cid: String = str(c.id)
		var crk: int = GameState.constellation_rank(cid)
		var ccost: int = GameState.constellation_cost(cid)
		var crow := UiKit.hbox(8)
		cv.add_child(crow)
		crow.add_child(Icon.make("star", UiKit.GOLD if crk > 0 else UiKit.MUTED, 28))
		var cvb := UiKit.vbox(2)
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		crow.add_child(cvb)
		var ctitle := UiKit.label("%s  ·  Lv %d" % [str(c.name), crk], UiKit.SM, UiKit.TEXT)
		ctitle.clip_text = true
		cvb.add_child(ctitle)
		var cdesc := UiKit.label("%s (%s)" % [str(c.desc), relic_fx_text(c.fx, crk) if crk > 0 else "+0%"], UiKit.XS, UiKit.ESSENCE if crk > 0 else UiKit.MUTED)
		cdesc.clip_text = true
		cvb.add_child(cdesc)
		var cbtn := UiKit.button("Attune (%d)" % ccost, "primary" if GameState.soulstones() >= ccost else "secondary", UiKit.XS, 64)
		cbtn.custom_minimum_size.x = 160
		cbtn.disabled = GameState.soulstones() < ccost
		cbtn.pressed.connect(_press(func() -> void:
			if GameState.upgrade_constellation(cid):
				_toast("%s attuned to Rank %d!" % [str(c.name), GameState.constellation_rank(cid)], UiKit.GOLD)
				_tab_sig = "", "upgrade"))
		crow.add_child(cbtn)
	var rl: Dictionary = GameState.v4.get("relics", {})
	var hv := _card("Relics  %d/%d" % [rl.size(), MetaData.RELICS.size()], "gem", UiKit.MARKS)
	hv.add_child(UiKit.wrap_label("Relics drop on first clears of every 10th Tower floor, full Boss Rush clears and 1 in 4 dungeon clears at depth 3+. A duplicate raises a relic one level (max %d). Bonuses stack and are kept forever." % MetaData.RELIC_MAX, UiKit.XS, UiKit.MUTED))
	for r in MetaData.RELICS:
		var lv: int = GameState.relic_level(str(r.id))
		var p := UiKit.panel(UiKit.PANEL, UiKit.BORDER, UiKit.S2)
		_content.add_child(p)
		var row := UiKit.hbox(10)
		p.add_child(row)
		row.add_child(Icon.make("gem", UiKit.MARKS if lv > 0 else UiKit.MUTED, 34))
		var v := UiKit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		if lv > 0:
			v.add_child(UiKit.label("%s  Lv %d/%d" % [str(r.name), lv, MetaData.RELIC_MAX], UiKit.SM, UiKit.TEXT))
			var fl := UiKit.label(relic_fx_text(r.fx, lv), UiKit.XS, UiKit.ESSENCE)
			fl.clip_text = true
			v.add_child(fl)
			var ll := UiKit.label(str(r.lore), UiKit.XS, UiKit.MUTED)
			ll.clip_text = true
			v.add_child(ll)
		else:
			v.add_child(UiKit.label("Undiscovered relic", UiKit.SM, UiKit.MUTED))
			v.add_child(UiKit.label(relic_fx_text(r.fx, 1) + " per level", UiKit.XS, UiKit.MUTED))

func _build_realm_modes() -> void:
	# --- Tower
	var tv := _card("The Tower", "crown", UiKit.GOLD)
	var tb: int = GameState.tower_best()
	var nf: int = tb + 1
	var tbi: Dictionary = ModesData.tower_biome(nf)
	var trl: Dictionary = WorldData.RULES.get(str(tbi.rule), {})
	tv.add_child(UiKit.wrap_label("Climb floor after floor. Each floor is a guardian from one of the 35 biomes, and that biome's rule is the floor's twist. Every 5th floor is a biome boss. A new floor opens every 10 Journey stages.", UiKit.SM))
	tv.add_child(UiKit.wrap_label("Best floor %d · Open floors %d of %d" % [tb, GameState.tower_open(), ModesData.MAX_FLOOR], UiKit.SM, UiKit.TEXT))
	if nf <= ModesData.MAX_FLOOR:
		var nr: Dictionary = ModesData.tower_reward(nf)
		tv.add_child(UiKit.wrap_label("Next: floor %d, %s%s · %s · pays %d Essence%s%s" % [nf, str(tbi.name), " (boss)" if ModesData.tower_is_boss_floor(nf) else "", str(trl.get("name", "")), int(nr.essence), (", %d Soulstone" % int(nr.souls)) if int(nr.souls) > 0 else "", (", %d gems" % int(nr.gems)) if int(nr.gems) > 0 else ""], UiKit.XS, UiKit.MUTED))
	var tbtn := UiKit.button("", "primary")
	tbtn.pressed.connect(_press(func() -> void:
		if GameState.enter_tower():
			_select_tab("fight")
			_arena.banner("The Tower", UiKit.GOLD, "Floor %d" % GameState.trial_floor), "boss"))
	tv.add_child(tbtn)
	_add_updater(func() -> void:
		tbtn.disabled = not GameState.can_enter_tower()
		if GameState.dungeon_active:
			tbtn.text = "Busy (leave the current run first)"
		elif GameState.in_boss:
			tbtn.text = "After this boss fight"
		elif GameState.tower_best() >= GameState.tower_open():
			tbtn.text = "Next floor opens at stage %d" % ((GameState.tower_best() + 1) * ModesData.STAGE_PER_FLOOR)
		else:
			tbtn.text = "Climb from floor %d" % (GameState.tower_best() + 1))
	# --- Boss Rush
	var rv := _card("Boss Rush", "skull", UiKit.DANGER)
	var beaten: Array = GameState.rush_beaten()
	rv.add_child(UiKit.wrap_label("Face %d biome bosses you have beaten, back to back, scaled to your current run. Each one beaten gives a Soulstone, and a full clear gives one more. One run a day." % ModesData.RUSH_LEN, UiKit.SM))
	if beaten.size() < ModesData.RUSH_MIN_BOSSES:
		rv.add_child(UiKit.wrap_label("Beat %d different biome bosses to open the Rush (%d so far)." % [ModesData.RUSH_MIN_BOSSES, beaten.size()], UiKit.XS, UiKit.MUTED))
	else:
		var names: PackedStringArray = []
		for bi in GameState.rush_lineup():
			names.append(str((WorldData.BIOMES[int(bi)].boss as Dictionary).name))
		rv.add_child(UiKit.wrap_label("Today: " + ", ".join(names), UiKit.XS, UiKit.MUTED))
	var ru: Dictionary = GameState.v4.get("rush", {})
	rv.add_child(UiKit.wrap_label("Best %d/%d · Full clears %d" % [int(ru.get("best", 0)), ModesData.RUSH_LEN, int(ru.get("clears", 0))], UiKit.XS, UiKit.TEXT))
	var rbtn := UiKit.button("", "primary")
	rbtn.pressed.connect(_press(func() -> void:
		if GameState.enter_rush():
			_select_tab("fight")
			_arena.banner("Boss Rush", UiKit.DANGER, "Boss 1 of %d" % ModesData.RUSH_LEN), "boss"))
	rv.add_child(rbtn)
	_add_updater(func() -> void:
		rbtn.disabled = not GameState.can_enter_rush()
		if GameState.rush_beaten().size() < ModesData.RUSH_MIN_BOSSES:
			rbtn.text = "Locked"
		elif GameState.dungeon_active or GameState.in_boss:
			rbtn.text = "Busy"
		elif GameState.rush_runs_left() <= 0:
			rbtn.text = "Next run tomorrow"
		else:
			rbtn.text = "Start the Rush")
	# --- Weekly event
	var ev: Dictionary = GameState.current_event()
	var evv := _card("This week: %s" % str(ev.name), "star", UiKit.MARKS)
	evv.add_child(UiKit.wrap_label("%s Applies inside the Tower and Boss Rush. Points: Tower floor +1, Rush boss +1, dungeon clear +2. Rewards are Soulstones and the %s title." % [str(ev.desc), str(CosmeticsData.get_item(str(ev.title)).get("name", ""))], UiKit.SM))
	var pts: int = GameState.event_points()
	var left_d: int = 7 - posmod(GameState.day_index(), 7)
	var nxt_ev: Dictionary = ModesData.event_for_week(ModesData.week_of(GameState.day_index()) + 1)
	evv.add_child(UiKit.wrap_label("%d points · next week: %s (in %d day%s)" % [pts, str(nxt_ev.name), left_d, "" if left_d == 1 else "s"], UiKit.SM, UiKit.TEXT))
	for i in ModesData.EVENT_MILESTONES.size():
		var m: Dictionary = ModesData.EVENT_MILESTONES[i]
		var row := UiKit.hbox(8)
		evv.add_child(row)
		var what: String = ("%d Soulstone%s" % [int(m.souls), "" if int(m.souls) == 1 else "s"]) if int(m.get("souls", 0)) > 0 else "Title: %s" % str(CosmeticsData.get_item(str(ev.title)).get("name", ""))
		var ml := UiKit.label("%d pts · %s" % [int(m.pts), what], UiKit.SM, UiKit.TEXT)
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(ml)
		var claimed: bool = ((GameState.v4.get("event", {}) as Dictionary).get("claimed", []) as Array).has(i)
		var cb := UiKit.button("Claimed" if claimed else "Claim", "primary", UiKit.SM)
		cb.custom_minimum_size = Vector2(150, UiKit.TOUCH)
		cb.disabled = not GameState.event_milestone_ready(i)
		var idx: int = i
		cb.pressed.connect(_press(func() -> void:
			if GameState.claim_event_milestone(idx):
				_tab_sig = ""
				_refresh_tab(), "claim"))
		row.add_child(cb)
	# --- Expeditions
	var xv := _card("Companion expeditions", "door", UiKit.ESSENCE)
	xv.add_child(UiKit.wrap_label("Send heroes' banners out on routes for Essence; the 12-hour routes also bring back a Soulstone (two if a Gold-tier hero went). Your heroes keep fighting at your side while their retinue travels. %d routes at a time." % ModesData.EXPEDITION_SLOTS, UiKit.SM))
	var ex: Array = GameState.expeditions()
	for i in ex.size():
		var e: Dictionary = ex[i]
		var r: Dictionary = ModesData.route_by_id(str(e.route))
		var row2 := UiKit.hbox(8)
		xv.add_child(row2)
		var el := UiKit.wrap_label("", UiKit.SM, UiKit.TEXT)
		el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(el)
		var hn: PackedStringArray = []
		for h in e.heroes:
			hn.append(str(HeroesData.HEROES[int(h)].name))
		var xb := UiKit.button("Claim", "primary", UiKit.SM)
		xb.custom_minimum_size = Vector2(150, UiKit.TOUCH)
		var xi: int = i
		xb.pressed.connect(_press(func() -> void:
			if not GameState.claim_expedition(xi).is_empty():
				_tab_sig = ""
				_refresh_tab(), "claim"))
		row2.add_child(xb)
		var ee: Dictionary = e
		var rname: String = str(r.name)
		var hs: String = ", ".join(hn)
		_add_updater(func() -> void:
			var left: int = GameState.expedition_left(ee)
			el.text = "%s (%s): %s" % [rname, hs, "home!" if left <= 0 else GameState.format_duration(float(left)) + " left"]
			xb.disabled = left > 0)
	if ex.size() < ModesData.EXPEDITION_SLOTS:
		var cand: int = GameState.expedition_candidates().size()
		for r in ModesData.ROUTES:
			if not ModesData.route_open(r, GameState.best_stage):
				continue
			var out_already: bool = false
			for e in ex:
				if str(e.route) == str(r.id):
					out_already = true
			if out_already:
				continue
			var row3 := UiKit.hbox(8)
			xv.add_child(row3)
			var rw: Dictionary = ModesData.route_reward(r, maxi(GameState.run_best, GameState.best_stage), 0, 0)
			var rl := UiKit.wrap_label("%s · %dh · %d hero%s · ~%d Essence%s" % [str(r.name), int(r.hours), int(r.heroes), "" if int(r.heroes) == 1 else "es", int(rw.essence), " + Soulstone" if int(r.souls) > 0 else ""], UiKit.SM, UiKit.TEXT)
			rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row3.add_child(rl)
			var sb := UiKit.button("Send", "secondary", UiKit.SM)
			sb.custom_minimum_size = Vector2(150, UiKit.TOUCH)
			sb.disabled = not GameState.can_send_expedition(str(r.id))
			var rid: String = str(r.id)
			sb.pressed.connect(_press(func() -> void:
				if GameState.send_expedition(rid):
					_tab_sig = ""
					_refresh_tab()))
			row3.add_child(sb)
		if cand == 0:
			xv.add_child(UiKit.wrap_label("Every hero you own is already out.", UiKit.XS, UiKit.MUTED))
	xv.add_child(UiKit.wrap_label("Expeditions finished: %d" % int(GameState.v4.get("exp_done", 0)), UiKit.XS, UiKit.MUTED))

func _codex_entry(mid: String) -> void:
	var sp: Dictionary = WorldData.species(mid)
	var k: int = GameState.codex_kills(mid)
	var p := UiKit.panel(UiKit.PANEL if k > 0 else UiKit.PANEL_LO, UiKit.BORDER, UiKit.S2)
	_content.add_child(p)
	var v := UiKit.vbox(4)
	p.add_child(v)
	var title: String = (str(sp.name) + ("  (variant)" if bool(sp.get("variant", false)) else "")) if k > 0 else "???"
	v.add_child(_codex_sprite_row(mid, k > 0, "%s · %s defeated" % [str(sp.family), GameState.format_num(float(k))] if k > 0 else "Not yet met", title))
	if k > 0:
		v.add_child(UiKit.wrap_label(str(sp.lore), UiKit.XS, UiKit.TEXT))
		v.add_child(UiKit.wrap_label(str(sp.deep) if k >= 100 else "Defeat 100 to learn more (%d/100)." % k, UiKit.XS, UiKit.MUTED if k >= 100 else UiKit.FAINT))

## A row with the monster's idle frame at a whole-number scale (black silhouette until met).
func _codex_sprite_row(mid: String, met: bool, sub: String, title: String = "") -> Control:
	var row := UiKit.hbox(12)
	var art: Dictionary = GothicArt.MONSTERS.get(mid, GothicArt.MONSTERS["dungeon"])
	var tr := TextureRect.new()
	tr.texture = load(str(art.anims.idle.frames[0]))
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var fw: float = float(art.size[0])
	var fh: float = float(art.size[1])
	var sc: int = maxi(1, mini(floori(120.0 / fw), floori(96.0 / fh)))
	tr.custom_minimum_size = Vector2(120, maxf(48.0, fh * sc))
	tr.size = tr.custom_minimum_size
	tr.modulate = Color.WHITE if met else Color(0, 0, 0, 0.85)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tr)
	var v := UiKit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	if title != "":
		v.add_child(UiKit.label(title, UiKit.MD, UiKit.TEXT if met else UiKit.MUTED))
	v.add_child(UiKit.wrap_label(sub, UiKit.XS, UiKit.MUTED))
	return row

func _build_realm_stats() -> void:
	var sv := _card("Stats", "trophy", UiKit.GOLD)
	var st: Dictionary = GameState.stats
	var rows: Array = [
		["Best stage", str(GameState.best_stage)], ["Ascensions", str(GameState.ascensions)],
		["Foes defeated", GameState.format_num(float(st.get("kills", 0)))], ["Bosses defeated", GameState.format_num(float(st.get("bosses", 0)))],
		["Elites defeated", GameState.format_num(float(GameState.v4.get("elite_kills", 0)))], ["Weak-point hits", GameState.format_num(float(GameState.v4.get("weak_hits", 0)))],
		["Wards broken", GameState.format_num(float(GameState.v4.get("shield_breaks", 0)))], ["Heavy blows blocked", GameState.format_num(float(GameState.v4.get("interrupts", 0)))],
		["Taps", GameState.format_num(float(st.get("taps", 0)))], ["Critical taps", GameState.format_num(float(st.get("crits", 0)))],
		["Lifetime gold", GameState.format_num(float(st.get("lifetime_gold", 0.0)))], ["Dungeons cleared", str(st.get("dungeons_cleared", 0))],
		["Items salvaged", str(st.get("items_salvaged", 0))], ["Summons", str(st.get("summons", 0))],
		["Codex", "%d / %d" % [GameState.codex_found(), WorldData.codex_order().size()]], ["Play time", GameState.format_duration(GameState.play_seconds)],
	]
	for r in rows:
		var h := UiKit.hbox(8)
		var l := UiKit.label(str(r[0]), UiKit.SM, UiKit.MUTED)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(UiKit.label(str(r[1]), UiKit.SM, UiKit.TEXT, HORIZONTAL_ALIGNMENT_RIGHT))
		sv.add_child(h)

# ================================================================== SKILLS tab
func _build_skills() -> void:
	var hv := _card("", "", UiKit.GOLD)
	var hl := UiKit.label("", UiKit.LG, UiKit.ESSENCE)
	hv.add_child(hl)
	hv.add_child(UiKit.wrap_label("Earn 1 Skill Point for every 10 new best stages (once each) and from achievements. Active skills appear on the battle screen.", UiKit.XS))
	_add_updater(func() -> void: hl.text = "Skill Points: %d" % GameState.skill_points)
	_build_loadout_card()
	for kind in ["active", "passive"]:
		_section("Active skills" if kind == "active" else "Passive skills")
		var locked_shown: bool = false
		for s in SkillsData.SKILLS:
			if str(s.kind) != kind:
				continue
			var sid: String = str(s.id)
			var unlocked: bool = GameState.skill_unlocked(sid)
			if not unlocked:
				if locked_shown:
					continue
				locked_shown = true
			_skill_row(s, unlocked)

var _loadout_slot: int = 3
func _build_loadout_card() -> void:
	var lv := _card("Battle loadout", "bolt", UiKit.ESSENCE)
	lv.add_child(UiKit.wrap_label("Four actives sit on the battle screen. Pick a slot, then tap Equip on any learned active.", UiKit.XS))
	var row := UiKit.hbox(8)
	lv.add_child(row)
	var lo: Array = GameState.loadout()
	for k in SkillsData.LOADOUT_SIZE:
		var sid: String = str(lo[k]) if k < lo.size() else ""
		var sk: Dictionary = SkillsData.get_skill(sid)
		var b := UiKit.button(str(sk.get("name", "-")).split(" ")[0], "primary" if k == _loadout_slot else "secondary", UiKit.XS)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 56
		b.clip_text = true
		row.add_child(b)
		b.pressed.connect(func() -> void:
			_loadout_slot = k
			AudioManager.play_sfx("toggle")
			_tab_sig = "")
	var cv := UiKit.wrap_label("", UiKit.XS, UiKit.MUTED)
	lv.add_child(cv)
	var parts: PackedStringArray = []
	for c in SkillsData.COMBOS:
		parts.append("%s (%s + %s): %s" % [str(c.name), str(SkillsData.get_skill(str(c.a)).name), str(SkillsData.get_skill(str(c.b)).name), str(c.desc)])
	cv.text = "Combos (cast both within %d s):\n%s" % [int(SkillsData.COMBO_WINDOW), "\n".join(parts)]

func _skill_row(s: Dictionary, unlocked: bool) -> void:
	var sid: String = str(s.id)
	var p := UiKit.panel(UiKit.PANEL if unlocked else UiKit.PANEL_LO, UiKit.BORDER, UiKit.S2)
	_content.add_child(p)
	var row := UiKit.hbox(12)
	p.add_child(row)
	row.add_child(Icon.make("bolt" if str(s.kind) == "active" else "up", UiKit.ESSENCE if unlocked else UiKit.FAINT, 40))
	var v := UiKit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var nl := UiKit.label(str(s.name), UiKit.MD, UiKit.TEXT if unlocked else UiKit.MUTED)
	v.add_child(nl)
	var dl := UiKit.wrap_label("", UiKit.XS, UiKit.MUTED)
	v.add_child(dl)
	if not unlocked:
		dl.text = "Unlocks at best stage %d." % int(s.unlock_stage)
		return
	if str(s.kind) == "active":
		var eq := UiKit.button("", "secondary", UiKit.XS)
		eq.custom_minimum_size = Vector2(150, 48)
		eq.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(eq)   # under the description, so Large text never widens the row
		eq.pressed.connect(func() -> void:
			if GameState.skill_level(sid) > 0 and GameState.set_loadout_slot(_loadout_slot, sid):
				AudioManager.play_sfx("toggle")
				_tab_sig = ""
			else:
				AudioManager.play_sfx("error"))
		_add_updater(func() -> void:
			var on: bool = GameState.loadout().has(sid)
			eq.text = "Equipped" if on else "Equip"
			eq.disabled = on or GameState.skill_level(sid) <= 0)
	var btn := UiKit.button("", "primary", UiKit.SM)
	btn.custom_minimum_size.x = 170
	row.add_child(btn)
	btn.pressed.connect(func() -> void:
		if GameState.upgrade_skill(sid):
			AudioManager.play_sfx("upgrade")
		else:
			AudioManager.play_sfx("error")
		_on_tick())
	_add_updater(func() -> void:
		var lvl: int = GameState.skill_level(sid)
		var mx: int = int(s.max_level)
		nl.text = "%s  %d/%d" % [str(s.name), lvl, mx]
		var extra: String = ("  Cooldown %ds." % int(s.cooldown)) if str(s.kind) == "active" else ""
		dl.text = SkillsData.describe(sid, maxi(lvl, 1)) + extra
		if lvl >= mx:
			btn.text = "Maxed"
			btn.disabled = true
		else:
			var c: int = SkillsData.upgrade_cost(sid, lvl)
			btn.text = ("Learn  %d SP" if lvl == 0 else "Upgrade  %d SP") % c
			btn.disabled = GameState.skill_points < c)

# ================================================================== GEAR tab
func _build_gear() -> void:
	var hv := _card("", "", UiKit.GOLD)
	var hr := UiKit.hbox(10)
	hv.add_child(hr)
	hr.add_child(Icon.make("essence", UiKit.ESSENCE, 32))
	var el := UiKit.label("", UiKit.LG, UiKit.ESSENCE)
	el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(el)
	var bonus := UiKit.wrap_label("", UiKit.XS)
	hv.add_child(bonus)
	_add_updater(func() -> void:
		el.text = "%s Essence" % GameState.format_num(float(GameState.essence))
		bonus.text = "Gear bonuses: +%d%% DPS, +%d%% tap, +%d%% gold, +%d%% crit, %d%% toughness. Tap a slot to upgrade it with Essence." % [roundi(GearData.stat_total(GameState.equipped, "dps_pct") * 100.0), roundi(GearData.stat_total(GameState.equipped, "tap_pct") * 100.0), roundi(GearData.stat_total(GameState.equipped, "gold_pct") * 100.0), roundi(GearData.stat_total(GameState.equipped, "crit_chance") * 100.0), roundi(GearData.stat_total(GameState.equipped, "toughness") * 100.0)])
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_content.add_child(grid)
	for slot in GearData.SLOTS:
		grid.add_child(_slot_card(slot))
	_build_gear_sets()
	# Summon
	var sv := _card("Summon gear", "gem", UiKit.GEM)
	var sl := UiKit.wrap_label("", UiKit.XS)
	sv.add_child(sl)
	var srow := UiKit.hbox(10)
	sv.add_child(srow)
	var sarr: Array = _cost_button("gem", UiKit.ACCENT_DARK, "Summon  %d" % int(Balance.num("summon", "gem_cost", 100)), "primary", 260)
	var sbtn: Button = sarr[0]
	sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sbtn.pressed.connect(func() -> void:
		var it: Dictionary = GameState.summon()
		if it.is_empty():
			AudioManager.play_sfx("error")
		_tab_sig = ""
		_on_tick())
	srow.add_child(sbtn)
	var odds := UiKit.button("Odds", "secondary", UiKit.SM)
	odds.custom_minimum_size.x = 120
	odds.pressed.connect(func() -> void:
		AudioManager.play_sfx("open")
		_queue_modal("Summon odds", GearData.odds_text() + "\n\nAn Epic-or-better item is guaranteed at least once every %d summons." % GameState.SUMMON_PITY, [{"text": "Close", "kind": "secondary"}]))
	srow.add_child(odds)
	_add_updater(func() -> void:
		sl.text = "A random item for any slot. Epic or better guaranteed within %d more summons." % (GameState.SUMMON_PITY - GameState.summons_since_epic)
		_set_cost_state(sbtn, sarr[1], GameState.gems >= int(Balance.num("summon", "gem_cost", 100))))
	# Inventory
	_section("Bag (%d/%d)" % [GameState.inventory.size(), GameState.INVENTORY_CAP])
	if GameState.inventory.is_empty():
		_content.add_child(UiKit.wrap_label("Bosses, dungeons and summons drop gear. New items appear here.", UiKit.SM))
		return
	var bulk := UiKit.button("Salvage all Common & Uncommon", "secondary", UiKit.SM)
	bulk.pressed.connect(func() -> void:
		var g: int = GameState.salvage_below("rare")
		if g > 0:
			AudioManager.play_sfx("salvage")
			_toast("Salvaged for %d Essence" % g, UiKit.ESSENCE)
		_tab_sig = ""
		_on_tick())
	_content.add_child(bulk)
	var order: Array = range(GameState.inventory.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var ia: Dictionary = GameState.inventory[a]
		var ib: Dictionary = GameState.inventory[b]
		var ra: int = GearData.rarity_index(str(ia.rarity))
		var rb: int = GearData.rarity_index(str(ib.rarity))
		if ra != rb:
			return ra > rb
		return GearData.score(ia) > GearData.score(ib))
	for idx in order:
		_inventory_row(GameState.inventory[idx])

## Item sets (a readable list, one row per set) and the boss-loot collection.
func _build_gear_sets() -> void:
	var counts: Dictionary = GearData.set_counts(GameState.equipped)
	var sv := _card("Sets & boss loot", "crown", UiKit.GOLD)
	var any: bool = false
	for sd in GearData.SETS:
		var n: int = int(counts.get(str(sd.id), 0))
		if n <= 0:
			continue
		any = true
		var col: Color = sd.color if n >= 2 else UiKit.MUTED
		sv.add_child(UiKit.label("%s  %d/4" % [str(sd.name), n], UiKit.SM, col))
		sv.add_child(UiKit.wrap_label(("[on] " if n >= 2 else "[off] ") + "2: " + GearData.fx_text(sd.two), UiKit.XS, UiKit.TEXT if n >= 2 else UiKit.FAINT))
		sv.add_child(UiKit.wrap_label(("[on] " if n >= 4 else "[off] ") + "4: " + GearData.fx_text(sd.four), UiKit.XS, UiKit.TEXT if n >= 4 else UiKit.FAINT))
	if not any:
		sv.add_child(UiKit.wrap_label("Lieutenants and biome bosses drop pieces of their region's set. Wear 2 or 4 pieces of one set for its bonuses.", UiKit.XS, UiKit.MUTED))
	sv.add_child(UiKit.wrap_label("Boss loot found: %d / %d. Each biome boss drops its own named item on the first kill." % [GameState.boss_loot_found(), GearData.BOSS_LOOT.size()], UiKit.XS, UiKit.GOLD))
	var row := UiKit.hbox(10)
	sv.add_child(row)
	for pair in [["sets", "All sets"], ["loot", "Boss loot"]]:
		var key: String = pair[0]
		var tb := UiKit.button(("Hide " if _gear_panel == key else "") + str(pair[1]), "primary" if _gear_panel == key else "secondary", UiKit.SM)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func() -> void:
			AudioManager.play_sfx("open")
			_gear_panel = "" if _gear_panel == key else key
			_tab_sig = ""
			_on_tick())
		row.add_child(tb)
	# The lists open inline (the tab scrolls; a pop-up would not fit 25 entries).
	if _gear_panel != "":
		for line in (_sets_text() if _gear_panel == "sets" else _boss_loot_text()).split("\n"):
			if line == "":
				continue
			var head: bool = not line.begins_with("  ") and not line.begins_with("2 pieces") and not line.begins_with("4 pieces") and not line.begins_with("From ")
			sv.add_child(UiKit.wrap_label(line.strip_edges(), UiKit.SM if head and _gear_panel == "sets" else UiKit.XS, UiKit.GOLD if head and not line.begins_with("???") else (UiKit.FAINT if line.begins_with("???") else UiKit.TEXT)))

var _gear_panel: String = ""   # "", "sets" or "loot" (inline list in the Gear tab)

func _sets_text() -> String:
	var parts: PackedStringArray = []
	for sd in GearData.SETS:
		var b0: Dictionary = WorldData.BIOMES[int(sd.biomes[0])]
		var b1: Dictionary = WorldData.BIOMES[int(sd.biomes[1])]
		parts.append("%s\nFrom %s to %s\n%s" % [str(sd.name), str(b0.name), str(b1.name), GearData.set_bonus_text(sd)])
	return "\n\n".join(parts)

func _boss_loot_text() -> String:
	var found: Array = GameState.v4.get("boss_loot", [])
	var parts: PackedStringArray = []
	for ld in GearData.BOSS_LOOT:
		var b: Dictionary = WorldData.biome_by_id(str(ld.biome))
		if found.has(str(ld.id)):
			parts.append("%s (%s)\n  %s" % [str(ld.name), str(b.boss.name), GearData.fx_text(ld.fx)])
		else:
			parts.append("??? (%s, %s)" % [str(b.boss.name), str(b.name)])
	return "\n".join(parts)

func _slot_card(slot: String) -> Control:
	var it: Variant = GameState.equipped.get(slot)
	var has: bool = it is Dictionary
	var col: Color = UiKit.rarity_color(str(it.rarity)) if has else UiKit.BORDER
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 132)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, UiKit.box(UiKit.PANEL if st != "pressed" else UiKit.PANEL_HI, col, 14, 3, 8))
	var v := UiKit.vbox(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(v)
	var ic: Control = Icon.make(str(SLOT_ICONS[slot]), col if has else UiKit.FAINT, 38)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l1 := UiKit.label(("Lv %d" % int(it.level)) if has else str(GearData.SLOT_LABELS[slot]), UiKit.XS, UiKit.TEXT if has else UiKit.FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l1)
	var l2 := UiKit.label(GearData.main_text(it) if has else "Empty", UiKit.XS, col if has else UiKit.FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l2.clip_text = true
	v.add_child(l2)
	if has:
		var up := UiKit.badge("+", UiKit.GOOD)
		up.position = Vector2(8, 6)
		b.add_child(up)
		_add_updater(func() -> void:
			var cur: Variant = GameState.equipped.get(slot)
			up.visible = cur is Dictionary and GearData.can_upgrade(cur) and GameState.essence >= GearData.upgrade_cost(cur))
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("open")
		if has:
			_show_item_modal(slot))
	return b

func _show_item_modal(slot: String) -> void:
	var it: Variant = GameState.equipped.get(slot)
	if not (it is Dictionary):
		return
	var item: Dictionary = it
	var body: String = "%s %s\n%s" % [str(item.rarity).capitalize(), str(GearData.SLOT_LABELS[slot]), GearData.main_text(item)]
	var bt: String = GearData.bonus_text(item)
	if bt != "":
		body += "\n" + bt
	var tag: String = GearData.tag_text(item)
	if tag != "":
		body += "\n" + tag
	var sd: Dictionary = GearData.set_def(str(item.get("set", "")))
	if not sd.is_empty():
		body += "\n" + GearData.set_bonus_text(sd)
	body += "\nLevel %d / %d" % [int(item.level), GearData.max_level(str(item.rarity))]
	var buttons: Array = [{"text": "Close", "kind": "secondary"}]
	if GearData.can_reforge(item):
		var rc: int = GearData.reforge_cost(item)
		buttons.append({"text": "Reforge bonus (%d Essence)" % rc, "kind": "secondary", "disabled": GameState.essence < rc, "keep_open": true, "cb": func() -> void:
			if GameState.reforge_gear(slot):
				AudioManager.play_sfx("upgrade")
				_toast("Reforged: %s" % GearData.bonus_text(item), UiKit.ESSENCE)
			_close_modal()
			_show_item_modal(slot)})
	if GearData.can_upgrade(item):
		var cost: int = GearData.upgrade_cost(item)
		buttons.append({"text": "Upgrade (%d Essence)" % cost, "kind": "primary", "disabled": GameState.essence < cost, "keep_open": true, "cb": func() -> void:
			if GameState.upgrade_gear(slot):
				AudioManager.play_sfx("upgrade")
				_toast("%s upgraded to Lv %d" % [str(item.name), int(item.level)], UiKit.ESSENCE)
			_close_modal()
			_show_item_modal(slot)})
	else:
		body += "\nFully upgraded."
	buttons.insert(1, {"text": "Unequip", "kind": "secondary", "cb": func() -> void:
		if not GameState.unequip(slot):
			_toast("Bag is full.", UiKit.MUTED)})
	_show_modal_now(str(item.name), body, buttons)

func _inventory_row(item: Dictionary) -> void:
	var col: Color = UiKit.rarity_color(str(item.rarity))
	var p := UiKit.panel(UiKit.PANEL, col.darkened(0.3), UiKit.S2)
	_content.add_child(p)
	var row := UiKit.hbox(10)
	p.add_child(row)
	row.add_child(Icon.make(str(SLOT_ICONS.get(str(item.slot), "star")), col, 38))
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var nl := UiKit.label(str(item.name), UiKit.SM, col)
	nl.clip_text = true
	v.add_child(nl)
	var txt: String = GearData.main_text(item)
	var bt: String = GearData.bonus_text(item)
	if bt != "":
		txt += " · " + bt
	var tg: String = GearData.tag_text(item)
	if tg != "":
		txt += " · " + tg
	var d := UiKit.label(txt, UiKit.XS, UiKit.MUTED)
	d.clip_text = true
	v.add_child(d)
	var upgrade: bool = GameState.is_upgrade(item)
	var eq := UiKit.button("Equip" + (" +" if upgrade else ""), "primary" if upgrade else "secondary", UiKit.SM, 72)
	eq.custom_minimum_size.x = 128
	eq.pressed.connect(func() -> void:
		var idx: int = GameState.inventory.find(item)
		if GameState.equip(idx):
			AudioManager.play_sfx("equip")
			AudioManager.haptic_light()
		_tab_sig = ""
		_on_tick())
	row.add_child(eq)
	var sv := UiKit.button("+%d" % GearData.salvage_value(item), "ghost", UiKit.SM, 72)
	sv.custom_minimum_size.x = 100
	sv.tooltip_text = "Salvage for Essence"
	sv.pressed.connect(func() -> void:
		var idx: int = GameState.inventory.find(item)
		var g: int = GameState.salvage(idx)
		if g > 0:
			AudioManager.play_sfx("salvage")
		_tab_sig = ""
		_on_tick())
	row.add_child(sv)

# ================================================================== GOALS tab
func _build_goals() -> void:
	# Journey tiers (short / medium / long)
	var jv := _card("Journey", "trophy", UiKit.GOLD)
	var tiers: Dictionary = GameState.journey_tiers()
	for tier_name in ["short", "medium", "long"]:
		var title: String = {"short": "Short — minutes", "medium": "Medium — this session", "long": "Long — weeks"}[tier_name]
		jv.add_child(UiKit.label(title, UiKit.SM, UiKit.GOLD))
		for g in tiers.get(tier_name, []):
			var row := UiKit.hbox(8)
			jv.add_child(row)
			var col := UiKit.vbox(2)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(col)
			col.add_child(UiKit.wrap_label(str(g.get("text", "")), UiKit.XS, UiKit.TEXT))
			var bar := UiKit.progress(UiKit.GOLD, 8)
			bar.value = clampf(float(g.get("progress", 0.0)), 0.0, 1.0)
			col.add_child(bar)
	# Optional daily fight vibe
	var dm: Dictionary = GameState.daily_modifier_info()
	if str(dm.get("name", "")) != "":
		var dvibe := _card("Today's fight vibe (optional)", "bolt", UiKit.INFO)
		dvibe.add_child(UiKit.label(str(dm.name), UiKit.MD, UiKit.TEXT))
		dvibe.add_child(UiKit.wrap_label(str(dm.desc), UiKit.SM, UiKit.MUTED))
		var db := UiKit.button("", "primary", UiKit.SM)
		db.pressed.connect(_press(func() -> void:
			GameState.set_daily_modifier_active(not bool(GameState.daily_modifier_info().get("active", false)))
			_toast("Daily vibe %s" % ("on" if GameState.daily_modifier_info().get("active", false) else "off"), UiKit.INFO)
			_tab_sig = ""
			_on_tick(), ""))
		dvibe.add_child(db)
		_add_updater(func() -> void:
			var info: Dictionary = GameState.daily_modifier_info()
			db.text = "Turn off bonus" if bool(info.get("active", false)) else "Enable bonus for this fight")
	# Mastery challenges
	var mcard := _card("Mastery challenges", "sword", UiKit.DANGER)
	mcard.add_child(UiKit.wrap_label("Optional skill tests — never required. Clear for gems and a title.", UiKit.SM, UiKit.MUTED))
	for ch in RetentionData.mastery_challenges():
		var row := UiKit.hbox(8)
		mcard.add_child(row)
		var col := UiKit.vbox(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UiKit.wrap_label(str(ch.get("name", "")), UiKit.SM, UiKit.TEXT))
		col.add_child(UiKit.wrap_label(str(ch.get("desc", "")), UiKit.XS, UiKit.MUTED))
		var cid: String = str(ch.id)
		var b := UiKit.button("Try", "secondary", UiKit.SM, 72)
		b.custom_minimum_size.x = 140
		b.pressed.connect(_press(func() -> void:
			if str(GameState.mastery.get("active", "")) == cid:
				GameState.clear_mastery()
				_toast("Mastery cleared", UiKit.MUTED)
			elif GameState.start_mastery(cid):
				_select_tab("fight")
				_toast("Mastery started — fight fair", UiKit.GOLD)
			_tab_sig = "", ""))
		row.add_child(b)
		_add_updater(func() -> void:
			var active: bool = str(GameState.mastery.get("active", "")) == cid
			var cleared: bool = GameState.mastery.cleared is Array and GameState.mastery.cleared.has(cid)
			b.text = "Stop" if active else ("Cleared" if cleared else "Try")
			b.disabled = cleared and not active)
	# Lore / discovery
	var lv := _card("Discovery log", "scroll", UiKit.TEXT)
	lv.add_child(UiKit.label("Lore %d/%d · Synergies %d" % [GameState.lore_owned.size(), RetentionData.lore_scraps().size(), GameState.synergies_found.size()], UiKit.SM, UiKit.MUTED))
	for sid in GameState.lore_owned:
		var scrap: Dictionary = RetentionData.lore_scrap(str(sid))
		if scrap.is_empty():
			continue
		lv.add_child(UiKit.label(str(scrap.get("title", "")), UiKit.SM, UiKit.GOLD))
		lv.add_child(UiKit.wrap_label(str(scrap.get("text", "")), UiKit.XS, UiKit.MUTED))
	for sid in GameState.synergies_found:
		var syn: Dictionary = RetentionData.synergy(str(sid))
		if syn.is_empty():
			continue
		lv.add_child(UiKit.label("Synergy: " + str(syn.get("name", "")), UiKit.SM, UiKit.INFO))
		lv.add_child(UiKit.wrap_label(str(syn.get("desc", "")), UiKit.XS, UiKit.MUTED))
	# Daily login calendar
	var dv := _card("Daily reward", "star", UiKit.GOLD)
	var days := UiKit.hbox(6)
	dv.add_child(days)
	var claims: int = int(GameState.daily.get("claims", 0))
	var cycle_pos: int = posmod(claims, DailyData.CALENDAR.size())
	for i in DailyData.CALENDAR.size():
		var r: Dictionary = DailyData.CALENDAR[i]
		var done: bool = i < cycle_pos
		var today: bool = i == cycle_pos and GameState.can_claim_daily()
		var chip := PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_HI if not done else Color("1c3a2a"), UiKit.GOLD if today else UiKit.BORDER, 10, 2 if today else 1, 4))
		var cv := UiKit.vbox(0)
		chip.add_child(cv)
		cv.add_child(UiKit.label("Day %d" % (i + 1), UiKit.XS, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		var kind: String = "gem" if int(r.gems) > 0 else ("ticket" if int(r.tickets) > 0 else "essence")
		var amt: int = int(r.gems) if int(r.gems) > 0 else (int(r.tickets) if int(r.tickets) > 0 else int(r.essence))
		var ic: Control = Icon.make("check" if done else kind, UiKit.GOOD if done else {"gem": UiKit.GEM, "ticket": UiKit.TICKET, "essence": UiKit.ESSENCE}[kind], 26)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(ic)
		cv.add_child(UiKit.label(str(amt), UiKit.XS, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		days.add_child(chip)
	var claim := UiKit.button("", "primary")
	claim.pressed.connect(_press(_claim_daily, ""))
	dv.add_child(claim)
	_add_updater(func() -> void:
		claim.disabled = not GameState.can_claim_daily()
		claim.text = "Claim today's reward" if GameState.can_claim_daily() else "Come back tomorrow (missing a day never resets)")
	# Next unlock preview
	var nu: Dictionary = GameState.next_unlock_preview()
	if not nu.is_empty():
		var nv := _card("Next unlock", "star", UiKit.INFO)
		nv.add_child(UiKit.label(str(nu.get("label", "")), UiKit.MD, UiKit.TEXT))
		nv.add_child(UiKit.wrap_label(str(nu.get("blurb", "")), UiKit.SM, UiKit.MUTED))
		var nbar := UiKit.progress(UiKit.INFO, 10)
		nv.add_child(nbar)
		var nl := UiKit.label("", UiKit.XS, UiKit.MUTED)
		nv.add_child(nl)
		_add_updater(func() -> void:
			var u: Dictionary = GameState.next_unlock_preview()
			if u.is_empty():
				nl.text = "All features unlocked"
				nbar.value = 1.0
				return
			nbar.value = float(u.get("progress", 0.0))
			nl.text = "Stage %d / %d" % [GameState.best_stage, int(u.get("stage", 0))])
	# Weekly personal challenge
	var wv := _card("Weekly challenge", "trophy", UiKit.GOLD)
	var wtitle := UiKit.label("", UiKit.MD, UiKit.TEXT)
	wv.add_child(wtitle)
	var wdesc := UiKit.wrap_label("", UiKit.SM, UiKit.MUTED)
	wv.add_child(wdesc)
	var wbar := UiKit.progress(UiKit.GOLD, 10)
	wv.add_child(wbar)
	var wmeta := UiKit.label("", UiKit.XS, UiKit.MUTED)
	wv.add_child(wmeta)
	var wclaim := UiKit.button("", "primary", UiKit.SM)
	wclaim.pressed.connect(_press(func() -> void:
		var g: int = GameState.claim_weekly_reward()
		if g > 0:
			AudioManager.play_sfx("claim")
			_toast("+%d gems from weekly best" % g, UiKit.GEM), ""))
	wv.add_child(wclaim)
	_add_updater(func() -> void:
		var wi: Dictionary = GameState.weekly_info()
		wtitle.text = str(wi.get("name", "Weekly"))
		wdesc.text = str(wi.get("desc", ""))
		var prog: int = int(wi.get("progress", 0))
		var best: int = int(wi.get("best", 0))
		wbar.value = 1.0 if best <= 0 else clampf(float(prog) / float(maxi(best, 1)), 0.05, 1.0)
		wmeta.text = "This week: %d %s · Personal best: %d" % [prog, str(wi.get("unit", "")), best]
		var claimable: int = maxi(0, int(wi.get("reward_gems", 0)) - int(wi.get("claimed_gems", 0)))
		if claimable > 0:
			wclaim.text = "Claim +%d gems" % claimable
			wclaim.disabled = false
		else:
			wclaim.text = "Best claimed · keep pushing" if prog > 0 else "Play to set a personal best"
			wclaim.disabled = true)
	# Missions
	var mv := _card("Daily missions", "scroll", UiKit.TEXT)
	for i in 3:
		var m: Dictionary = GameState.mission_info(i)
		if m.is_empty():
			continue
		var row := UiKit.hbox(10)
		mv.add_child(row)
		var col := UiKit.vbox(4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var ml := UiKit.label(str(m.text), UiKit.SM, UiKit.TEXT)
		col.add_child(ml)
		var bar := UiKit.progress(UiKit.GOOD, 10)
		col.add_child(bar)
		var b := UiKit.button("", "primary", UiKit.SM, 72)
		b.custom_minimum_size.x = 150
		var mi: int = i
		b.pressed.connect(_press(func() -> void:
			if GameState.claim_mission(mi):
				AudioManager.play_sfx("claim"), ""))
		row.add_child(b)
		_add_updater(func() -> void:
			var mm: Dictionary = GameState.mission_info(mi)
			if mm.is_empty():
				return
			bar.value = float(mm.progress) / maxf(1.0, float(mm.target))
			ml.text = "%s  (%d/%d)" % [str(mm.text), int(mm.progress), int(mm.target)]
			if bool(mm.claimed):
				b.text = "Done"
				b.disabled = true
			else:
				b.text = "+%d gems" % MissionsDataRef.MISSION_GEMS
				b.disabled = not bool(mm.done))
	var bonus := UiKit.button("", "good", UiKit.SM)
	bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bonus.pressed.connect(_press(func() -> void:
		if GameState.claim_mission_bonus():
			AudioManager.play_sfx("levelup"), ""))
	mv.add_child(bonus)
	_add_updater(func() -> void:
		var done_bonus: bool = bool(GameState.missions.get("bonus", false))
		bonus.text = "All 3 done: +%d gems, +%d ticket, +%d Essence" % [MissionsDataRef.BONUS_GEMS, MissionsDataRef.BONUS_TICKETS, MissionsDataRef.BONUS_ESSENCE] if not done_bonus else "Daily bonus claimed. New missions tomorrow."
		bonus.disabled = not GameState.mission_bonus_ready())
	# Weekly quests (Realm unlocks them)
	if GameState.feature("realm"):
		_build_weekly_quests()
	_build_titles()
	# Achievements (claimable first)
	_section("Achievements")
	var lines: Array = AchievementsData.LINES.duplicate()
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: Dictionary = GameState.achievement_status(str(a.id))
		var sb: Dictionary = GameState.achievement_status(str(b.id))
		var ca: int = 0 if bool(sa.claimable) else (2 if bool(sa.complete) else 1)
		var cb: int = 0 if bool(sb.claimable) else (2 if bool(sb.complete) else 1)
		if ca != cb:
			return ca < cb
		return float(sa.progress) / maxf(1.0, float(sa.target)) > float(sb.progress) / maxf(1.0, float(sb.target)))
	for line in lines:
		_achievement_row(line)


func _build_weekly_quests() -> void:
	var qv := _card("Weekly quests", "scroll", UiKit.ESSENCE)
	var wk_left: int = 7 - (GameState.day_index() % 7)
	qv.add_child(UiKit.wrap_label("Four longer goals each week. Each pays Essence and a Soulstone; all four add 2 Soulstones and a dungeon ticket. New quests in %d day%s." % [wk_left, "" if wk_left == 1 else "s"], UiKit.XS, UiKit.MUTED))
	for i in MetaData.WEEKLY_COUNT:
		var idx: int = i
		var row := UiKit.hbox(10)
		qv.add_child(row)
		var col := UiKit.vbox(3)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var ql := UiKit.label("", UiKit.SM, UiKit.TEXT)
		ql.clip_text = true
		col.add_child(ql)
		var bar := UiKit.progress(UiKit.ESSENCE, 8)
		col.add_child(bar)
		var b := UiKit.button("", "primary", UiKit.SM, 64)
		b.custom_minimum_size.x = 150
		b.pressed.connect(_press(func() -> void:
			if GameState.claim_wq(idx):
				AudioManager.play_sfx("claim"), ""))
		row.add_child(b)
		_add_updater(func() -> void:
			var q: Dictionary = GameState.wq_info(idx)
			if q.is_empty():
				row.visible = false
				return
			ql.text = "%s  %d/%d" % [str(q.text), int(q.progress), int(q.target)]
			bar.value = float(q.progress) / maxf(1.0, float(q.target))
			b.text = "Claimed" if bool(q.claimed) else "Claim"
			b.disabled = bool(q.claimed) or not bool(q.done))
	var bb := UiKit.button("", "secondary", UiKit.SM)
	bb.pressed.connect(_press(func() -> void:
		if GameState.claim_wq_bonus():
			AudioManager.play_sfx("claim"), ""))
	qv.add_child(bb)
	_add_updater(func() -> void:
		var done: bool = bool((GameState.v4.get("wq", {}) as Dictionary).get("bonus", false))
		bb.text = "Weekly bonus claimed" if done else "All four: +%d Soulstones, +1 ticket" % MetaData.WEEKLY_BONUS_SOULS
		bb.disabled = not GameState.wq_bonus_ready())

## Titles you have earned (looks only). Achievements, the Tower, the Rush, events and mastery pay them.
func _build_titles() -> void:
	var all: Array = CosmeticsData.of_kind("title")
	var owned: Array = []
	for c in all:
		if (GameState.cosmetics.owned as Array).has(str(c.id)):
			owned.append(c)
	var tv := _card("Titles  %d/%d" % [owned.size(), all.size()], "crown", UiKit.GOLD)
	var cur: Dictionary = CosmeticsData.get_item(str(GameState.cosmetics.get("title", "title_default")))
	tv.add_child(UiKit.wrap_label("Your title: %s. Earn more by finishing an achievement line, climbing the Tower, clearing the Rush and in weekly events." % str(cur.get("name", "Wanderer")), UiKit.XS, UiKit.MUTED))
	for c in owned:
		_cosmetic_row(tv, c)

func _achievement_row(line: Dictionary) -> void:
	var lid: String = str(line.id)
	var p := UiKit.panel(UiKit.PANEL, UiKit.BORDER, UiKit.S2)
	_content.add_child(p)
	var row := UiKit.hbox(10)
	p.add_child(row)
	row.add_child(Icon.make("trophy", UiKit.GOLD, 36))
	var v := UiKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var nl := UiKit.label("", UiKit.SM, UiKit.TEXT)
	v.add_child(nl)
	var dl := UiKit.label("", UiKit.XS, UiKit.MUTED)
	dl.clip_text = true
	v.add_child(dl)
	var bar := UiKit.progress(UiKit.GOLD, 8)
	v.add_child(bar)
	var b := UiKit.button("", "primary", UiKit.SM, 72)
	b.custom_minimum_size.x = 150
	b.pressed.connect(_press(func() -> void:
		if GameState.claim_achievement(lid):
			AudioManager.play_sfx("levelup"), ""))
	row.add_child(b)
	_add_updater(func() -> void:
		var st: Dictionary = GameState.achievement_status(lid)
		var tiers: int = (line.tiers as Array).size()
		nl.text = "%s  %d/%d" % [str(line.name), int(st.claimed), tiers]
		if bool(st.complete):
			dl.text = "All tiers complete!"
			bar.value = 1.0
			b.text = "Complete"
			b.disabled = true
			return
		dl.text = AchievementsData.tier_label(line, int(st.tier_index))
		var prog: float = float(st.progress)
		var target: float = float(st.target)
		bar.value = clampf(prog / maxf(target, 1.0), 0.0, 1.0)
		var r: Dictionary = st.reward
		if int(r.get("essence", 0)) > 0:
			b.text = "+%d Essence" % int(r.essence)
		else:
			b.text = "+%d gems%s" % [int(r.gems), (" +%d SP" % int(r.skill_points)) if int(r.skill_points) > 0 else ""]
		b.disabled = not bool(st.claimable))

func _claim_daily() -> void:
	var r: Dictionary = GameState.claim_daily()
	if r.is_empty():
		return
	AudioManager.play_sfx("claim")
	AudioManager.haptic_light()
	_toast("Daily reward: %s" % _reward_text(r), UiKit.GOLD)

func _reward_text(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	if int(r.get("gems", 0)) > 0:
		parts.append("+%d gems" % int(r.gems))
	if int(r.get("tickets", 0)) > 0:
		parts.append("+%d ticket%s" % [int(r.tickets), "s" if int(r.tickets) > 1 else ""])
	if int(r.get("essence", 0)) > 0:
		parts.append("+%d Essence" % int(r.essence))
	return ", ".join(parts)

# ================================================================== SHOP tab
func _build_shop() -> void:
	if not IAPService.store_available() or IAPService.status_text != "":
		var st := UiKit.panel(UiKit.PANEL_LO, UiKit.BORDER, UiKit.S2)
		_content.add_child(st)
		st.add_child(UiKit.wrap_label(IAPService.status_text if IAPService.status_text != "" else "Store unavailable on this device.", UiKit.SM))
	if IAPService.store_available():
		for pid in MonetizationConfig.SHOP_ORDER:
			_product_card(str(pid))
	# Free gems (optional rewarded ad). Hidden when this build has no ads at all.
	if AdService.ads_visible():
		_build_free_gems_card()
	# Cosmetics
	_build_shop_cosmetics()

func _build_free_gems_card() -> void:
	var fv := _card("Free gems", "gem", UiKit.GEM)
	var fl := UiKit.wrap_label("", UiKit.XS)
	fv.add_child(fl)
	var fb := UiKit.button("", "gem", UiKit.SM)
	fb.pressed.connect(_press(func() -> void: AdService.request_reward("gems")))
	fv.add_child(fb)
	_add_updater(func() -> void:
		var n: int = int(Balance.num("ads", "gem_ad_reward", 15))
		fl.text = "Optional. %d left today." % GameState.ad_uses_left("gems")
		fb.text = AdService.button_label("gems", "+%d gems" % n)
		fb.disabled = not AdService.can_offer("gems") or AdService.busy)

## One cosmetic kind at a time behind a picker (palettes, tap effects, backdrop themes, hero
## colours, arena frames). Gem prices only; earn-only looks show how they are earned.
const COS_KINDS := [["skin", "Skins", "Hero palettes", "heroes"], ["tap", "Taps", "Tap effects", "star"], ["theme", "Themes", "Backdrop themes", "scroll"], ["tint", "Colors", "Hero colors", "star"], ["frame", "Frames", "Arena frames", "shield"]]
var _cos_kind: String = "skin"
var _bonds_open: bool = false   # Heroes > Legion bonds list

func _build_shop_cosmetics() -> void:
	_section("Cosmetics (looks only, no stats)")
	var pick := GridContainer.new()
	pick.columns = 5
	pick.add_theme_constant_override("h_separation", 6)
	_content.add_child(pick)
	for k in COS_KINDS:
		var kid: String = str(k[0])
		var kb := UiKit.button(str(k[1]), "primary" if kid == _cos_kind else "secondary", UiKit.XS, 56)
		kb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kb.clip_text = true
		kb.pressed.connect(_press(func() -> void:
			_cos_kind = kid
			_tab_sig = "", "toggle"))
		pick.add_child(kb)
	for k in COS_KINDS:
		if str(k[0]) != _cos_kind:
			continue
		var all: Array = CosmeticsData.of_kind(_cos_kind)
		var owned_n: int = 0
		for c in all:
			if (GameState.cosmetics.owned as Array).has(str(c.id)):
				owned_n += 1
		var cv := _card("%s  %d/%d" % [str(k[2]), owned_n, all.size()], str(k[3]), UiKit.GOLD)
		for c in all:
			_cosmetic_row(cv, c)
	var restore := UiKit.button("Restore purchases", "ghost", UiKit.SM)
	restore.pressed.connect(_press(func() -> void: IAPService.restore_purchases()))
	restore.visible = IAPService.store_available()
	_content.add_child(restore)
	_content.add_child(UiKit.wrap_label("Everything in the shop is optional; the whole game can be completed for free. Prices are shown by Google Play in your currency.", UiKit.XS, UiKit.FAINT))

func _product_card(pid: String) -> void:
	var p: Dictionary = MonetizationConfig.PRODUCTS[pid]
	var featured: bool = pid == MonetizationConfig.PRODUCT_SUPPORTER
	var v := _card(str(p.title), "crown" if featured else ("star" if pid == MonetizationConfig.PRODUCT_STARTER else "gem"), UiKit.GOLD if featured else UiKit.GEM)
	v.add_child(UiKit.wrap_label(str(p.desc), UiKit.SM, UiKit.TEXT))
	var b := UiKit.button("", "primary")
	b.pressed.connect(_press(func() -> void: IAPService.purchase(pid), "open"))
	v.add_child(b)
	_add_updater(func() -> void:
		b.text = IAPService.price_label(pid)
		b.disabled = not IAPService.can_buy(pid))

func _cosmetic_row(parent: VBoxContainer, c: Dictionary) -> void:
	var id: String = str(c.id)
	var row := UiKit.hbox(10)
	parent.add_child(row)
	row.add_child(_cosmetic_swatch(c))
	var l := UiKit.label(str(c.name), UiKit.SM, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := UiKit.button("", "secondary", UiKit.SM, 68)
	b.custom_minimum_size.x = 170
	row.add_child(b)
	b.pressed.connect(_press(func() -> void:
		if GameState.cosmetics.owned.has(id):
			GameState.select_cosmetic(id)
		else:
			# Gem purchases ask first (no accidental spends from a mis-tap).
			_confirm_cosmetic(c)
			return
		_arena.apply_cosmetics(), "equip"))
	_add_updater(func() -> void:
		var owned: bool = GameState.cosmetics.owned.has(id)
		var selected: bool = str(GameState.cosmetics.get(str(c.kind), "")) == id
		if selected:
			b.text = "Selected"
			b.disabled = true
		elif owned:
			b.text = "Use"
			b.disabled = false
		elif int(c.cost) == -2:
			b.text = "Ascend %d" % int(c.get("ascensions", 1))
			b.disabled = true
		elif int(c.cost) == -6:
			b.text = "Transcend %d" % int(c.get("transcends", 1))
			b.disabled = true
		elif int(c.cost) == -3 or int(c.cost) == -4 or int(c.cost) == -5:
			b.text = "Earned"
			b.disabled = true
		elif int(c.cost) < 0:
			b.text = "Supporter"
			b.disabled = true
		else:
			b.text = "%d gems" % int(c.cost)
			b.disabled = GameState.gems < int(c.cost))

## Preview swatch: palette skins show the hero recoloured, tap effects their two colours,
## themes a little sky-over-ground tile, everything else a plain colour square.
func _cosmetic_swatch(c: Dictionary) -> Control:
	var kind: String = str(c.kind)
	var col: Color = c.color
	var flat := Color(clampf(col.r, 0, 1), clampf(col.g, 0, 1), clampf(col.b, 0, 1))
	if kind == "skin":
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", UiKit.box(Color("1a1626"), flat, 4, 2, 2))
		box.custom_minimum_size = Vector2(56, 48)
		var tr := TextureRect.new()
		var at := AtlasTexture.new()
		at.atlas = load(str(GothicArt.HERO.anims.idle.frames[0]))
		at.region = Rect2(4, 0, 46, 45)
		tr.texture = at
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(48, 44)
		var sh := Shader.new()
		sh.code = FightArenaScript.PALETTE_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("hue_shift", float(c.get("hue", 0.0)))
		m.set_shader_parameter("sat_mul", float(c.get("sat", 1.0)))
		m.set_shader_parameter("val_mul", float(c.get("val", 1.0)))
		tr.material = m
		box.add_child(tr)
		return box
	if kind == "tap" or kind == "theme":
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.custom_minimum_size = Vector2(56, 48)
		var a := ColorRect.new()
		var b := ColorRect.new()
		a.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if kind == "tap":
			a.color = c.get("color", flat)
			b.color = c.get("c2", flat)
		else:
			var sky: Color = Color("2a2440").lerp(c.get("sky", Color.BLACK), float(c.get("amt", 0.0)))
			var md: Color = c.get("mod", Color.WHITE)
			a.color = Color(clampf(sky.r * 1.6, 0, 1), clampf(sky.g * 1.6, 0, 1), clampf(sky.b * 1.6, 0, 1))
			b.color = Color(clampf(0.38 * md.r, 0, 1), clampf(0.34 * md.g, 0, 1), clampf(0.30 * md.b, 0, 1))
		v.add_child(a)
		v.add_child(b)
		return v
	var sw := ColorRect.new()
	sw.custom_minimum_size = Vector2(40, 40)
	sw.color = flat
	return sw

## Gem purchase confirm for a cosmetic (looks only). Real-money products use Google Play's own
## purchase sheet, which is its own confirmation.
func _confirm_cosmetic(c: Dictionary) -> void:
	var id: String = str(c.id)
	var cost: int = int(c.cost)
	_queue_modal("Buy %s?" % str(c.name), "%s for %d gems (you have %d).\nLooks only: no stats, no power." % [CosmeticsData.kind_label(str(c.kind)), cost, GameState.gems], [
		{"text": "Cancel", "kind": "secondary"},
		{"text": "Buy: %d gems" % cost, "kind": "gem", "disabled": GameState.gems < cost, "cb": func() -> void:
			if GameState.buy_cosmetic(id):
				AudioManager.play_sfx("equip")
				_arena.apply_cosmetics()
			else:
				AudioManager.play_sfx("error")}], "cosmetic")

# ================================================================== offline / daily modals
func _show_offline_modal() -> void:
	if GameState.pending_offline.is_empty():
		return
	for m in _modal_queue:
		if str(m.get("tag", "")) == "offline":
			return
	if _modal_open != null and str(_modal_open.get_meta("tag", "")) == "offline":
		return
	var secs: float = float(GameState.pending_offline.get("seconds", 0.0))
	var gold: float = float(GameState.pending_offline.get("gold", 0.0))
	var body: String = "Your heroes fought for %s while you were away (%d%% efficiency, up to %d hours)." % [GameState.format_duration(secs), roundi(Balance.num("offline", "efficiency", 0.4) * 100.0), int(Balance.num("offline", "cap_hours", 8))]
	var buttons: Array = [{"text": "Collect", "kind": "secondary", "cb": func() -> void:
		var g: float = GameState.claim_offline(1.0)
		if g > 0.0:
			AudioManager.play_sfx("coin")}]
	if GameState.ad_uses_left("offline_x2") > 0 and AdService.can_offer("offline_x2"):
		buttons.append({"text": AdService.button_label("offline_x2", "Collect x2"), "kind": "primary", "cb": func() -> void: AdService.request_reward("offline_x2")})
	_queue_modal("Welcome back!", body, buttons, "offline", false, "+" + GameState.format_num(gold))

func _show_daily_modal() -> void:
	var r: Dictionary = GameState.daily_next_reward()
	var day: int = posmod(int(GameState.daily.get("claims", 0)), DailyData.CALENDAR.size()) + 1
	_queue_modal("Daily reward: day %d" % day, "Today's gift: %s.\nMissing a day never resets your streak." % _reward_text(r), [{"text": "Claim", "kind": "primary", "cb": _claim_daily}], "daily")

func _show_comeback_modal() -> void:
	var card: Dictionary = GameState.welcome_back_card()
	if card.is_empty() and GameState.pending_comeback_gems <= 0:
		return
	var lines: PackedStringArray = []
	if not card.is_empty():
		for ln in card.get("lines", []):
			lines.append(str(ln))
	else:
		lines.append("Welcome back. A small gem gift is waiting — never raw power.")
	var body: String = "\n".join(lines)
	var btns: Array = []
	if GameState.pending_comeback_gems > 0:
		btns.append({"text": "Claim +%d gems" % GameState.pending_comeback_gems, "kind": "primary", "cb": func() -> void:
			if GameState.claim_comeback() > 0:
				AudioManager.play_sfx("claim")})
	btns.append({"text": "Continue", "kind": "secondary"})
	_queue_modal("Welcome back", body, btns)


# ================================================================== modal system
func _queue_modal(title: String, body: String, buttons: Array, tag: String = "", dismissable: bool = true, big: String = "", blocks_combat: bool = true) -> void:
	_modal_queue.append({"title": title, "body": body, "buttons": buttons, "tag": tag, "dismissable": dismissable, "big": big, "blocks_combat": blocks_combat})
	if _modal_open == null:
		_next_modal()

func _next_modal() -> void:
	if _modal_open != null or _modal_queue.is_empty():
		return
	var m: Dictionary = _modal_queue.pop_front()
	_show_modal_now(str(m.title), str(m.body), m.buttons, str(m.tag), bool(m.dismissable), str(m.get("big", "")), bool(m.get("blocks_combat", true)))

func _show_modal_now(title: String, body: String, buttons: Array, tag: String = "", dismissable: bool = true, big: String = "", blocks_combat: bool = true) -> void:
	if _modal_open != null:
		_close_modal(false)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55 if blocks_combat else 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Non-blocking ceremonies let taps through to the arena underneath.
	dim.mouse_filter = Control.MOUSE_FILTER_STOP if blocks_combat else Control.MOUSE_FILTER_IGNORE
	dim.set_meta("tag", tag)
	dim.set_meta("dismissable", dismissable)
	dim.set_meta("blocks_combat", blocks_combat)
	_modal_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)
	var p := UiKit.window_panel(Color("e6c36a"), UiKit.S4)
	p.custom_minimum_size = Vector2(620, 0)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	center.mouse_filter = Control.MOUSE_FILTER_STOP if blocks_combat else Control.MOUSE_FILTER_IGNORE
	center.add_child(p)
	var v := UiKit.vbox(UiKit.S3)
	p.add_child(v)
	v.add_child(UiKit.outline(UiKit.label(title, UiKit.XL, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER), 6, Color("140c14")))
	v.add_child(_pixel_rule(260))
	var bl := UiKit.wrap_label(body, UiKit.MD, UiKit.TEXT)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.custom_minimum_size = Vector2(560, 0)
	v.add_child(bl)
	if big != "":
		# The headline reward (e.g. offline gold) gets the biggest type on the card.
		var bh := UiKit.hbox(10)
		bh.alignment = BoxContainer.ALIGNMENT_CENTER
		bh.add_child(Icon.make("coin", UiKit.GOLD, 44))
		bh.add_child(UiKit.outline(UiKit.label(big, UiKit.XL, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER), 6))
		v.add_child(bh)
	var row: BoxContainer = UiKit.vbox(10) if buttons.size() > 2 else UiKit.hbox(12)
	v.add_child(row)
	for bd in buttons:
		var b := UiKit.button(str(bd.text), str(bd.get("kind", "secondary")))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = bool(bd.get("disabled", false))
		var cb: Variant = bd.get("cb", null)
		var keep: bool = bool(bd.get("keep_open", false))
		b.pressed.connect(func() -> void:
			# A second press that lands before the closed dialog is freed (double tap)
			# must not run the action twice (salvage, equip, buy...).
			if _modal_open != dim or dim.is_queued_for_deletion():
				return
			AudioManager.play_sfx("ui")
			if not keep:
				_close_modal()
			if cb is Callable:
				(cb as Callable).call()
			_tab_sig = ""
			_on_tick())
		row.add_child(b)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if dismissable and e is InputEventMouseButton and e.pressed and not p.get_global_rect().has_point(e.global_position):
			_close_modal())
	_modal_open = dim
	if not bool(Settings.get_value("reduced_motion")):
		p.pivot_offset = Vector2(310, 150)
		p.scale = Vector2(0.9, 0.9)
		dim.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(dim, "modulate:a", 1.0, 0.15)

func _close_modal(advance: bool = true) -> void:
	if _modal_open != null:
		var m: Control = _modal_open
		_modal_open = null
		m.queue_free()
	if advance:
		_next_modal.call_deferred()

# ================================================================== toasts
## Notifications: one on screen at a time, laid over the goal strip (between the
## skills and the tab content), so they never cover the list, the tab bar or the enemy.
## Repeats of the same message bump a counter instead of stacking; others wait in a short
## queue (max 2) and the visible one hurries off when something is waiting.
const TOAST_HOLD := 2.2
const TOAST_HOLD_BUSY := 1.1
const TOAST_QUEUE_MAX := 2
var _toast_queue: Array = []
var _toast_cur: PanelContainer = null
var _toast_text: String = ""
var _toast_repeat: int = 1
var _toast_tw: Tween = null
var toasts_shown: int = 0   # tests read this

func _toast(text: String, col: Color = UiKit.TEXT) -> void:
	if _toast_box == null:
		return
	if _toast_cur != null and is_instance_valid(_toast_cur) and text == _toast_text:
		_toast_repeat += 1
		var l: Label = _toast_cur.get_meta("label")
		l.text = "%s  x%d" % [text, _toast_repeat]
		_toast_run(_toast_cur, false)
		return
	for q in _toast_queue:
		if str(q[0]) == text:
			return
	if _toast_cur != null and is_instance_valid(_toast_cur):
		_toast_queue.append([text, col])
		while _toast_queue.size() > TOAST_QUEUE_MAX:
			_toast_queue.pop_front()
		_toast_run(_toast_cur, false)
		return
	_toast_show(text, col)

func _toast_show(text: String, col: Color) -> void:
	for c in _toast_box.get_children():
		_toast_box.remove_child(c)
		c.queue_free()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.plate("row", Color(0.06, 0.05, 0.09, 0.96), col, 10, col.darkened(0.45)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label(text, UiKit.SM, col, HORIZONTAL_ALIGNMENT_CENTER)
	# Long messages wrap to a second line (the box grows upward, away from the controls).
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = 2
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	p.set_meta("label", l)
	_toast_box.add_child(p)
	_toast_cur = p
	_toast_text = text
	_toast_repeat = 1
	toasts_shown += 1
	_place_toasts()
	p.modulate.a = 0.0
	_toast_run(p, true)

func _toast_run(p: PanelContainer, fade_in: bool) -> void:
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	p.modulate.a = 0.0 if fade_in else 1.0
	_toast_tw = p.create_tween()
	if fade_in:
		_toast_tw.tween_property(p, "modulate:a", 1.0, 0.12)
	_toast_tw.tween_interval(TOAST_HOLD_BUSY if not _toast_queue.is_empty() else TOAST_HOLD)
	_toast_tw.tween_property(p, "modulate:a", 0.0, 0.25)
	_toast_tw.tween_callback(_toast_done.bind(p))

func _toast_done(p: PanelContainer) -> void:
	if is_instance_valid(p):
		p.queue_free()
		if p.get_parent() != null:
			p.get_parent().remove_child(p)
	_toast_cur = null
	_toast_text = ""
	if not _toast_queue.is_empty():
		var nxt: Array = _toast_queue.pop_front()
		_toast_show(str(nxt[0]), nxt[1])

## Lays the notification over the goal strip (or just above the tab bar when the strip is
## hidden), inset from the screen edges.
func _place_toasts() -> void:
	if _toast_box == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	var y: float = vp.y - 220.0
	if _goal_strip != null and _goal_strip.is_visible_in_tree():
		var r: Rect2 = _goal_strip.get_global_rect()
		y = r.position.y + r.size.y * 0.5 - 28.0
	elif _skill_dock != null and _skill_dock.is_visible_in_tree():
		var r2: Rect2 = _skill_dock.get_global_rect()
		y = r2.position.y + r2.size.y - 56.0
	_toast_box.anchor_left = 0.0
	_toast_box.anchor_right = 1.0
	_toast_box.anchor_top = 0.0
	_toast_box.anchor_bottom = 0.0
	_toast_box.offset_left = 28.0
	_toast_box.offset_right = -28.0
	_toast_box.offset_top = roundf(y)
	_toast_box.offset_bottom = roundf(y) + 56.0
	_toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN

func toast_count() -> int:
	return _toast_box.get_child_count() if _toast_box != null else 0

# ================================================================== back button
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()

func _on_back() -> void:
	if _account_page != null:
		_close_account_page()
	elif _settings_page != null:
		_close_settings()
	elif _modal_open != null:
		if bool(_modal_open.get_meta("dismissable", true)):
			_close_modal()
	elif _tab == "fight" and _fight_more:
		_set_fight_more(false)
	elif _tab != "fight":
		_select_tab("fight")
	else:
		_queue_modal("Leave the realm?", "Your progress is saved. Your heroes keep earning gold while you're away.", [{"text": "Stay", "kind": "secondary"}, {"text": "Quit", "kind": "danger", "cb": func() -> void:
			SaveManager.save_game()
			get_tree().quit()}])

# ================================================================== settings
func _open_settings() -> void:
	if _settings_page != null:
		return
	var page := ColorRect.new()
	page.color = UiKit.BG
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(page)
	_settings_page = page
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["top", "bottom", "left", "right"]:
		m.add_theme_constant_override("margin_" + side, _safe.get_theme_constant("margin_" + side) + (16 if side in ["left", "right"] else 8))
	page.add_child(m)
	var outer := UiKit.vbox(10)
	m.add_child(outer)
	var head := UiKit.hbox(10)
	outer.add_child(head)
	var title := UiKit.outline(UiKit.label("Settings", UiKit.XL, UiKit.GOLD), 6, Color("140c14"))
	var title_plate := UiKit.framed(title, "plaque", UiKit.GOLD, 14)
	title_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_plate)
	var close := UiKit.button("Done", "primary", UiKit.MD, 72)
	close.custom_minimum_size.x = 150
	close.pressed.connect(func() -> void:
		AudioManager.play_sfx("close")
		_close_settings())
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var v := UiKit.vbox(UiKit.S2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)

	# Privacy Policy stays at the very top of Settings.
	var pp := UiKit.button("Privacy Policy", "secondary")
	pp.pressed.connect(func() -> void:
		AudioManager.play_sfx("open")
		_show_text_page("Privacy Policy", _load_privacy_policy_text()))
	v.add_child(pp)
	var acct_open := UiKit.button("Account & Cloud Save", "primary")
	acct_open.name = "SettingsAccountButton"
	acct_open.pressed.connect(func() -> void:
		AudioManager.play_sfx("open")
		_open_account_page(false))
	v.add_child(acct_open)
	if AdService.privacy_options_available():
		var ap := UiKit.button("Ad privacy choices", "secondary")
		ap.pressed.connect(func() -> void: AdService.show_privacy_options())
		v.add_child(ap)

	var audio := _card("Sound", "play", UiKit.GOLD, v)
	_toggle_row(audio, "muted", "Mute all sound", "Silences music and effects. Your volume levels are kept.")
	for pair in [["master_volume", "Master volume"], ["music_volume", "Music"], ["sfx_volume", "Sound effects"]]:
		var key: String = pair[0]
		var row := UiKit.hbox(10)
		audio.add_child(row)
		var l := UiKit.label(str(pair[1]), UiKit.SM, UiKit.TEXT)
		l.custom_minimum_size.x = 210
		row.add_child(l)
		var s := UiKit.slider(float(Settings.get_value(key)))
		row.add_child(s)
		var pct := UiKit.label("%d%%" % roundi(s.value * 100.0), UiKit.SM, UiKit.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		pct.custom_minimum_size.x = 76
		row.add_child(pct)
		s.value_changed.connect(func(val: float) -> void:
			Settings.set_value(key, val)
			pct.text = "%d%%" % roundi(val * 100.0))
		s.drag_ended.connect(func(_c: bool) -> void: AudioManager.play_sfx("ui"))

	var fb := _card("Feel & accessibility", "heart", UiKit.DANGER, v)
	_toggle_row(fb, "haptics", "Vibration", "Short haptic pulses on crits, bosses and rewards.")
	_toggle_row(fb, "screen_shake", "Screen shake", "Light camera shake on big hits.")
	_toggle_row(fb, "reduced_motion", "Reduced motion", "Turns off shake, flashes, bobbing and pop-in animations.")
	_toggle_row(fb, "damage_numbers", "Damage numbers", "Floating numbers when you or your heroes hit.")
	_choice_row(fb, "number_format", "Big numbers", [["short", "1.5M"], ["scientific", "1.5e6"]])
	_choice_row(fb, "text_size", "Text size", [[0, "Small"], [1, "Normal"], [2, "Large"]])

	var pv := _card("Privacy & data", "lock", UiKit.MUTED, v)
	_toggle_row(pv, "local_stats", "On-device play stats", "Anonymous counters (e.g. tutorial steps, session length) kept only on this device to help balance the game. Never sent anywhere.")
	var srow := UiKit.hbox(10)
	pv.add_child(srow)
	var view := UiKit.button("View stats", "secondary", UiKit.SM)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.pressed.connect(func() -> void:
		var lines: PackedStringArray = Analytics.summary_lines()
		_show_text_page("On-device stats", "These numbers never leave your device.\n\n" + ("\n".join(lines) if not lines.is_empty() else "Nothing recorded.")))
	srow.add_child(view)
	var clear := UiKit.button("Clear stats", "secondary", UiKit.SM)
	clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear.pressed.connect(func() -> void:
		Analytics.clear()
		_toast("On-device stats cleared.", UiKit.GOOD))
	srow.add_child(clear)

	var gv := _card("Game", "cog", UiKit.MUTED, v)
	if IAPService.store_available():
		var rp := UiKit.button("Restore purchases", "secondary", UiKit.SM)
		rp.pressed.connect(func() -> void: IAPService.restore_purchases())
		gv.add_child(rp)
	var credits := UiKit.button("Credits & licenses", "secondary", UiKit.SM)
	credits.pressed.connect(func() -> void: _show_text_page("Credits", _credits_text()))
	gv.add_child(credits)
	var reset := UiKit.button("Reset all progress", "danger", UiKit.SM)
	reset.pressed.connect(_confirm_reset)
	gv.add_child(reset)
	v.add_child(UiKit.label("Realm Idle Legends v%s" % str(ProjectSettings.get_setting("application/config/version", "")), UiKit.XS, UiKit.FAINT, HORIZONTAL_ALIGNMENT_CENTER))

func _toggle_row(parent: VBoxContainer, key: String, title: String, desc: String) -> void:
	var row := UiKit.hbox(12)
	parent.add_child(row)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiKit.label(title, UiKit.SM, UiKit.TEXT))
	v.add_child(UiKit.wrap_label(desc, UiKit.XS))
	var b := UiKit.button("", "primary", UiKit.SM, 64)
	b.custom_minimum_size.x = 120
	var paint := func() -> void:
		var on: bool = bool(Settings.get_value(key))
		b.text = "On" if on else "Off"
		UiKit.style_button(b, "primary" if on else "secondary")
	paint.call()
	b.pressed.connect(func() -> void:
		Settings.set_value(key, not bool(Settings.get_value(key)))
		AudioManager.play_sfx("toggle")
		if key == "haptics" and bool(Settings.get_value(key)):
			AudioManager.haptic_medium()
		paint.call())
	row.add_child(b)

func _choice_row(parent: VBoxContainer, key: String, title: String, options: Array) -> void:
	var row := UiKit.hbox(8)
	parent.add_child(row)
	var l := UiKit.label(title, UiKit.SM, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var btns: Array = []
	for o in options:
		var b := UiKit.button(str(o[1]), "secondary", UiKit.SM, 64)
		b.custom_minimum_size.x = 118
		row.add_child(b)
		btns.append([b, o[0]])
	var paint := func() -> void:
		for pair in btns:
			UiKit.style_button(pair[0], "primary" if Settings.get_value(key) == pair[1] else "secondary")
	paint.call()
	for pair in btns:
		var val: Variant = pair[1]
		(pair[0] as Button).pressed.connect(func() -> void:
			AudioManager.play_sfx("toggle")
			Settings.set_value(key, val)
			paint.call())

func _close_settings() -> void:
	if _settings_page != null:
		_settings_page.queue_free()
		_settings_page = null
		_tab_sig = ""
		_on_tick()

func _confirm_reset() -> void:
	_queue_modal("Reset progress?", "This erases your heroes, stages, gear, gems and achievements on this device. Purchases can be restored from Google Play afterwards. Settings are kept.", [
		{"text": "Cancel", "kind": "secondary"},
		{"text": "Reset", "kind": "danger", "cb": func() -> void:
			_queue_modal("Are you absolutely sure?", "This cannot be undone.", [
				{"text": "Keep my progress", "kind": "primary"},
				{"text": "Erase everything", "kind": "danger", "cb": func() -> void:
					SaveManager.reset_save()
					_close_settings()
					_new_tabs.clear()
					_select_tab("fight")
					_toast("Progress reset. A new legend begins!", UiKit.GOLD)}])}])

func _show_text_page(title: String, text: String) -> void:
	var page := ColorRect.new()
	page.color = UiKit.BG_DEEP
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(page)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["top", "bottom", "left", "right"]:
		m.add_theme_constant_override("margin_" + side, _safe.get_theme_constant("margin_" + side) + 20)
	page.add_child(m)
	var v := UiKit.vbox(12)
	m.add_child(v)
	v.add_child(UiKit.label(title, UiKit.XL, UiKit.GOLD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var body := UiKit.wrap_label(text, UiKit.SM, UiKit.TEXT)
	body.custom_minimum_size.x = 640
	scroll.add_child(body)
	var close := UiKit.button("Close", "primary")
	close.pressed.connect(func() -> void:
		AudioManager.play_sfx("close")
		page.queue_free())
	v.add_child(close)

func _load_privacy_policy_text() -> String:
	## Packaged copy (resources/ survives the export's docs/* exclude).
	for path in ["res://resources/PRIVACY_POLICY.txt"]:
		if FileAccess.file_exists(path):
			var f: FileAccess = FileAccess.open(path, FileAccess.READ)
			if f != null:
				var body: String = f.get_as_text()
				f.close()
				if body.strip_edges() != "":
					return PublisherConfig.fill(body)
	return "Realm Idle Legends stores your progress only on this device. It has no accounts and sends no personal data. Optional rewarded ads and purchases are handled by Google when enabled."

func _credits_text() -> String:
	return "\n".join(PackedStringArray([
		"Realm Idle Legends",
	] + (["Developed and published by " + PublisherConfig.PUBLISHER_NAME.strip_edges()] if PublisherConfig.PUBLISHER_NAME.strip_edges() != "" else []) + [
		"",
		"Art",
		"- Hero, monsters, death effects and the parallax arena backdrops: Gothicvania pixel art by Luis Zuno (ansimuz) from the Cemetery, Church, Swamp, Town, Rocky Pass, Junk Wasteland and Patreon-collection packs. CC0 / public domain, free for commercial use and modification. Volcano and void layers are recoloured.",
		"- More biomes and monsters, also by Luis Zuno (ansimuz): Sideview Fantasy Patreon Collection (CC0), Caverns, Parallax Forest, Parallax Mountain, Living Tissue (CC0), and Fort of Illusion, Magic Cliffs, Living Tissue Background, Phantasy Battle Dungeon Door (free for commercial use). Gothic Hero and Ghost sprites from the Gothicvania Patreon collection (CC0). Palette variants recoloured.",
		"- Title wordmark lettering: 16-bit Gilded Bitmap Font by artisticdude (OpenGameArt, CC0), recoloured.",
		"- Title crest, boss crown, kill coin, icons and interface: original pixel art made for this game.",
		"- Interface font: Pixel Operator by Jayvee Enaguas (HarvettFox96), CC0 1.0 (dafont.com/pixel-operator.font).",
		"",
		"Audio",
		"- Music: \"Gothicvania Town\" and \"Gothicvania Cemetery\" loops by Pascal Belisle (soundcloud.com/pascalbelisle), used with credit as the author asks.",
		"- Kill and slash effects: Gothicvania Cemetery pack by Luis Zuno (ansimuz), CC0.",
		"- Kenney Interface Sounds and RPG Audio (kenney.nl): CC0 1.0.",
		"- Dungeon music and extra effects: original procedural compositions made for this game (CC0).",
		"",
		"Software",
		"- Godot Engine (MIT license), godotengine.org.",
		"- Godot iOS InAppStore / StoreKit & Google Play Billing integrations (MIT).",
		"- Poing Studios Godot AdMob plugin (MIT), when rewarded ads are enabled.",
		"",
		"Thank you for playing!",
	]))

func _close_account_page() -> void:
	if _account_page != null and is_instance_valid(_account_page):
		_account_page.queue_free()
	_account_page = null
	_tab_sig = ""
	_on_tick()

func _line_input(placeholder: String, secret: bool = false) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.secret = secret
	le.custom_minimum_size = Vector2(0, 68)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.apply_font(le, UiKit.SM, false)
	le.add_theme_color_override("font_color", UiKit.TEXT)
	le.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	le.add_theme_color_override("caret_color", UiKit.GOLD)
	var sb: StyleBox = UiKit.box(UiKit.PANEL_LO, UiKit.BORDER, 4, 2, 12)
	var sb_focus: StyleBox = UiKit.box(UiKit.PANEL, UiKit.GOLD, 4, 2, 12)
	le.add_theme_stylebox_override("normal", sb)
	le.add_theme_stylebox_override("focus", sb_focus)
	le.add_theme_stylebox_override("read_only", sb)
	return le

func _open_account_page(from_title_fight: bool = false) -> void:
	if _account_page != null and is_instance_valid(_account_page):
		_account_page.queue_free()
		_account_page = null
	var page := ColorRect.new()
	page.name = "AccountPage"
	page.color = UiKit.BG
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	if _title != null and is_instance_valid(_title) and _title.get_parent() != null:
		_title.get_parent().add_child(page)
	else:
		_modal_layer.add_child(page)
	_account_page = page
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["top", "bottom", "left", "right"]:
		m.add_theme_constant_override("margin_" + side, _safe.get_theme_constant("margin_" + side) + (16 if side in ["left", "right"] else 8))
	page.add_child(m)
	var outer := UiKit.vbox(10)
	m.add_child(outer)
	var head := UiKit.hbox(10)
	outer.add_child(head)
	var title := UiKit.outline(UiKit.label("Account", UiKit.XL, UiKit.GOLD), 6, Color("140c14"))
	var title_plate := UiKit.framed(title, "plaque", UiKit.GOLD, 14)
	title_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_plate)
	var close := UiKit.button("Done", "primary", UiKit.MD, 72)
	close.name = "CloseAccountButton"
	close.custom_minimum_size.x = 150
	close.pressed.connect(func() -> void:
		AudioManager.play_sfx("close")
		_close_account_page()
		if from_title_fight and _title != null:
			_dismiss_title())
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var v := UiKit.vbox(UiKit.S2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)

	var finish_after_auth := func(msg: String, col: Color = UiKit.GOOD) -> void:
		_refresh_all(true)
		_toast(msg, col)
		if from_title_fight and _title != null:
			_close_account_page()
			_dismiss_title()
		else:
			_open_account_page(false)

	var st_card := _card("Current Profile", "heroes", UiKit.GOLD, v)
	var st_lbl := UiKit.wrap_label(AuthService.status_summary(), UiKit.SM, UiKit.GOOD if AuthService.is_signed_in() else UiKit.TEXT)
	st_lbl.name = "AccountStatusLabel"
	st_card.add_child(st_lbl)
	st_card.add_child(UiKit.wrap_label("Best stage %d  |  Ascensions %d  |  Gems %d" % [GameState.best_stage, GameState.ascensions, GameState.gems], UiKit.XS, UiKit.MUTED))
	var feedback_lbl := UiKit.wrap_label("", UiKit.XS, UiKit.GOLD)
	feedback_lbl.name = "AuthFeedbackLabel"
	feedback_lbl.visible = false
	st_card.add_child(feedback_lbl)
	if AuthService.is_signed_in():
		var act_row := UiKit.hbox(10)
		st_card.add_child(act_row)
		var sync_btn := UiKit.button("Sync Now", "good", UiKit.SM, 68)
		sync_btn.name = "SyncNowButton"
		sync_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sync_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui")
			var r := AuthService.sync_now()
			feedback_lbl.text = str(r.get("message", ""))
			feedback_lbl.visible = true)
		act_row.add_child(sync_btn)
		var out_btn := UiKit.button("Sign Out", "danger", UiKit.SM, 68)
		out_btn.name = "SignOutButton"
		out_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		out_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui")
			_account_delete_confirm = false
			var r := AuthService.sign_out()
			_open_account_page(from_title_fight)
			_toast(str(r.get("message", "Signed out.")), UiKit.INFO))
		act_row.add_child(out_btn)
		if not _account_delete_confirm:
			var del_btn := UiKit.button("Delete Account", "danger", UiKit.SM, 64)
			del_btn.name = "DeleteAccountButton"
			del_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui")
				_account_delete_confirm = true
				_open_account_page(from_title_fight))
			st_card.add_child(del_btn)
		else:
			var del_row := UiKit.hbox(8)
			st_card.add_child(del_row)
			var conf_btn := UiKit.button("Confirm Delete Account", "danger", UiKit.SM, 64)
			conf_btn.name = "ConfirmDeleteAccountButton"
			conf_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			conf_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui")
				_account_delete_confirm = false
				var r := AuthService.delete_account()
				_open_account_page(from_title_fight)
				_toast(str(r.get("message", "Account deleted.")), UiKit.INFO))
			del_row.add_child(conf_btn)
			var canc_btn := UiKit.button("Cancel", "secondary", UiKit.SM, 64)
			canc_btn.name = "CancelDeleteAccountButton"
			canc_btn.custom_minimum_size.x = 130
			canc_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui")
				_account_delete_confirm = false
				_open_account_page(from_title_fight))
			del_row.add_child(canc_btn)

	var login_card := _card("In-Game Account", "lock", UiKit.GOLD, v)
	var mode_row := UiKit.hbox(10)
	login_card.add_child(mode_row)
	var tab_in := UiKit.button("Sign In", "secondary" if _account_signup_mode else "primary", UiKit.SM, 64)
	tab_in.name = "ModeSignInButton"
	tab_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_in.pressed.connect(func() -> void:
		AudioManager.play_sfx("toggle")
		_account_signup_mode = false
		_open_account_page(from_title_fight))
	mode_row.add_child(tab_in)
	var tab_up := UiKit.button("Register", "primary" if _account_signup_mode else "secondary", UiKit.SM, 64)
	tab_up.name = "ModeSignUpButton"
	tab_up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_up.pressed.connect(func() -> void:
		AudioManager.play_sfx("toggle")
		_account_signup_mode = true
		_open_account_page(from_title_fight))
	mode_row.add_child(tab_up)
	login_card.add_child(UiKit.wrap_label("Create a new account and link your current progress." if _account_signup_mode else "Sign in with your email or username and password.", UiKit.XS, UiKit.MUTED))
	var id_input := _line_input("Email or Username", false)
	id_input.name = "IdentifierInput"
	if AuthService.is_signed_in() and not str(AuthService.session.get("identifier", "")).begins_with("google:"):
		id_input.text = str(AuthService.session.get("identifier", ""))
	login_card.add_child(id_input)
	var pw_input := _line_input("Password (6+ chars)", true)
	pw_input.name = "PasswordInput"
	login_card.add_child(pw_input)
	var submit_btn := UiKit.button("Create Account" if _account_signup_mode else "Sign In", "primary", UiKit.MD, 74)
	submit_btn.name = "SubmitAuthButton"
	submit_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui")
		var ident := id_input.text.strip_edges()
		var pw := pw_input.text
		var r: Dictionary = AuthService.register_account(ident, pw) if _account_signup_mode else AuthService.sign_in_account(ident, pw)
		if bool(r.get("ok", false)):
			finish_after_auth.call(str(r.get("message", "Signed in!")), UiKit.GOOD)
		else:
			feedback_lbl.text = str(r.get("message", "Could not sign in."))
			feedback_lbl.add_theme_color_override("font_color", UiKit.DANGER)
			feedback_lbl.visible = true)
	login_card.add_child(submit_btn)

	var quick_card := _card("Apple, Google & Guest", "star", UiKit.GEM, v)
	var a_btn := UiKit.button("Sign in with Apple", "primary", UiKit.MD, 74)
	a_btn.name = "AppleSignInButton"
	a_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui")
		var r := AuthService.sign_in_with_apple(id_input.text.strip_edges())
		if bool(r.get("ok", false)):
			finish_after_auth.call(str(r.get("message", "Signed in with Apple!")), UiKit.GOOD)
		else:
			feedback_lbl.text = str(r.get("message", "Apple sign-in unavailable."))
			feedback_lbl.visible = true)
	quick_card.add_child(a_btn)
	var g_btn := UiKit.button("Google Sign-In", "gem", UiKit.MD, 74)
	g_btn.name = "GoogleSignInButton"
	g_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui")
		var r := AuthService.continue_with_google(id_input.text.strip_edges())
		if bool(r.get("ok", false)):
			finish_after_auth.call(str(r.get("message", "Connected with Google!")), UiKit.GOOD)
		else:
			feedback_lbl.text = str(r.get("message", "Google sign-in unavailable."))
			feedback_lbl.visible = true)
	quick_card.add_child(g_btn)
	var guest_btn := UiKit.button("Play as Guest", "secondary", UiKit.SM, 68)
	guest_btn.name = "PlayAsGuestButton"
	guest_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui")
		var r := AuthService.play_as_guest()
		finish_after_auth.call(str(r.get("message", "Playing as Guest.")), UiKit.INFO))
	quick_card.add_child(guest_btn)

	var tx_card := _card("Transfer Code Backup", "scroll", UiKit.MUTED, v)
	tx_card.add_child(UiKit.wrap_label("Move your save to another phone anytime using a verified transfer code.", UiKit.XS, UiKit.MUTED))
	var code_input := _line_input("Paste RIL1:... transfer code", false)
	code_input.name = "TransferCodeInput"
	tx_card.add_child(code_input)
	var tx_row := UiKit.hbox(10)
	tx_card.add_child(tx_row)
	var copy_btn := UiKit.button("Copy Code", "secondary", UiKit.SM, 68)
	copy_btn.name = "CopyCodeButton"
	copy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui")
		var code := AuthService.export_transfer_code()
		code_input.text = code
		DisplayServer.clipboard_set(code)
		feedback_lbl.text = "Transfer code copied to clipboard!"
		feedback_lbl.add_theme_color_override("font_color", UiKit.GOOD)
		feedback_lbl.visible = true)
	tx_row.add_child(copy_btn)
	var imp_btn := UiKit.button("Import Code", "secondary", UiKit.SM, 68)
	imp_btn.name = "ImportCodeButton"
	imp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui")
		var r := AuthService.import_transfer_code(code_input.text)
		if bool(r.get("ok", false)):
			finish_after_auth.call(str(r.get("message", "Transfer code imported!")), UiKit.GOOD)
		else:
			feedback_lbl.text = str(r.get("message", "Invalid transfer code."))
			feedback_lbl.add_theme_color_override("font_color", UiKit.DANGER)
			feedback_lbl.visible = true)
	tx_row.add_child(imp_btn)
