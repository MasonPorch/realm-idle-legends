extends Node
## Audio + haptics. Three buses (Master / Music / SFX) are created at runtime so the mix
## works without a bus-layout resource; volumes come from the Settings autoload.
## SFX use a small player pool with a per-key throttle so rapid taps never stack into noise.

const SFX := {
	"tap": "res://assets/audio/sfx_tap.ogg",
	"shield": "res://assets/audio/sfx_shield.ogg",   # Tap on a boss during its entrance banner
	"hit": "res://assets/audio/sfx_hit.ogg",
	"crit": "res://assets/audio/sfx_crit.ogg",
	"coin": "res://assets/audio/sfx_coin.ogg",
	"upgrade": "res://assets/audio/sfx_upgrade.ogg",
	"claim": "res://assets/audio/sfx_claim.ogg",
	"ui": "res://assets/audio/sfx_ui_click.ogg",
	"defeat": "res://assets/audio/sfx_defeat.ogg",
	"levelup": "res://assets/audio/sfx_levelup.ogg",
	"error": "res://assets/audio/sfx_error.ogg",
	"open": "res://assets/audio/sfx_open.ogg",
	"close": "res://assets/audio/sfx_close.ogg",
	"toggle": "res://assets/audio/sfx_toggle.ogg",
	"tab": "res://assets/audio/sfx_tab.ogg",
	"summon": "res://assets/audio/sfx_summon.ogg",
	"equip": "res://assets/audio/sfx_equip.ogg",
	"hurt": "res://assets/audio/sfx_hurt.ogg",
	"salvage": "res://assets/audio/sfx_salvage.ogg",
	"boss": "res://assets/audio/sfx_boss_horn.ogg",
	"ascend": "res://assets/audio/sfx_ascend.ogg",
	"meteor": "res://assets/audio/sfx_meteor.ogg",
	"drop": "res://assets/audio/sfx_drop.ogg",
	"enrage": "res://assets/audio/sfx_enrage.ogg",
	"streak": "res://assets/audio/sfx_streak.ogg",
	"stinger": "res://assets/audio/sfx_stinger.ogg",
	"kill": "res://assets/audio/sfx_kill.ogg",
	"slash": "res://assets/audio/sfx_slash.ogg",
}
## Per-key mix trims (dB) and minimum retrigger interval (seconds).
const TRIM := {"tap": -6.0, "hit": -8.0, "coin": -9.0, "hurt": -6.0, "ui": -4.0, "tab": -5.0, "boss": -2.0, "enrage": -1.0, "streak": -3.0, "stinger": -2.0, "kill": -7.0, "slash": -5.0}
const THROTTLE := {"tap": 0.05, "shield": 0.12, "hit": 0.09, "coin": 0.12, "crit": 0.08, "hurt": 0.25, "drop": 0.2, "enrage": 1.0, "streak": 0.5, "stinger": 2.0, "kill": 0.08, "slash": 0.15}

## Title and combat use Pascal Belisle's Gothicvania loops (credit required, see
## docs/ATTRIBUTION.md); dungeons keep the procedural "Deep Halls" loop. "realm" is an
## alias for the combat loop.
const MUSIC := {
	"title": "res://assets/audio/music_gothic_town.ogg",
	"combat": "res://assets/audio/music_gothic_cemetery.ogg",
	"realm": "res://assets/audio/music_gothic_cemetery.ogg",
	"deep": "res://assets/audio/music_deep_halls.ogg",
}
const SFX_POOL := 8

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_i: int = 0
var _cache: Dictionary = {}
var _last_play: Dictionary = {}
var _current_music: String = ""
var _fade: Tween
var plays_total: int = 0      # read by tests
## Headless runs (CI / tests) have no audio device; skip actual playback so the dummy
## driver never holds stream playbacks at shutdown. All bookkeeping still runs.
var _silent: bool = DisplayServer.get_name() == "headless"
var throttled_total: int = 0  # read by tests
## Browsers only allow audio after a user gesture. On web, music requested before the first
## tap/click/key is remembered and started on that gesture. Tests flip web_mode directly.
var web_mode: bool = OS.has_feature("web")
var audio_unlocked: bool = not OS.has_feature("web")
var pending_music: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	add_child(_music_player)
	for i in SFX_POOL:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx_%d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)
	Settings.changed.connect(_on_setting)
	apply_volumes()

static func _ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func _on_setting(key: String) -> void:
	if key.ends_with("_volume") or key == "muted":
		apply_volumes()

func _input(event: InputEvent) -> void:
	if audio_unlocked:
		return
	if (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) and event.is_pressed():
		unlock_audio()

## First user gesture on web: the browser lets audio start, so play what was requested.
func unlock_audio() -> void:
	if audio_unlocked:
		return
	audio_unlocked = true
	if pending_music != "":
		var which: String = pending_music
		pending_music = ""
		play_music(which)

func is_muted() -> bool:
	return bool(Settings.get_value("muted"))

static func _vol_db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)

func apply_volumes() -> void:
	var m: float = float(Settings.get_value("master_volume"))
	var mu: float = float(Settings.get_value("music_volume"))
	var s: float = float(Settings.get_value("sfx_volume"))
	var mi: int = AudioServer.get_bus_index("Master")
	var mui: int = AudioServer.get_bus_index("Music")
	var si: int = AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_volume_db(mi, _vol_db(m))
	# Mute silences everything without touching the saved volume levels.
	AudioServer.set_bus_mute(mi, m <= 0.001 or is_muted())
	# Music sits under SFX in the mix.
	AudioServer.set_bus_volume_db(mui, _vol_db(mu) - 6.0)
	AudioServer.set_bus_mute(mui, mu <= 0.001)
	AudioServer.set_bus_volume_db(si, _vol_db(s))
	AudioServer.set_bus_mute(si, s <= 0.001)
	if not _silent and audio_unlocked and _music_player != null and mu > 0.001 and m > 0.001 and _current_music != "" and not _music_player.playing:
		_music_player.play()

func _exit_tree() -> void:
	# Release streams explicitly so nothing is reported as leaked at shutdown.
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if _music_player != null:
		_music_player.stop()
		_music_player.stream = null
	for p in _sfx_players:
		p.stop()
		p.stream = null
	_cache.clear()

func bus_db(bus_name: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus_name))

func _load_stream(path: String, loop: bool) -> AudioStream:
	var key: String = path + ("#L" if loop else "")
	if _cache.has(key):
		return _cache[key] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	if stream != null:
		_cache[key] = stream
	return stream

func play_music(which: String = "combat") -> void:
	if not audio_unlocked:
		pending_music = which
		return
	var path: String = str(MUSIC.get(which, MUSIC["combat"]))
	if _current_music == path and _music_player.playing:
		return
	var stream: AudioStream = _load_stream(path, true)
	if stream == null:
		return
	_current_music = path
	if _silent:
		return
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if _music_player.playing:
		_fade = create_tween()
		_fade.tween_property(_music_player, "volume_db", -40.0, 0.8)
		_fade.tween_callback(func() -> void:
			_music_player.stream = stream
			_music_player.play())
		_fade.tween_property(_music_player, "volume_db", 0.0, 1.2)
	else:
		_music_player.stream = stream
		_music_player.volume_db = 0.0
		_music_player.play()

func current_music() -> String:
	return _current_music

func play_sfx(key: String, pitch_var: float = 0.05) -> void:
	if not SFX.has(key):
		return
	if float(Settings.get_value("sfx_volume")) <= 0.001 or float(Settings.get_value("master_volume")) <= 0.001 or is_muted():
		return
	if not audio_unlocked:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var gap: float = float(THROTTLE.get(key, 0.03))
	if now - float(_last_play.get(key, -10.0)) < gap:
		throttled_total += 1
		return
	_last_play[key] = now
	var stream: AudioStream = _load_stream(str(SFX[key]), false)
	if stream == null:
		return
	plays_total += 1
	if _silent:
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_i]
	_sfx_i = (_sfx_i + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = float(TRIM.get(key, 0.0))
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()

## Haptics: only when the setting is on and the device supports it. Requires the
## VIBRATE permission (enabled in export_presets.cfg).
func haptic(ms: int) -> void:
	if not bool(Settings.get_value("haptics")):
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(clampi(ms, 10, 80))

func haptic_light() -> void:
	haptic(15)

func haptic_medium() -> void:
	haptic(30)

func haptic_heavy() -> void:
	haptic(55)
