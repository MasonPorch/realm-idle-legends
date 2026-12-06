extends Control
## Kill reward: coins pop out of the defeated enemy and fly into the gold chip.
## One Control draws a fixed pool of coin sprites, so a kill creates no nodes.

signal coin_landed

const TEX_PATH := "res://assets/sprites/realm/ui/coin.png"
const POOL := 12
const PIX := 3.0            # whole-number scale for the 11x11 pixel coin
const BURST := 0.2          # seconds of pop-out before homing
const FLY := 0.48           # seconds of flight to the chip

var _tex: Texture2D
var _from := PackedVector2Array()
var _burst := PackedVector2Array()
var _to := PackedVector2Array()
var _t := PackedFloat32Array()
var _alive := PackedByteArray()
var active: int = 0
var launched_total: int = 0   # tests read these
var landed_total: int = 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex = load(TEX_PATH)
	_from.resize(POOL)
	_burst.resize(POOL)
	_to.resize(POOL)
	_t.resize(POOL)
	_alive.resize(POOL)
	set_process(false)

## from / to are canvas (global) positions. delay: seconds before the first coin appears
## (lets the enemy's death burst play first).
func launch(from: Vector2, to: Vector2, count: int, delay: float = 0.0) -> void:
	var lf: Vector2 = from - global_position
	var lt: Vector2 = to - global_position
	for k in mini(count, POOL):
		var i: int = _free_slot()
		_from[i] = lf + Vector2(randf_range(-14, 14), randf_range(-10, 10))
		var ang: float = randf_range(-PI * 0.85, -PI * 0.15)
		_burst[i] = _from[i] + Vector2(cos(ang), sin(ang)) * randf_range(50.0, 110.0)
		_to[i] = lt
		_t[i] = -maxf(delay, 0.0) - 0.045 * float(k)
		if _alive[i] == 0:
			active += 1
		_alive[i] = 1
		launched_total += 1
	set_process(active > 0)

func _free_slot() -> int:
	var oldest: int = 0
	for i in POOL:
		if _alive[i] == 0:
			return i
		if _t[i] > _t[oldest]:
			oldest = i
	return oldest

func _process(delta: float) -> void:
	for i in POOL:
		if _alive[i] == 0:
			continue
		_t[i] += delta
		if _t[i] >= BURST + FLY:
			_alive[i] = 0
			active -= 1
			landed_total += 1
			coin_landed.emit()
	if active <= 0:
		active = 0
		set_process(false)
	queue_redraw()

func _pos(i: int) -> Vector2:
	var t: float = _t[i]
	if t < BURST:
		var a: float = ease(clampf(t / BURST, 0.0, 1.0), 0.35)
		return _from[i].lerp(_burst[i], a)
	var u: float = ease(clampf((t - BURST) / FLY, 0.0, 1.0), 2.2)
	var ctrl := Vector2(_burst[i].x, minf(_burst[i].y, _to[i].y) - 40.0)
	var p0: Vector2 = _burst[i].lerp(ctrl, u)
	var p1: Vector2 = ctrl.lerp(_to[i], u)
	return p0.lerp(p1, u)

func _draw() -> void:
	if _tex == null:
		return
	var tw: float = float(_tex.get_width())
	var th: float = float(_tex.get_height())
	for i in POOL:
		if _alive[i] == 0 or _t[i] < 0.0:
			continue
		var near_end: bool = _t[i] > BURST + FLY * 0.8
		var sc: float = PIX - (1.0 if near_end else 0.0)
		var p: Vector2 = _pos(i)
		var r := Rect2(Vector2(roundf(p.x - tw * sc * 0.5), roundf(p.y - th * sc * 0.5)), Vector2(tw * sc, th * sc))
		draw_texture_rect(_tex, r, false)
