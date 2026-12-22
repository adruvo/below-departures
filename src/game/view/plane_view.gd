class_name PlaneView
extends Node3D
## One plane: comes in along the taxiway, stands with its nose to the terminal, is pushed back
## and rolls away. Which model it is depends on how many bags it takes.

enum State { ARRIVING, PARKED, LEAVING, GONE }

const LEVEL: float = DayLight.LEVEL
const TAXIWAY: float = -17.0
const NOSE_GAP: float = 6.2
const ROLL_SPEED: float = 7.5
const START: float = 24.0
const JUMBO_BAGS: int = 80
const JET_BAGS: int = 40

var state: State = State.ARRIVING

var _route: Curve3D = Curve3D.new()
var _travelled: float = 0.0
var _propellers: Array[MeshInstance3D] = []
var _stand_x: float
var _backwards: float = 0.0
var _body: MeshInstance3D


static func create(stand_x: float, bags: int, color: Color, parked: bool) -> PlaneView:
	var plane: PlaneView = PlaneView.new()
	plane._stand_x = stand_x
	var model: String = "plane_prop"
	if bags >= JUMBO_BAGS:
		model = "plane_jumbo"
	elif bags >= JET_BAGS:
		model = "plane_jet"
	plane._body = Prop.single(plane, model, Vector3.ZERO, 0.0)
	Prop.paint(plane._body, color)
	if model == "plane_prop":
		for side: float in [-1.25, 1.25]:
			plane._propellers.append(Prop.single(plane, "propeller", Vector3(1.24, 1.86, side)))
	plane._route = plane._way_in()
	if parked:
		plane._travelled = plane._route.get_baked_length()
		plane.state = State.PARKED
	plane._place()
	return plane


func leave() -> void:
	if state == State.LEAVING:
		return
	state = State.LEAVING
	_route = _way_out()
	_travelled = 0.0


## Where the loader brings the bags.
func cargo_door() -> Vector3:
	return _body.global_transform * Vector3(1.3, 0.98, 0.75)


func roll(seconds: float) -> void:
	var spinning: float = 0.0 if state == State.PARKED else 1.0
	for propeller: MeshInstance3D in _propellers:
		propeller.rotate_x(seconds * 26.0 * spinning)
	if state == State.PARKED or state == State.GONE:
		return
	var length: float = _route.get_baked_length()
	var left: float = length - _travelled
	# Brakes softly before the stand, speeds up softly when it leaves.
	var ease_in: float = clampf(left / 7.0, 0.12, 1.0) if state == State.ARRIVING else 1.0
	var ease_out: float = (
		clampf(0.15 + _travelled / 8.0, 0.0, 1.6) if state == State.LEAVING else 1.0
	)
	_travelled = minf(_travelled + ROLL_SPEED * ease_in * ease_out * seconds, length)
	if _travelled >= length - 0.02:
		state = State.PARKED if state == State.ARRIVING else State.GONE
	_place()


func _place() -> void:
	var at: Vector3 = _route.sample_baked(_travelled, true)
	var ahead: Vector3 = _route.sample_baked(_travelled + 0.4, true)
	var behind: Vector3 = _route.sample_baked(maxf(_travelled - 0.4, 0.0), true)
	position = at
	var way: Vector3 = ahead - behind
	if state == State.LEAVING and _travelled < _backwards:
		way = -way
	if way.length() > 0.01:
		rotation.y = atan2(-way.z, way.x)


## From the east along the taxiway, then a quarter turn into the stand.
func _way_in() -> Curve3D:
	var stop: Vector3 = Vector3(_stand_x, LEVEL, -NOSE_GAP)
	var turn: float = 5.0
	var curve: Curve3D = Curve3D.new()
	curve.add_point(Vector3(_stand_x + START, LEVEL, TAXIWAY))
	curve.add_point(
		Vector3(_stand_x + turn, LEVEL, TAXIWAY), Vector3.ZERO, Vector3(-turn * 0.6, 0, 0)
	)
	curve.add_point(
		Vector3(_stand_x, LEVEL, TAXIWAY + turn), Vector3(0, 0, -turn * 0.6), Vector3.ZERO
	)
	curve.add_point(stop)
	return curve


## Pushed back onto the taxiway with the tail to the east, then off to the west.
func _way_out() -> Curve3D:
	var curve: Curve3D = Curve3D.new()
	var turn: float = 5.0
	curve.add_point(Vector3(_stand_x, LEVEL, -NOSE_GAP))
	curve.add_point(
		Vector3(_stand_x, LEVEL, TAXIWAY + turn), Vector3.ZERO, Vector3(0, 0, -turn * 0.6)
	)
	curve.add_point(
		Vector3(_stand_x + turn, LEVEL, TAXIWAY), Vector3(-turn * 0.6, 0, 0), Vector3.ZERO
	)
	_backwards = curve.get_baked_length()
	curve.add_point(Vector3(_stand_x - START - 10.0, LEVEL, TAXIWAY))
	return curve
