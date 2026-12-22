class_name FirstWay
extends RefCounted
## Where the first belt of an airport will run: from its first check-in opening downstairs to the
## built gate next to it. The first look of the player goes there, and nothing stands in that way.

## Free fields on both sides of the belt.
const ROOM: int = 1
## So many fields before the gate the way turns, when it comes from the south.
const TURN: int = 2

var opening: Vector2i
var gate: Vector2i
## True for an opening in the south: the way goes north first.
var is_from_south: bool = false


static func of(airport: Airport) -> FirstWay:
	var way: FirstWay = FirstWay.new()
	for source: int in airport.source_count():
		if Floors.of(airport.source_cell(source)) == 0 and not airport.is_hatch(source):
			way.opening = airport.source_cell(source)
			way.is_from_south = airport.outwards(source) == Vector2.DOWN
			break
	var built: PackedByteArray = airport.sim.built_stands()
	way.gate = airport.chute_cell(built.find(1))
	for stand: int in airport.stand_count():
		if built[stand] == 0:
			continue
		var cell: Vector2i = airport.chute_cell(stand)
		if absi(cell.x - way.opening.x) < absi(way.gate.x - way.opening.x):
			way.gate = cell
	return way


## The two legs of the way with the room beside them.
func legs() -> Array[Rect2i]:
	var corner: Vector2i = Vector2i(gate.x, opening.y)
	if is_from_south:
		corner = Vector2i(opening.x, gate.y + TURN)
	return [_leg(opening, corner), _leg(corner, gate)]


## Both ends and what lies between them.
func area() -> Rect2:
	return Rect2(_leg(opening, gate).grow(-ROOM))


static func _leg(from: Vector2i, to: Vector2i) -> Rect2i:
	var leg: Rect2i = Rect2i(from, Vector2i.ZERO).expand(to)
	return Rect2i(leg.position, leg.size + Vector2i.ONE).grow(ROOM)
