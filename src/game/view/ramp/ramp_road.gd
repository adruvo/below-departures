class_name RampRoad
extends RefCounted
## The road around all stands, one way: east in front of the noses, back west behind the tails. A
## place on it is one number, how far along the road it is.

const CORNER: float = 2.4
## The road is measured once, so many times a field. Between two of these places it is straight.
const FINE: float = 8.0
const WEST: float = -1.0
## The connection in the east runs this far from the last stand.
const EAST_OF_LAST: float = 3.8

var length: float
var _east: float
## Where each straight piece starts, and how long it is: front, east, rear, west.
var _starts: PackedFloat32Array = PackedFloat32Array()
var _pieces: PackedFloat32Array = PackedFloat32Array()
var _spots: PackedVector2Array = PackedVector2Array()


static func around(last_column: float) -> RampRoad:
	var road: RampRoad = RampRoad.new()
	road._east = last_column + EAST_OF_LAST
	var wide: float = road._east - WEST - 2.0 * CORNER
	var deep: float = RampPlaces.FRONT_ROAD - RampPlaces.REAR_ROAD - 2.0 * CORNER
	for piece: float in [wide, deep, wide, deep]:
		road._starts.append(road.length)
		road._pieces.append(piece)
		road.length += piece + PI * 0.5 * CORNER
	for index: int in int(road.length * FINE) + 2:
		var at: Vector3 = road._point(index / FINE)
		road._spots.append(Vector2(at.x, at.y))
	return road


## The place in front of a stand, and the one behind it.
func in_front_of(x: float) -> float:
	return _starts[0] + x - WEST - CORNER


func behind(x: float) -> float:
	return _starts[2] + _east - CORNER - x


## The place on the road in the west that is so far north.
func down_west(z: float) -> float:
	return _starts[3] + z - RampPlaces.REAR_ROAD - CORNER


## x and z, and the heading: 0 is east, a quarter is north. `axles` is how far the wheels are from
## the middle: both pairs keep to the road, so a long vehicle cuts a corner like a real one.
func pose(along: float, axles: float = 0.0) -> Vector3:
	if axles > 0.0:
		var rear: Vector2 = _spot(along - axles)
		var front: Vector2 = _spot(along + axles)
		var middle: Vector2 = (rear + front) * 0.5
		return Vector3(middle.x, middle.y, atan2(rear.y - front.y, front.x - rear.x))
	return _point(along)


func _spot(along: float) -> Vector2:
	var at: float = fposmod(along, length) * FINE
	var index: int = int(at)
	return _spots[index].lerp(_spots[index + 1], at - index)


func _point(along: float) -> Vector3:
	var at: float = fposmod(along, length)
	var piece: int = 3
	while piece > 0 and at < _starts[piece]:
		piece -= 1
	var gone: float = at - _starts[piece]
	var heading: float = piece * PI * 0.5
	var bend: float = clampf((gone - _pieces[piece]) / CORNER, 0.0, PI * 0.5)
	var straight: float = minf(gone, _pieces[piece])
	var local: Vector2 = Vector2(straight + CORNER * sin(bend), CORNER * (1.0 - cos(bend)))
	# `local` is forward and left of the start of the piece.
	var forward: Vector2 = Vector2(cos(heading), -sin(heading))
	var left: Vector2 = Vector2(-sin(heading), -cos(heading))
	var place: Vector2 = _corner(piece) + forward * local.x + left * local.y
	return Vector3(place.x, place.y, heading + bend)


## How far it is from one place on to another.
func ahead(from: float, to: float) -> float:
	return fposmod(to - from, length)


func _corner(piece: int) -> Vector2:
	match piece:
		0:
			return Vector2(WEST + CORNER, RampPlaces.FRONT_ROAD)
		1:
			return Vector2(_east, RampPlaces.FRONT_ROAD - CORNER)
		2:
			return Vector2(_east - CORNER, RampPlaces.REAR_ROAD)
	return Vector2(WEST, RampPlaces.REAR_ROAD + CORNER)
