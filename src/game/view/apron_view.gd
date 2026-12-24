class_name ApronView
extends ViewLayer
## The world upstairs: stands with their planes, loaders and chute doors, vehicles, the tower.

const LEVEL: float = DayLight.LEVEL
const DOOR_OPEN: float = 1.55
const LOADER_POOL: int = 48
const LOADER_SPEED: float = 2.1
## The loader leans towards the cargo door, left of the nose. Its belt in its own space.
const LOADER_AT: Vector3 = Vector3(-1.5, LEVEL, -3.1)
const LOADER_TURN: float = 72.0
const LOADER_FOOT: Vector3 = Vector3(-1.25, 0.57, 0.0)
const LOADER_TOP: Vector3 = Vector3(1.1, 0.99, 0.0)
const TUG_SPEED: float = 2.4
## A fence around a gate to come: along its line, and down both sides.
const FENCE_LINE: float = -5.2
const FENCE: PackedFloat32Array = [-2.0, 0.0, 2.0]
## The row of trees at the back starts here and keeps this far from what stands in it.
const TREES: float = -20.0
const TREE_GAP: float = 5.0
## Half the width of the runway and its lights.
const RUNWAY_ROOM: float = 3.6


class Ride:
	var plane: PlaneView
	## Foot of the loader, its top, the cargo door.
	var way: PackedVector3Array
	var gone: float = 0.0
	var bag: int
	var color: Color


var _airport: Airport
var _planes: Array[PlaneView] = []
## Per stand: the plane that stands there or comes in, or null.
var _at_stand: Array[PlaneView] = []
var _doors: Array[MeshInstance3D] = []
## Per stand: what is there once its gate is built, and the fence until then.
var _gear: Array[Node3D] = []
var _fences: Array[Node3D] = []
var _open: PackedByteArray = PackedByteArray()
var _rides: Array[Ride] = []
## One per kind of bag.
var _bags: Array[MultiMesh] = []
var _train: Array[MeshInstance3D] = []
var _track: Curve3D = Curve3D.new()
var _train_at: float = 0.0
var _scenery: SceneryView


func set_up(stage: ViewStage) -> void:
	var airport: Airport = stage.airport
	var look: AirportLook = stage.look
	_airport = airport
	for stand: int in airport.stand_count():
		_build_stand(stand)
		_at_stand.append(null)
		_open.append(0)
	refresh_books()
	_build_scenery(look)
	_build_train()
	_build_bags()
	if airport.is_day():
		_restore(airport.sim.flights())


## Shows planes for the flights as they are now, without any arriving. For a loaded game.
func _restore(flights: Array) -> void:
	_clear()
	for flight: Dictionary in flights:
		var phase: String = flight["phase"]
		var stand: int = Fields.whole(flight, "stand")
		if phase in ["arrived", "open", "closed"]:
			_bring_plane(Fields.whole(flight, "id"), stand, true)
		if phase == "open":
			_open[stand] = 1


## A gate that nobody has paid for yet is a place behind a fence.
func refresh_books() -> void:
	var built: PackedByteArray = _airport.sim.built_stands()
	for stand: int in built.size():
		_gear[stand].visible = built[stand] == 1
		_fences[stand].visible = built[stand] == 0


func _clear() -> void:
	for plane: PlaneView in _planes:
		plane.queue_free()
	_planes.clear()
	_rides.clear()
	for stand: int in _at_stand.size():
		_at_stand[stand] = null
		_open[stand] = 0


func handle(event: Dictionary) -> void:
	var stand: int = event.get("stand", 0)
	match str(event["type"]):
		"plane_arrived":
			var flight: int = event["flight"]
			_bring_plane(flight, stand, false)
		"chute_opened":
			_open[stand] = 1
		"chute_closed":
			_open[stand] = 0
		"plane_left":
			if _at_stand[stand] != null:
				_at_stand[stand].leave()
				_at_stand[stand] = null
		"delivered":
			_load(event)
		"day_started":
			_clear()
		"day_ended":
			for plane: PlaneView in _planes:
				plane.leave()


func move(moment: ViewMoment) -> void:
	var seconds: float = moment.seconds
	for index: int in range(_planes.size() - 1, -1, -1):
		_planes[index].roll(seconds)
		if _planes[index].state == PlaneView.State.GONE:
			_planes[index].queue_free()
			_planes.remove_at(index)
	for stand: int in _doors.size():
		var goal: float = DOOR_OPEN if _open[stand] == 1 else 0.0
		_doors[stand].position.y = move_toward(_doors[stand].position.y, 0.38 + goal, seconds * 1.4)
	_move_rides(seconds)
	_move_train(seconds)
	_scenery.move(seconds)


func _build_stand(stand: int) -> void:
	var cell: Vector2i = _airport.chute_cell(stand)
	var x: float = cell.x + 0.5
	var door: MeshInstance3D = MeshInstance3D.new()
	door.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, "chute_door")
	door.material_override = Materials.prop()
	door.rotation_degrees.y = 90.0
	door.position = Vector3(x, 0.38, cell.y + 0.5)
	add_child(door)
	_doors.append(door)
	var gear: Node3D = Node3D.new()
	add_child(gear)
	_gear.append(gear)
	# The number hangs over the chute and stands on the apron, so both belong together.
	var sign: Label3D = Prop.text(gear, str(stand + 1), Vector3(x, 2.36, 0.33), 0.62, Palette.TEXT)
	sign.outline_modulate = Palette.BACKGROUND_DEEP
	var ground: Label3D = Prop.text(
		gear, str(stand + 1), Vector3(x + 1.5, LEVEL + 0.02, -2.7), 1.3, Palette.TEXT
	)
	ground.rotation_degrees.x = -90.0
	Prop.single(gear, "loader", LOADER_AT + Vector3(x, 0.0, 0.0), LOADER_TURN)
	Prop.single(gear, "loadmaster", Vector3(x - 2.3, LEVEL, -2.7), 20.0)
	_build_fence(x)
	Prop.single(self, "mast", Vector3(minf(x + 4.0, _airport.size.x - 0.7), LEVEL, -0.8), 90.0)


func _build_fence(x: float) -> void:
	var fence: Node3D = Node3D.new()
	add_child(fence)
	_fences.append(fence)
	for side: float in FENCE:
		Prop.single(fence, "barrier", Vector3(x + side, LEVEL, FENCE_LINE), 90.0)


func _build_scenery(look: AirportLook) -> void:
	_scenery = SceneryView.of(look.scenery(), _airport.size.x)
	add_child(_scenery)
	var standing: Array[float] = []
	for thing: Dictionary in look.things_outside():
		var at: Vector2 = AirportLook.place_of(thing, _airport.size.x)
		if at.y < TREES:
			standing.append(at.x)
	_plant_trees(look, standing)
	_scatter_growth(look)
	var cones: Array[Transform3D] = []
	for stand: int in _airport.stand_count():
		for side: float in [-3.55, 3.55]:
			var x: float = _airport.chute_cell(stand).x + 0.5
			cones.append(Prop.turned(Vector3(x + side, LEVEL, -5.6), 0.0))
	Prop.many(self, "cone", cones)


## A row along the back, with gaps for what stands there, and one down the west side.
func _plant_trees(look: AirportLook, standing: Array[float]) -> void:
	if look.trees.is_empty():
		return
	var kinds: Array[Array] = []
	for model: String in look.trees:
		var none: Array[Transform3D] = []
		kinds.append(none)
	for index: int in int(_airport.size.x / 1.9):
		var at: Vector3 = Vector3(-15.0 + index * 2.1, LEVEL, -23.4 + fposmod(index * 1.7, 2.2))
		if standing.any(func(x: float) -> bool: return absf(at.x - x) < TREE_GAP):
			continue
		var tree: Transform3D = Prop.turned(at, index * 71.0, 0.85 + fposmod(index * 0.37, 0.6))
		kinds[index % kinds.size()].append(tree)
	for index: int in 7:
		kinds[-1].append(Prop.turned(Vector3(-16.6, LEVEL, -20.0 + index * 3.1), index * 50.0, 1.1))
	for kind: int in kinds.size():
		var places: Array[Transform3D] = kinds[kind]
		Prop.many(self, look.trees[kind], places)


## Small plants all over the land, around everything that stands there.
func _scatter_growth(look: AirportLook) -> void:
	var growth: Dictionary = look.growth()
	if growth.is_empty():
		return
	var models: Array = Fields.list(growth, "models")
	var kinds: Array[Array] = []
	for model: String in models:
		var none: Array[Transform3D] = []
		kinds.append(none)
	var w: float = _airport.size.x + look.number("yard", "land", 0.0)
	var north: float = -look.number("depth", "land", GroundView.APRON)
	var land: Rect2 = Rect2(-GroundView.WEST, north, w + GroundView.WEST, TREES - north).grow(-0.8)
	var blocked: Array[Rect2] = _blocked_land(look, land)
	var step: float = sqrt(Fields.number(growth, "fields"))
	for index: int in int(land.get_area() / step / step):
		var share: Vector2 = Vector2(fposmod(index * 0.7549, 1.0), fposmod(index * 0.5698, 1.0))
		var at: Vector2 = land.position + share * land.size
		if blocked.any(func(area: Rect2) -> bool: return area.has_point(at)):
			continue
		var plant: Transform3D = Prop.turned(
			Vector3(at.x, LEVEL, at.y), index * 77.0, 0.7 + fposmod(index * 0.37, 0.7)
		)
		kinds[index % kinds.size()].append(plant)
	for kind: int in kinds.size():
		var places: Array[Transform3D] = kinds[kind]
		Prop.many(self, str(models[kind]), places)


## Where nothing may grow: under the scenery and the landmarks to come, in the water, on the runway.
func _blocked_land(look: AirportLook, land: Rect2) -> Array[Rect2]:
	var blocked: Array[Rect2] = []
	for thing: Dictionary in look.things_outside():
		blocked.append(SceneryView.area_of(thing, _airport.size.x).grow(0.2))
	for pool: Vector4 in look.pools(_airport.size.x, GroundView.MOST_POOLS):
		blocked.append(Rect2(pool.x - pool.z, pool.y - pool.w, pool.z * 2.0, pool.w * 2.0))
	var runway: float = look.number("runway", "land", -1000.0)
	blocked.append(Rect2(land.position.x, runway - RUNWAY_ROOM, land.size.x, RUNWAY_ROOM * 2.0))
	return blocked


func _build_train() -> void:
	var w: float = _airport.size.x
	var z: float = -11.6
	var points: PackedVector3Array = [
		Vector3(2.0, LEVEL, -1.2),
		Vector3(w - 3.0, LEVEL, -1.2),
		Vector3(w - 1.6, LEVEL, -2.6),
		Vector3(w - 1.6, LEVEL, z),
		Vector3(w - 3.0, LEVEL, z - 1.4),
		Vector3(0.5, LEVEL, z - 1.4),
		Vector3(-1.0, LEVEL, z),
		Vector3(-1.0, LEVEL, -2.6),
		Vector3(2.0, LEVEL, -1.2),
	]
	for point: Vector3 in points:
		_track.add_point(point)
	_train.append(Prop.single(self, "tug", Vector3.ZERO))
	for index: int in 3:
		_train.append(Prop.single(self, "cart", Vector3.ZERO))


func _build_bags() -> void:
	for kind: String in SimWorld.bag_kinds():
		var bags: MultiMesh = MultiMesh.new()
		bags.transform_format = MultiMesh.TRANSFORM_3D
		bags.use_colors = true
		bags.use_custom_data = true
		bags.mesh = ModelLibrary.mesh(ModelLibrary.BAGS, kind)
		bags.instance_count = LOADER_POOL
		bags.visible_instance_count = 0
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = bags
		node.material_override = Materials.bag()
		node.custom_aabb = AABB(Vector3(-5.0, LEVEL - 1.0, -20.0), Vector3(200.0, 6.0, 24.0))
		add_child(node)
		_bags.append(bags)


func _bring_plane(flight: int, stand: int, parked: bool) -> void:
	var definition: Dictionary = _airport.flight_defs[flight]
	var plane: PlaneView = PlaneView.create(
		_airport.chute_cell(stand).x + 0.5,
		Fields.whole(definition, "bags"),
		_airport.airline_color(flight),
		parked
	)
	add_child(plane)
	_planes.append(plane)
	_at_stand[stand] = plane


func _load(event: Dictionary) -> void:
	var cell: Vector2i = Fields.cell(event)
	var flight: int = Fields.whole(event, "flight")
	if _rides.size() >= LOADER_POOL:
		return
	for stand: int in _at_stand.size():
		if _airport.chute_cell(stand) == cell and _at_stand[stand] != null:
			var ride: Ride = Ride.new()
			ride.plane = _at_stand[stand]
			var loader: Transform3D = Prop.turned(
				LOADER_AT + Vector3(cell.x + 0.5, 0.0, 0.0), LOADER_TURN
			)
			ride.way = [loader * LOADER_FOOT, loader * LOADER_TOP, ride.plane.cargo_door()]
			ride.color = _airport.flight_color(flight).srgb_to_linear()
			ride.bag = SimWorld.bag_kinds().find(str(event["bag"]))
			ride.color.a = BagView.flags(
				_airport.flight_symbol(flight), Fields.whole(event, "serial")
			)
			_rides.append(ride)


func _move_rides(seconds: float) -> void:
	for index: int in range(_rides.size() - 1, -1, -1):
		var ride: Ride = _rides[index]
		ride.gone += seconds * LOADER_SPEED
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


func _move_train(seconds: float) -> void:
	var length: float = _track.get_baked_length()
	_train_at = fposmod(_train_at + seconds * TUG_SPEED, length)
	for index: int in _train.size():
		var at: float = fposmod(_train_at - index * 1.35, length)
		var here: Vector3 = _track.sample_baked(at)
		var way: Vector3 = _track.sample_baked(fposmod(at + 0.5, length)) - here
		_train[index].position = here
		_train[index].rotation.y = lerp_angle(
			_train[index].rotation.y, atan2(-way.z, way.x), clampf(seconds * 7.0, 0.0, 1.0)
		)
