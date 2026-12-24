class_name RampPlaces
extends RefCounted
## Where everything belongs on the apron, in fields. A stand is 6 fields wide; its places count from
## the column of its gate, north is negative. From the building to the runway: the road in front of
## the noses, the stands, the road behind the tails, the taxiway.

const LEVEL: float = DayLight.LEVEL
const FRONT_ROAD: float = -1.1
const REAR_ROAD: float = -13.3
const TAXIWAY: float = -17.3
## The middle of a parked plane.
const PLANE: float = -8.1
## Radius of the turn from the taxiway into a stand.
const TURN: float = 5.0
## The loader leans towards the cargo door, left of the nose.
const LOADER: Vector3 = Vector3(-1.5, LEVEL, -5.0)
const LOADER_TURN: float = 72.0
const LOADMASTER: Vector3 = Vector3(-2.3, LEVEL, -4.6)
const POWER_UNIT: Vector3 = Vector3(-1.75, LEVEL, -2.5)
const NUMBER: Vector2 = Vector2(2.4, -1.95)
const MARSHALLER: Vector2 = Vector2(0.0, -2.5)
## Where people come up from the hall for this gate.
const BOOTH: Vector3 = Vector3(1.55, LEVEL, -2.3)
## Behind the wing on both sides: fuel at the west, food at the east.
const FUEL: Vector2 = Vector2(-1.9, -10.6)
const FOOD: Vector2 = Vector2(1.95, -10.7)
## The middle of the tractor in front of the nose of a plane, from the middle of the plane.
const TRACTOR: float = 5.3
const WHEEL_BLOCKS: Vector3 = Vector3(0.0, LEVEL, -4.75)
const CONES: Array[Vector3] = [
	Vector3(-2.75, LEVEL, -7.4), Vector3(2.75, LEVEL, -7.4), Vector3(0.0, LEVEL, -13.15)
]

## West of the stands. Its two doors look east, one to the front road and one from home.
const GARAGE: Vector3 = Vector3(-9.4, LEVEL, -2.2)


## From the middle of a plane to its door: half its width there, how far ahead, how high the sill.
static func door_of(model: String) -> Vector3:
	match model:
		"plane_jumbo":
			return Vector3(1.09, 2.6, 1.5)
		"plane_jet":
			return Vector3(0.89, 2.0, 1.21)
	return Vector3(0.7, 2.0, 0.98)


static func column(cell: Vector2i) -> float:
	return cell.x + 0.5
