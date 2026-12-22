class_name CrowdView
extends Node3D
## Passengers in the terminal: they walk in, stand at a desk until the belt takes their bag and
## walk on to the gates. How many there are follows the bags the simulation checks in.

const LEVEL: float = DayLight.LEVEL
const LOOKS: int = 6
const PER_LOOK: int = 9
const SPEED: float = 1.5
const GAP: float = 0.62
const DOOR_X: float = -12.5
const DESK_X: float = -2.2
const GATE_Z: float = -3.2
const HIDDEN: Transform3D = Transform3D(
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0.0, -50.0, 0.0)
)


class Walker:
	var look: int
	var instance: int
	var at: Vector2
	var facing: float = 0.0
	var line: int
	var leaving: bool = false
	var stride: float = 0.0


var _groups: Array[MultiMesh] = []
var _free: Array[Vector2i] = []
var _lines: Array[Array] = []
var _leaving: Array[Walker] = []
var _desks: PackedVector2Array = PackedVector2Array()
var _wanted: PackedInt32Array = PackedInt32Array()


func set_up(airport: Airport) -> void:
	for look: int in LOOKS:
		var places: Array[Transform3D] = []
		for instance: int in PER_LOOK:
			places.append(HIDDEN)
			_free.append(Vector2i(look, instance))
		_groups.append(Prop.many(self, "passenger_%d" % look, places))
	_free.shuffle()
	for source: int in airport.source_count():
		var middle: float = airport.source_cell(source).y + 0.5
		for side: float in [-1.0, 1.0]:
			var desk: Vector2 = Vector2(DESK_X, middle + side * 1.1)
			_desks.append(desk)
			var line: Array[Walker] = []
			_lines.append(line)
			_wanted.append(0)
			var node: MeshInstance3D = Prop.single(
				self, "desk", Vector3(desk.x + 0.9, LEVEL, desk.y), 180.0
			)
			Prop.paint(node, Palette.ACCENT)


## One bag of this hall went down: the first passenger is done.
func serve(source: int) -> void:
	var line: int = source * 2
	if _lines[line + 1].size() > _lines[line].size():
		line += 1
	if _lines[line].is_empty():
		return
	var walker: Walker = _lines[line].pop_front()
	walker.leaving = true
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
			_go(walker, goal, seconds)
	for index: int in range(_leaving.size() - 1, -1, -1):
		var walker: Walker = _leaving[index]
		var aisle: Vector2 = Vector2(DESK_X - 0.5, GATE_Z)
		_go(walker, aisle, seconds)
		if walker.at.distance_to(aisle) < 0.1:
			_groups[walker.look].set_instance_transform(walker.instance, HIDDEN)
			_free.append(Vector2i(walker.look, walker.instance))
			_leaving.remove_at(index)


func _enter(line: int) -> void:
	var walker: Walker = Walker.new()
	var place: Vector2i = _free.pop_front()
	walker.look = place.x
	walker.instance = place.y
	walker.line = line
	walker.at = Vector2(DOOR_X - _lines[line].size() * 0.4, _desks[line].y)
	_lines[line].append(walker)


func _go(walker: Walker, goal: Vector2, seconds: float) -> void:
	var way: Vector2 = goal - walker.at
	var step: float = minf(way.length(), SPEED * seconds)
	if step > 0.001:
		walker.at += way.normalized() * step
		walker.facing = lerp_angle(walker.facing, -way.angle(), minf(seconds * 10.0, 1.0))
		walker.stride += step * 7.0
	elif not walker.leaving:
		walker.facing = lerp_angle(walker.facing, 0.0, minf(seconds * 6.0, 1.0))
		walker.stride = 0.0
	var hop: float = absf(sin(walker.stride)) * 0.05
	var sway: Basis = (
		Basis(Vector3.UP, walker.facing) * Basis(Vector3.RIGHT, sin(walker.stride) * 0.06)
	)
	_groups[walker.look].set_instance_transform(
		walker.instance, Transform3D(sway, Vector3(walker.at.x, LEVEL + hop, walker.at.y))
	)
