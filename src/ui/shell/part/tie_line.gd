class_name TieLine
extends Control
## The dotted line from a label to the machine it hangs on.

const STEP: float = 15.0
const DOT: float = 3.2
const RING: float = 46.0
const ARROW: float = 24.0

## The end is an arrow and stops before the thing.
var has_arrow: bool = false
## How far before its end the line stops.
var gap: float = RING

var _from: Vector2
var _to: Vector2


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Between two points of the screen. It is only drawn again when one of them has moved.
func tie(from: Vector2, to: Vector2) -> void:
	visible = true
	if from.distance_squared_to(_from) + to.distance_squared_to(_to) < 1.0:
		return
	_from = from
	_to = to
	queue_redraw()


func _draw() -> void:
	var way: Vector2 = _to - _from
	var length: float = way.length()
	if length < gap + STEP:
		return
	# A rope that hangs a little.
	var middle: Vector2 = (_from + _to) * 0.5 + Vector2(0.0, minf(length * 0.12, 60.0))
	var tip: Vector2 = _from
	var dots: int = floori(length / STEP)
	for dot: int in range(1, dots):
		var share: float = float(dot) / dots
		var at: Vector2 = _from.lerp(middle, share).lerp(middle.lerp(_to, share), share)
		if at.distance_to(_to) < gap:
			break
		draw_circle(at, DOT + 1.6, Color(Tokens.HINGE, 0.65), true, -1.0, true)
		draw_circle(at, DOT, Tokens.PAPER_KEY, true, -1.0, true)
		tip = at
	if has_arrow:
		_draw_arrow(tip, (_to - middle).normalized())


func _draw_arrow(tip: Vector2, way: Vector2) -> void:
	var points: PackedVector2Array = [
		tip - way.rotated(0.55) * ARROW, tip, tip - way.rotated(-0.55) * ARROW
	]
	draw_polyline(points, Color(Tokens.HINGE, 0.65), 9.0, true)
	draw_polyline(points, Tokens.PAPER_KEY, 6.0, true)
