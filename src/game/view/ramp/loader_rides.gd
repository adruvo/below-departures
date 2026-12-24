class_name LoaderRides
extends Node3D
## Bags on their way up a loader and into a plane.

const POOL: int = 48
const SPEED: float = 2.1
## The belt of the loader in its own space.
const FOOT: Vector3 = Vector3(-1.25, 0.57, 0.0)
const TOP: Vector3 = Vector3(1.1, 0.99, 0.0)


class Ride:
	## Foot of the loader, its top, the cargo door.
	var way: PackedVector3Array
	var gone: float = 0.0
	var bag: int
	var color: Color


var _rides: Array[Ride] = []
## One per kind of bag.
var _bags: Array[MultiMesh] = []


func set_up() -> void:
	for kind: String in SimWorld.bag_kinds():
		var bags: MultiMesh = MultiMesh.new()
		bags.transform_format = MultiMesh.TRANSFORM_3D
		bags.use_colors = true
		bags.use_custom_data = true
		bags.mesh = ModelLibrary.mesh(ModelLibrary.BAGS, kind)
		bags.instance_count = POOL
		bags.visible_instance_count = 0
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = bags
		node.material_override = Materials.bag()
		node.custom_aabb = AABB(
			Vector3(-5.0, RampPlaces.LEVEL - 1.0, -20.0), Vector3(200.0, 6.0, 24.0)
		)
		add_child(node)
		_bags.append(bags)


## `flag` is the color of the flight with the symbol and the coat of the bag.
## Down again when it `returns`.
func start(column: float, door: Vector3, bag: int, flag: Color, returns: bool = false) -> void:
	if _rides.size() >= POOL:
		return
	var loader: Transform3D = Prop.turned(
		RampPlaces.LOADER + Vector3(column, 0.0, 0.0), RampPlaces.LOADER_TURN
	)
	var ride: Ride = Ride.new()
	ride.way = [loader * FOOT, loader * TOP, door]
	if returns:
		ride.way.reverse()
	ride.color = flag
	ride.bag = bag
	_rides.append(ride)


func clear() -> void:
	_rides.clear()


func move(seconds: float) -> void:
	for index: int in range(_rides.size() - 1, -1, -1):
		var ride: Ride = _rides[index]
		ride.gone += seconds * SPEED
		var here: float = ride.way[0].distance_to(ride.way[1])
		if ride.way.size() > 2 and ride.gone >= here:
			ride.gone -= here
			ride.way.remove_at(0)
		elif ride.gone >= here:
			_rides.remove_at(index)
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(_bags.size())
	for ride: Ride in _rides:
		var along: Vector3 = (ride.way[1] - ride.way[0]).normalized()
		var tilt: Basis = Basis(Vector3.BACK, asin(along.y))
		var basis: Basis = Basis(Vector3.UP, atan2(-along.z, along.x)) * tilt
		var bags: MultiMesh = _bags[ride.bag]
		var index: int = counts[ride.bag]
		bags.set_instance_transform(index, Transform3D(basis, ride.way[0] + along * ride.gone))
		bags.set_instance_color(index, ride.color)
		bags.set_instance_custom_data(index, Color(0.0, 0.0, 0.0, 0.0))
		counts[ride.bag] += 1
	for kind: int in _bags.size():
		_bags[kind].visible_instance_count = counts[kind]
