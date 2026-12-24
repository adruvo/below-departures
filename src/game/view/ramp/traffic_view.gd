class_name TrafficView
extends Node3D
## What drives on the apron: one MultiMesh per model, each vehicle where the timetable has it now.

const MODELS: Dictionary[RampTrip.Kind, String] = {
	RampTrip.Kind.BUS: "ramp/bus",
	RampTrip.Kind.FUEL: "ramp/fuel_truck",
	RampTrip.Kind.FOOD: "ramp/food_truck",
	RampTrip.Kind.TRACTOR: "ramp/tractor",
}
## The parts of a train and where they are along it.
const TUG: String = "tug"
const TUG_AT: float = 2.27
const CART: String = "cart"
const CARTS_AT: PackedFloat32Array = [0.95, -0.55, -2.05]
const TRAIN_AXLES: float = 0.35
## The bar between a tractor and the nose wheel of a plane; the model is BAR_LENGTH long.
const BAR: String = "ramp/tow_bar"
const BAR_LENGTH: float = 0.62
const TRACTOR_FRONT: float = 0.63
## How far the nose wheel is before the middle of the plane.
const NOSE_WHEELS: Dictionary[String, float] = {
	"plane_jumbo": 3.1, "plane_jet": 2.75, "plane_prop": 2.15
}
## So many of each there is room for.
const POOL: int = 40

var _models: Dictionary[String, MultiMesh] = {}
var _counts: Dictionary[String, int] = {}
## Where each of them is already, so that whoever stands costs nothing.
var _placed: Dictionary[String, PackedVector3Array] = {}
var _table: RampTimetable
## The first trip that has not begun, and those that are under way.
var _next: int = 0
var _out: Array[RampTrip] = []


func set_up() -> void:
	for model: String in MODELS.values() + [TUG, CART, BAR]:
		var nowhere: Array[Transform3D] = []
		nowhere.resize(POOL)
		nowhere.fill(Prop.HIDDEN)
		_models[model] = Prop.many(self, model, nowhere)
		_models[model].visible_instance_count = 0
		var unknown: PackedVector3Array = PackedVector3Array()
		unknown.resize(POOL)
		_placed[model] = unknown


func follow(table: RampTimetable) -> void:
	_table = table
	_next = 0
	_out.clear()


func show_time(now: float) -> void:
	for model: String in _models:
		_counts[model] = 0
	if _table != null:
		_begin_trips(now)
		for trip: RampTrip in _out:
			if trip.kind == RampTrip.Kind.TRAIN:
				_put(TUG, trip.pose(now, TUG_AT, TRAIN_AXLES))
				for at: float in CARTS_AT:
					_put(CART, trip.pose(now, at, TRAIN_AXLES))
			else:
				_put(MODELS[trip.kind], trip.pose(now))
			if trip.kind == RampTrip.Kind.TRACTOR:
				_put_bar(trip, now)
	for model: String in _models:
		_models[model].visible_instance_count = _counts[model]


func _begin_trips(now: float) -> void:
	while _next < _table.trips.size() and _table.trips[_next].starts() <= now:
		_out.append(_table.trips[_next])
		_next += 1
	for index: int in range(_out.size() - 1, -1, -1):
		if _out[index].ends() <= now:
			_out.remove_at(index)


func _put(model: String, at: Vector3, stretch: float = 1.0) -> void:
	var place: int = _counts[model]
	if place >= POOL:
		return
	_counts[model] = place + 1
	if _placed[model][place] == at:
		return
	_placed[model][place] = at
	var basis: Basis = Basis(Vector3.UP, at.z)
	basis.x *= stretch
	_models[model].set_instance_transform(
		place, Transform3D(basis, Vector3(at.x, RampPlaces.LEVEL, at.y))
	)


func _put_bar(trip: RampTrip, now: float) -> void:
	var part: RampTrip.Part = trip.part(now)
	if part != RampTrip.Part.PUSH and part != RampTrip.Part.STAY:
		return
	var at: Vector3 = trip.pose(now)
	at.x += cos(at.z) * TRACTOR_FRONT
	at.y -= sin(at.z) * TRACTOR_FRONT
	var wheel: float = NOSE_WHEELS[trip.course.model]
	_put(BAR, at, (RampPlaces.TRACTOR - TRACTOR_FRONT - wheel) / BAR_LENGTH)
