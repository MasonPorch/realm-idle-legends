extends Node
## Versioned, atomic, backed-up saves.
##  - Write: JSON -> <save>.tmp (flushed) -> rename over <save> (atomic on Android/Linux).
##  - Envelope {"schema", "sha256", "payload"}: a bad checksum or unparsable file is rejected.
##  - Rotating backups .bak1-.bak3 (rotated at most every BACKUP_INTERVAL seconds).
##  - Load order: main -> bak1 -> bak2 -> bak3 -> legacy 2.x .bak; first valid wins.
##  - 2.x saves (plain dict, save_version 1-3) migrate through GameState.migrate_legacy().
##  - Saves on a timer, on important events (debounced) and on pause / focus loss / quit.

signal save_restored(from_backup: String)

const FILE_NAME := "realm_idle_save.json"
const SCHEMA := 6
const AUTOSAVE_INTERVAL := 15.0
const DEBOUNCE := 2.0
const BACKUP_INTERVAL := 300.0
const BACKUPS := 3

var dir_override: String = ""          # tests point this at a scratch folder
var last_load_source: String = ""       # "main", "bak1", ... or "" (new game)
var last_load_migrated: bool = false
var _timer: float = 0.0
var _dirty_t: float = -1.0
var _last_backup_ms: int = -1000000000
var _enabled: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func base_dir() -> String:
	return dir_override if dir_override != "" else "user://"

func path(suffix: String = "") -> String:
	return base_dir().path_join(FILE_NAME) + suffix

func set_enabled(v: bool) -> void:
	_enabled = v

func _process(delta: float) -> void:
	_timer += delta
	if _dirty_t >= 0.0:
		_dirty_t += delta
		if _dirty_t >= DEBOUNCE:
			save_game()
	elif _timer >= AUTOSAVE_INTERVAL:
		save_game()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST:
			save_game()
		NOTIFICATION_APPLICATION_RESUMED:
			var gs: Node = get_node_or_null("/root/GameState")
			if gs != null:
				gs.check_day()
				gs.compute_offline()

func request_save() -> void:
	if _dirty_t < 0.0:
		_dirty_t = 0.0

# ------------------------------------------------------------------ writing
static func _sanitize(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			var f: float = float(value)
			return 0.0 if (is_nan(f) or is_inf(f)) else f
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for k in value.keys():
				out[str(k)] = _sanitize(value[k])
			return out
		TYPE_ARRAY:
			var arr: Array = []
			for v in value:
				arr.append(_sanitize(v))
			return arr
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return null
	return value

func encode(payload: Dictionary) -> String:
	var body: String = JSON.stringify(_sanitize(payload))
	return JSON.stringify({"schema": SCHEMA, "sha256": body.sha256_text(), "payload": body})

func save_game() -> bool:
	_timer = 0.0
	_dirty_t = -1.0
	if not _enabled:
		return false
	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null:
		return false
	DirAccess.make_dir_recursive_absolute(base_dir())
	var text: String = encode(gs.to_dict())
	var ok: bool = write_atomic(path(), text)
	if ok and Time.get_ticks_msec() - _last_backup_ms >= int(BACKUP_INTERVAL * 1000.0):
		_rotate_backups()
	return ok

func write_atomic(target: String, text: String) -> bool:
	var tmp: String = target + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed to open temp file: %s" % error_string(FileAccess.get_open_error()))
		_count_error("save_open")
		return false
	f.store_string(text)
	f.flush()
	var write_err: Error = f.get_error()
	f.close()
	if write_err != OK:
		_count_error("save_write")
		return false
	# Verify what hit the disk before promoting it.
	if _read_text(tmp) != text:
		_count_error("save_verify")
		return false
	var err: Error = DirAccess.rename_absolute(tmp, target)
	if err != OK:
		# Some platforms refuse to rename over an existing file: remove then retry.
		DirAccess.remove_absolute(target)
		err = DirAccess.rename_absolute(tmp, target)
	if err != OK:
		_count_error("save_rename")
		return false
	return true

func _rotate_backups() -> void:
	_last_backup_ms = Time.get_ticks_msec()
	if not FileAccess.file_exists(path()):
		return
	for i in range(BACKUPS, 1, -1):
		var src: String = path(".bak%d" % (i - 1))
		if FileAccess.file_exists(src):
			var dst: String = path(".bak%d" % i)
			if FileAccess.file_exists(dst):
				DirAccess.remove_absolute(dst)
			DirAccess.rename_absolute(src, dst)
	var main_text: String = _read_text(path())
	if main_text != "":
		write_atomic(path(".bak1"), main_text)

func force_backup() -> void:
	_last_backup_ms = -1000000000
	_rotate_backups()

# ------------------------------------------------------------------ reading
func _read_text(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	var f: FileAccess = FileAccess.open(p, FileAccess.READ)
	if f == null:
		return ""
	var t: String = f.get_as_text()
	f.close()
	return t

func _parse_quiet(text: String) -> Variant:
	## JSON.parse_string() logs an engine error for bad input; a corrupt save is an
	## expected, handled case here, so parse through an instance instead.
	var j := JSON.new()
	if j.parse(text) != OK:
		return null
	return j.data

func decode(text: String) -> Dictionary:
	## Returns {} for anything unusable. Accepts the 3.0 envelope or a 2.x plain save.
	if text.strip_edges() == "":
		return {}
	var parsed: Variant = _parse_quiet(text)
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed
	if d.has("payload") and d.has("sha256"):
		var body: String = str(d.payload)
		if body.sha256_text() != str(d.sha256):
			return {}
		var inner: Variant = _parse_quiet(body)
		return inner if inner is Dictionary else {}
	# Legacy 2.x format: plain dictionary with save_version <= 3.
	if d.has("coins") or d.has("save_version"):
		return d
	return {}

func load_game() -> bool:
	last_load_source = ""
	last_load_migrated = false
	var candidates: Array = [["main", path()]]
	for i in range(1, BACKUPS + 1):
		candidates.append(["bak%d" % i, path(".bak%d" % i)])
	candidates.append(["legacy_bak", base_dir().path_join("realm_idle_save.bak")])
	var any_file: bool = false
	for c in candidates:
		if not FileAccess.file_exists(str(c[1])):
			continue
		any_file = true
		var d: Dictionary = decode(_read_text(str(c[1])))
		if d.is_empty():
			_count_error("load_corrupt_" + str(c[0]))
			continue
		apply_loaded(d)
		last_load_source = str(c[0])
		if last_load_source != "main":
			push_warning("Primary save unreadable; restored from %s" % last_load_source)
			save_restored.emit(last_load_source)
			save_game()
		return true
	if any_file:
		_count_error("load_all_corrupt")
	return false

func apply_loaded(d: Dictionary) -> void:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var v: int = int(d.get("save_version", 1)) if (typeof(d.get("save_version")) in [TYPE_INT, TYPE_FLOAT]) else 1
	if v < SCHEMA:
		gs.migrate_legacy(d)
		last_load_migrated = true
		var an: Node = get_node_or_null("/root/Analytics")
		if an != null:
			an.count("save_migrated_from_v%d" % v)
	else:
		gs.from_dict(d)

func reset_save() -> void:
	## Wipes progress (settings are kept - they live in Settings.gd).
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		if FileAccess.file_exists(path(suffix)):
			DirAccess.remove_absolute(path(suffix))
	var legacy: String = base_dir().path_join("realm_idle_save.bak")
	if FileAccess.file_exists(legacy):
		DirAccess.remove_absolute(legacy)
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		gs.reset_all()
	save_game()

func _count_error(kind: String) -> void:
	var an: Node = get_node_or_null("/root/Analytics")
	if an != null:
		an.error(kind)
