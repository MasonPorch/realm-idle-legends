extends Node
## Player settings, stored separately from progress (user://settings.cfg) so a progress
## reset never wipes accessibility choices. Every setting here is wired to real behaviour
## and covered by tests/test_runner.gd.

signal changed(key: String)

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"master_volume": 0.9,
	"music_volume": 0.6,
	"sfx_volume": 0.8,
	"muted": false,             # One switch that silences music and effects
	"haptics": true,
	"screen_shake": true,
	"reduced_motion": false,
	"damage_numbers": true,
	"number_format": "short",   # "short" (1.2K, 3.4M, 5.6aa) or "scientific" (1.23e15)
	"text_size": 1,             # 0 = small, 1 = normal, 2 = large
	"local_stats": true,        # on-device anonymous counters (never transmitted)
	"buy_mode": 1,              # hero buy amount: 1, 10, or 0 = max
}
const TEXT_SCALES := [0.9, 1.0, 1.5]   # Large moves body text up to the 48 px tier

var values: Dictionary = DEFAULTS.duplicate()
var path_override: String = ""   # tests use a scratch file
var loaded_from_file: bool = false

func _ready() -> void:
	load_settings()

func _path() -> String:
	return path_override if path_override != "" else PATH

func load_settings() -> void:
	values = DEFAULTS.duplicate()
	loaded_from_file = false
	var cf := ConfigFile.new()
	if cf.load(_path()) == OK:
		loaded_from_file = true
		for k in DEFAULTS.keys():
			if cf.has_section_key("settings", k):
				values[k] = _validate(k, cf.get_value("settings", k))

func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in values.keys():
		cf.set_value("settings", k, values[k])
	var tmp: String = _path() + ".tmp"
	if cf.save(tmp) == OK:
		DirAccess.rename_absolute(tmp, _path())

func _validate(key: String, v: Variant) -> Variant:
	var d: Variant = DEFAULTS[key]
	match typeof(d):
		TYPE_FLOAT:
			if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
				return clampf(float(v), 0.0, 1.0)
			return d
		TYPE_BOOL:
			return bool(v) if typeof(v) == TYPE_BOOL else d
		TYPE_INT:
			if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
				return d
			if key == "text_size":
				return clampi(int(v), 0, 2)
			if key == "buy_mode":
				return int(v) if int(v) in [0, 1, 10] else 1
			return int(v)
		TYPE_STRING:
			if key == "number_format":
				return str(v) if str(v) in ["short", "scientific"] else d
			return str(v)
	return d

func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))

func set_value(key: String, v: Variant) -> void:
	if not DEFAULTS.has(key):
		push_warning("Unknown setting %s" % key)
		return
	var nv: Variant = _validate(key, v)
	if values.get(key) == nv:
		return
	values[key] = nv
	save_settings()
	changed.emit(key)

func text_scale() -> float:
	return TEXT_SCALES[clampi(int(values.get("text_size", 1)), 0, 2)]

func shake_enabled() -> bool:
	return bool(values.screen_shake) and not bool(values.reduced_motion)

func reset_to_defaults() -> void:
	values = DEFAULTS.duplicate()
	save_settings()
	for k in values.keys():
		changed.emit(k)

func migrate_from_legacy(save: Dictionary) -> void:
	## 2.x kept audio/haptics inside the progress save. Only used when no settings file exists.
	if loaded_from_file:
		return
	if save.has("settings_music"):
		values["music_volume"] = 0.0 if bool(save.get("settings_music_muted", false)) else clampf(float(save.get("settings_music", 0.6)), 0.0, 1.0)
	if save.has("settings_sfx"):
		values["sfx_volume"] = 0.0 if bool(save.get("settings_sfx_muted", false)) else clampf(float(save.get("settings_sfx", 0.8)), 0.0, 1.0)
	if save.has("settings_haptics"):
		values["haptics"] = bool(save.get("settings_haptics", true))
	save_settings()
	loaded_from_file = true
	for k in ["music_volume", "sfx_volume", "haptics"]:
		changed.emit(k)
