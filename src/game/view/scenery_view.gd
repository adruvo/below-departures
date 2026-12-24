class_name SceneryView
extends Node3D
## Single things of a look where they belong: `model`, `from`, `at`, `turn` and sometimes `size`,
## `up`, `paint` and `spin`. ApronView has one of these for what always stands outside, WorksView
## one for every work that was bought.

const LEVEL: float = DayLight.LEVEL

## Height of the highest thing over the floor it stands on.
var height: float = 0.0
## Things that turn all the time, and how many degrees a second.
var _turning: Dictionary[Node3D, float] = {}


## `width` is the size of the pit from west to east.
static func of(things: Array, width: float) -> SceneryView:
	var view: SceneryView = SceneryView.new()
	for thing: Dictionary in things:
		view._place(thing, width)
	return view


## The ground a thing covers, in fields.
static func area_of(thing: Dictionary, width: float) -> Rect2:
	var box: AABB = _stand(thing) * _box_of(thing)
	var at: Vector2 = AirportLook.place_of(thing, width)
	return Rect2(at.x + box.position.x, at.y + box.position.z, box.size.x, box.size.z)


## Where a thing stands and how it is turned.
static func place_of(thing: Dictionary, width: float) -> Transform3D:
	var at: Vector2 = AirportLook.place_of(thing, width)
	return _stand(thing).translated(Vector3(at.x, level_of(thing), at.y))


## The floor a thing stands on: upstairs, the strip beside the hall, or the yard in the open.
static func level_of(thing: Dictionary) -> float:
	match str(thing["from"]):
		"yard":
			return 0.0
		"court":
			return CourtView.LEVEL
	return LEVEL


## How high a thing reaches above the floor.
static func height_of(thing: Dictionary) -> float:
	var top: float = _stand(thing).basis.y.y * _box_of(thing).end.y
	return top + _up(thing)


func move(seconds: float) -> void:
	for thing: Node3D in _turning:
		thing.rotation_degrees.y += _turning[thing] * seconds


func _place(thing: Dictionary, width: float) -> void:
	var at: Vector2 = AirportLook.place_of(thing, width)
	var node: MeshInstance3D = Prop.single(
		self,
		str(thing["model"]),
		Vector3(at.x, level_of(thing) + _up(thing), at.y),
		Fields.number(thing, "turn")
	)
	if thing.has("size"):
		node.scale = Vector3.ONE * Fields.number(thing, "size")
	if thing.has("spin"):
		_turning[node] = Fields.number(thing, "spin")
	if thing.has("paint"):
		Prop.paint(node, Color(str(thing["paint"])))
	height = maxf(height, height_of(thing))


static func _stand(thing: Dictionary) -> Transform3D:
	var size: float = Fields.number(thing, "size") if thing.has("size") else 1.0
	return Prop.turned(Vector3.ZERO, Fields.number(thing, "turn"), size)


static func _box_of(thing: Dictionary) -> AABB:
	return ModelLibrary.building(str(thing["model"])).get_aabb()


static func _up(thing: Dictionary) -> float:
	return Fields.number(thing, "up") if thing.has("up") else 0.0
