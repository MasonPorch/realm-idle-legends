extends Node
## On-device, anonymous, aggregate counters (funnel + feature use + errors).
## Nothing here is ever transmitted: there is no network code in this project. Players can
## view the numbers and clear them in Settings > Privacy & data, or switch them off.
## Stored in user://local_stats.json, separate from the save.

const PATH := "user://local_stats.json"
const MAX_KEYS := 200

var counters: Dictionary = {}
var path_override: String = ""
var _session_start_ms: int = 0
var _dirty: bool = false
var _flush_t: float = 0.0

func _ready() -> void:
	_session_start_ms = Time.get_ticks_msec()
	_load()
	count("session_start")

func _path() -> String:
	return path_override if path_override != "" else PATH

func enabled() -> bool:
	var s: Node = get_node_or_null("/root/Settings")
	return s == null or bool(s.get_value("local_stats"))

func count(key: String, amount: int = 1) -> void:
	if not enabled():
		return
	if not counters.has(key) and counters.size() >= MAX_KEYS:
		return
	counters[key] = int(counters.get(key, 0)) + amount
	_dirty = true

func record_max(key: String, value: int) -> void:
	if not enabled():
		return
	if value > int(counters.get(key, 0)):
		counters[key] = value
		_dirty = true

func funnel(step: String) -> void:
	## One-time funnel marker (e.g. "ftue_tap", "first_boss").
	if not counters.has("funnel_" + step):
		count("funnel_" + step)

func error(kind: String) -> void:
	count("error_" + kind)

func _process(delta: float) -> void:
	_flush_t += delta
	if _flush_t >= 30.0:
		_flush_t = 0.0
		flush()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		end_session()

func end_session() -> void:
	var secs: int = int((Time.get_ticks_msec() - _session_start_ms) / 1000.0)
	if secs > 0:
		count("session_seconds_total", secs)
		record_max("session_seconds_longest", secs)
	_session_start_ms = Time.get_ticks_msec()
	flush()

func flush() -> void:
	if not _dirty:
		return
	_dirty = false
	var f: FileAccess = FileAccess.open(_path() + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(counters))
	f.close()
	DirAccess.rename_absolute(_path() + ".tmp", _path())

func _load() -> void:
	counters = {}
	if not FileAccess.file_exists(_path()):
		return
	var f: FileAccess = FileAccess.open(_path(), FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k in parsed.keys():
			if counters.size() >= MAX_KEYS:
				break
			counters[str(k)] = int(parsed[k])

func clear() -> void:
	counters = {}
	_dirty = false
	if FileAccess.file_exists(_path()):
		DirAccess.remove_absolute(_path())

func summary_lines() -> PackedStringArray:
	var keys: Array = counters.keys()
	keys.sort()
	var out: PackedStringArray = []
	for k in keys:
		out.append("%s: %d" % [str(k).capitalize(), int(counters[k])])   # "session_seconds_total" -> "Session Seconds Total"
	return out
