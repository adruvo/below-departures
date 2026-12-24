class_name Seats
extends RefCounted
## Where one can sit on the furniture, from content/seats.json: for every model its height and
## its places,
## each with x, z and where one looks in degrees.

const FILE: String = "res://content/seats.json"
## Height of a seat that is just right for the legs of a figure.
const HIP: float = 0.28

static var _known: Dictionary = {}


## The seats of a model that stands at `place`.
static func of(model: String, place: Transform3D) -> Array[HallPlace]:
	var seats: Array[HallPlace] = []
	var known: Dictionary = _read()
	if not known.has(model):
		return seats
	var entry: Dictionary = known[model]
	var size: float = place.basis.get_scale().x
	var turn: float = place.basis.get_euler().y
	for spot: Array in Fields.list(entry, "places"):
		var x: float = spot[0]
		var z: float = spot[1]
		var looks: float = spot[2]
		var at: Vector3 = place * Vector3(x, 0.0, z)
		var height: float = Fields.number(entry, "height") * size
		seats.append(HallPlace.seat(Vector2(at.x, at.z), turn + deg_to_rad(looks), height))
	return seats


static func count(model: String) -> int:
	var known: Dictionary = _read()
	if not known.has(model):
		return 0
	var entry: Dictionary = known[model]
	return Fields.list(entry, "places").size()


static func _read() -> Dictionary:
	if _known.is_empty():
		_known = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _known
