class_name CrowdView
extends Node3D
## Passengers in the terminal: they walk in, stand at a desk until the belt takes their bag and
## walk on to the gates. How many there are follows the bags the simulation checks in. Others are
## early and stroll between the benches and the windows.

const LEVEL: float = DayLight.LEVEL
const LOOKS: int = 6
const PER_LOOK: int = 9
const GAP: float = 0.62
const DOOR_X: float = -12.5
const DESK_X: float = -2.2
const GATE_Z: float = -3.2
const STROLLERS: int = 14
const HIDDEN: Transform3D = Transform3D(
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0.0, -50.0, 0.0)
)

var _groups: Array[MultiMesh] = []
var _free: Array[Vector2i] = []
var _lines: Array[Array] = []
var _leaving: Array[Walker] = []
var _strollers: Array[Walker] = []
var _spots: PackedVector2Array = PackedVector2Array()
var _desks: PackedVector2Array = PackedVector2Array()
var _wanted: PackedInt32Array = PackedInt32Array()


func set_up(airport: Airport, look: AirportLook) -> void:
	for person: int in LOOKS:
		var places: Array[Transform3D] = []
		for instance: int in PER_LOOK:
			places.append(HIDDEN)
			_free.append(Vector2i(person, instance))
		_groups.append(Prop.many(self, "passenger_%d" % person, places))
	_free.shuffle()
	for source: int in airport.source_count():
		var middle: float = Floors.flat(airport.source_cell(source)).y + 0.5
		for side: float in [-1.0, 1.0]:
			var desk: Vector2 = Vector2(DESK_X, middle + side * 1.1)
			_desks.append(desk)
			var line: Array[Walker] = []
			_lines.append(line)
			_wanted.append(0)
			var node: MeshInstance3D = Prop.single(
				self, "desk", Vector3(desk.x + 0.9, LEVEL, desk.y), 180.0
			)
			Prop.paint(node, look.color("desk"))
		for step: int in 4:
			_spots.append(Vector2(-4.0 - step * 2.3, middle + 2.7))
	for step: int in int(airport.size.y / 2.6):
		_spots.append(Vector2(DOOR_X + 0.6 + (step % 3) * 0.7, 1.4 + step * 2.4))
		_spots.append(Vector2(-3.0 - (step % 4) * 2.2, GATE_Z + 1.2 + (step % 2) * 0.9))
	for stroller: int in STROLLERS:
		var place: Vector2i = _free.pop_front()
		_strollers.append(Walker.create(place.x, place.y, _spots[stroller * 5 % _spots.size()]))


## One bag of this hall went down: the first passenger is done.
func serve(source: int) -> void:
	var line: int = source * 2
	if _lines[line + 1].size() > _lines[line].size():
		line += 1
	if _lines[line].is_empty():
		return
	var walker: Walker = _lines[line].pop_front()
	_leaving.append(walker)


## How many people want to stand in the hall of a source.
func set_demand(source: int, people: int) -> void:
	_wanted[source * 2] = int((people + 1) / 2.0)
	_wanted[source * 2 + 1] = int(people / 2.0)


## `seconds` that passed in the airport.
func walk(seconds: float) -> void:
	for line: int in _lines.size():
		while _lines[line].size() < mini(_wanted[line], 10) and not _free.is_empty():
			_enter(line)
		for place: int in _lines[line].size():
			var walker: Walker = _lines[line][place]
			var goal: Vector2 = _desks[line] - Vector2(place * GAP + 0.15, 0.0)
			if walker.go(goal, seconds):
				walker.turn(0.0, seconds)
			_show(walker)
	for index: int in range(_leaving.size() - 1, -1, -1):
		var walker: Walker = _leaving[index]
		var aisle: Vector2 = Vector2(DESK_X - 0.5, GATE_Z)
		var is_gone: bool = walker.go(aisle, seconds)
		_show(walker)
		if is_gone:
			_groups[walker.look].set_instance_transform(walker.instance, HIDDEN)
			_free.append(Vector2i(walker.look, walker.instance))
			_leaving.remove_at(index)
	for walker: Walker in _strollers:
		if walker.follow(seconds):
			walker.rest -= seconds
			if walker.rest <= 0.0:
				walker.rest = randf_range(2.0, 14.0)
				walker.way.append(_spots[randi() % _spots.size()])
		_show(walker)


func _enter(line: int) -> void:
	var place: Vector2i = _free.pop_front()
	var start: Vector2 = Vector2(DOOR_X - _lines[line].size() * 0.4, _desks[line].y)
	var walker: Walker = Walker.create(place.x, place.y, start)
	_lines[line].append(walker)


func _show(walker: Walker) -> void:
	_groups[walker.look].set_instance_transform(walker.instance, walker.pose(LEVEL))
