class_name FloorBook
extends RefCounted
## Who is on which field of a floor when, for everybody on the way. A way is only taken when nobody
## else is there at that time, so people never walk through each other.

const BEAT: float = 0.25
## So much room somebody needs around the middle. Two of them never come closer than this.
const ROOM: float = 0.25

var _taken: Dictionary[Vector3i, int] = {}
## What was written for each beat, to forget it when that is over.
var _written: Dictionary[int, PackedVector3Array] = {}
var _done: int = 0


## Whether `who` can go along `way` from `start` on without meeting anybody. Writes it down if so.
func take(who: int, from: Vector2, way: PackedVector2Array, start: float) -> bool:
	var fields: PackedVector3Array = _fields_of(from, way, start)
	for field: Vector3 in fields:
		if _taken.get(Vector3i(field), who) != who:
			return false
	for field: Vector3 in fields:
		_taken[Vector3i(field)] = who
		var beat: int = int(field.z)
		if not _written.has(beat):
			_written[beat] = PackedVector3Array()
		_written[beat].append(field)
	return true


## Forgets what is over.
func pass_to(now: float) -> void:
	var beat: int = floori(now / BEAT) - 1
	while _done < beat:
		_done += 1
		if _written.has(_done):
			for field: Vector3 in _written[_done]:
				_taken.erase(Vector3i(field))
			_written.erase(_done)


func _fields_of(from: Vector2, way: PackedVector2Array, start: float) -> PackedVector3Array:
	var fields: PackedVector3Array = PackedVector3Array()
	var time: float = start
	var here: Vector2 = from
	for goal: Vector2 in way:
		var long: float = here.distance_to(goal)
		var steps: int = ceili(long / (Figure.SPEED * BEAT))
		for step: int in steps + 1:
			var share: float = step / float(maxi(steps, 1))
			_add(fields, here.lerp(goal, share), time + share * long / Figure.SPEED)
		time += long / Figure.SPEED
		here = goal
	return fields


## The fields that somebody at `spot` touches, in this beat and the ones beside it.
func _add(fields: PackedVector3Array, spot: Vector2, time: float) -> void:
	var first: Vector2 = (spot - Vector2.ONE * ROOM).floor()
	var last: Vector2 = (spot + Vector2.ONE * ROOM).floor()
	var beat: float = floorf(time / BEAT)
	for x: int in range(int(first.x), int(last.x) + 1):
		for y: int in range(int(first.y), int(last.y) + 1):
			fields.append(Vector3(x, y, beat))
			fields.append(Vector3(x, y, beat + 1.0))
