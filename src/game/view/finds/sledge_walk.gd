class_name SledgeWalk
extends ViewLayer
## Somebody from the ice pulls a sledge through the yard, once in the morning and back in the
## afternoon.

const MASTER: String = "finds/researcher"
const SLEDGE: String = "finds/research_sledge"
const HOURS: PackedFloat32Array = [10.0, 14.0, 17.0]
const RIM: float = 0.5
const BEHIND: Vector2 = Vector2(-1.08, 0.0)

var told: Dictionary = {}

var _airport: Airport
var _figures: Figures
var _master: Figure
## Both ends of the way.
var _ends: PackedVector2Array = PackedVector2Array()
var _walked: int = 0


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	var court: Rect2 = _airport.court()
	# Guests stay one field away from the rim, so this way is free.
	var z: float = court.position.y + RIM
	_ends = [Vector2(court.position.x + 1.6, z), Vector2(court.end.x - 1.6, z)]
	_figures = Figures.inside(
		AABB(
			Vector3(court.position.x, -1.0, court.position.y),
			Vector3(court.size.x, 3.0, court.size.y)
		)
	)
	add_child(_figures)
	_figures.add_model(MASTER, 1)
	_figures.add_model(SLEDGE, 1)
	_master = _figures.take(MASTER)
	_master.level = CourtView.LEVEL
	_master.has_case = false
	_master.friend = _figures.take(SLEDGE)
	_master.friend_away = BEHIND
	_start()


func handle(event: Dictionary) -> void:
	if event["type"] == "day_started":
		_start()


func move(moment: ViewMoment) -> void:
	if moment.seconds <= 0.0:
		return
	_figures.pass_time(moment.seconds)
	if not _airport.is_day() or _walked >= HOURS.size():
		return
	if _airport.now() < FindsView.seconds_at(_airport, HOURS[_walked] * 60.0):
		return
	_walked += 1
	var way: PackedVector2Array = [_ends[_walked % 2]]
	_figures.walk(_master, way, _figures.clock)


func _start() -> void:
	_walked = 0
	_master.place(_ends[0], 0.0, _figures.clock)
	_figures.show_figure(_master)
