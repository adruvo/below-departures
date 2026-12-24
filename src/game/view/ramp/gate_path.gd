class_name GatePath
extends RefCounted
## The way of the people from the hall to the door of a plane: out of the booth, along the line, up
## the stairs. The same way is in ramp_people.gdshader. Counted from the column of the stand.

const DOOR_OF_HALL: Vector2 = Vector2(1.55, -2.72)
const BEND: Vector2 = Vector2(2.62, -3.05)
## From the door of a plane down the stairs.
const DOWN: Vector2 = Vector2(0.82, 0.572)
## The stairs along that way: their middle, where the steps begin and where they end.
const STAIRS: float = 0.72
const FOOT: float = 1.9
const DECK: float = 0.55
## The stairs as they were made are this high.
const DECK_HEIGHT: float = 1.22
## So far aside they wait for the next plane.
const ASIDE: Vector2 = Vector2(0.24, 0.95)

var door: Vector2
var foot: Vector2
var deck: Vector2
var height: float
var to_foot: float
var to_door: float


static func to(model: String) -> GatePath:
	var path: GatePath = GatePath.new()
	var from_middle: Vector3 = RampPlaces.door_of(model)
	path.door = Vector2(from_middle.x, RampPlaces.PLANE + from_middle.y)
	path.foot = path.door + DOWN * FOOT
	path.deck = path.door + DOWN * DECK
	path.height = from_middle.z
	path.to_foot = DOOR_OF_HALL.distance_to(BEND) + BEND.distance_to(path.foot)
	path.to_door = path.to_foot + path.foot.distance_to(path.door)
	return path


## The stairs, `share` of the way from where they wait to the plane.
func stairs(column: float, share: float) -> Transform3D:
	var at: Vector2 = door + DOWN * STAIRS + ASIDE * (1.0 - share)
	var basis: Basis = Basis(Vector3.UP, atan2(DOWN.y, -DOWN.x))
	basis.y *= height / DECK_HEIGHT
	return Transform3D(basis, Vector3(column + at.x, RampPlaces.LEVEL, at.y))
