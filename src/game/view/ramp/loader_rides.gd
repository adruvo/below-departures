class_name LoaderRides
extends Node3D
## Bags on their way up a loader and into a plane.

const POOL: int = 48
const SPEED: float = 2.1
## From one bag to the next: a chute may give away several at once, the loader takes them in a row.
const APART: float = 0.98
## Who would wait longer than this is in the hold already.
const MOST_WAITING: float = 9.0
## Seconds that one which came back lies at the foot.
const LIES: float = 8.0
## The belt of the loader in its own space.
const FOOT: Vector3 = Vector3(-1.25, 0.57, 0.0)
const TOP: Vector3 = Vector3(1.1, 0.99, 0.0)


class Ride:
	## Foot of the loader, its top, the cargo door.
	var way: PackedVector3Array
	## Below zero while it waits for those before it.
	var gone: float = 0.0
	var column: float
	var returns: bool = false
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
	ride.column = column
	ride.returns = returns
	ride.gone = -_wait_for(ride)
	if ride.gone > -MOST_WAITING or returns:
		_rides.append(ride)


## How far the last one on the same loader has to go before this one may start.
func _wait_for(next: Ride) -> float:
	var wait: float = 0.0
	for ride: Ride in _rides:
		if ride.column != next.column:
			continue
		if ride.returns != next.returns:
			wait = maxf(wait, _length(ride) - ride.gone + APART)
		elif ride.way.size() > 2:
			wait = maxf(wait, APART - ride.gone)
	return wait


static func _length(ride: Ride) -> float:
	var length: float = 0.0
	for index: int in ride.way.size() - 1:
		length += ride.way[index].distance_to(ride.way[index + 1])
	return length


func clear() -> void:
	_rides.clear()


## How far each bag is on its part of the way, below zero while it waits.
func progress() -> Array[float]:
	var gone: Array[float] = []
	for ride: Ride in _rides:
		gone.append(ride.gone)
	return gone


func move(seconds: float) -> void:
	for index: int in range(_rides.size() - 1, -1, -1):
		var ride: Ride = _rides[index]
		ride.gone += seconds * SPEED
		var here: float = ride.way[0].distance_to(ride.way[1])
		if ride.way.size() > 2 and ride.gone >= here:
			ride.gone -= here
			ride.way.remove_at(0)
		elif ride.gone >= here + (LIES * SPEED if ride.returns else 0.0):
			_rides.remove_at(index)
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(_bags.size())
	for ride: Ride in _rides:
		if ride.gone < 0.0:
			continue
		var along: Vector3 = (ride.way[1] - ride.way[0]).normalized()
		var tilt: Basis = Basis(Vector3.BACK, asin(along.y))
		var basis: Basis = Basis(Vector3.UP, atan2(-along.z, along.x)) * tilt
		var bags: MultiMesh = _bags[ride.bag]
		var index: int = counts[ride.bag]
		bags.set_instance_transform(
			index,
			Transform3D(
				basis, ride.way[0] + along * minf(ride.gone, ride.way[0].distance_to(ride.way[1]))
			)
		)
		bags.set_instance_color(index, ride.color)
		bags.set_instance_custom_data(index, Color(0.0, 0.0, 0.0, 0.0))
		counts[ride.bag] += 1
	for kind: int in _bags.size():
		_bags[kind].visible_instance_count = counts[kind]
