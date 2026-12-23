class_name KeeperView
extends Node3D
## What moves around machines that keep bags: the cranes of the towers with their number boards,
## and the express carts on their rails. The bags themselves are in the snapshot.

## Numbers per tower in SimWorld.towers.
const TOWER_ROW: int = 5
const TOWER_BAGS: int = 100
## Where the crane runs, seen from the cell where bags come in, and where its places are. The same
## numbers as in art/blender/tower.py.
const AISLE: float = 2.1
const FIRST_COLUMN: float = 0.1
const COLUMN: float = 0.7
const FIRST_LEVEL: float = 0.45
const LEVEL: float = 0.6
const ROWS: int = 4
const COLUMNS: int = 5
## Fields a second along the aisle, and how many times slower up and down.
const CRANE_SPEED: float = 5.0
const FORK_SPEED: float = 3.4
const BOARD: Vector3 = Vector3(1.83, 3.81, 0.68)
const BOARD_TILT: float = -50.0
const DIGITS: float = 0.42
## Directions as the simulation names them.
const DIRS: PackedStringArray = ["east", "south", "west", "north"]
## A bow holds the rail every so many fields.
const BOW_EVERY: float = 6.0
## Bows closer to each other than this hide what runs below them. The second one is left out.
const BOW_GAP: float = 2.4


class Crane:
	var home: Node3D
	var mast: MeshInstance3D
	var fork: MeshInstance3D
	var board: Label3D
	var count: int = -1
	var place: int = 0


var _floors: int = 1
var _cranes: Dictionary[Vector2i, Crane] = {}
var _rails: Node3D = Node3D.new()
var _carts: MultiMesh


func set_up(floors: int) -> void:
	_floors = floors
	add_child(_rails)
	_carts = MultiMesh.new()
	_carts.transform_format = MultiMesh.TRANSFORM_3D
	_carts.use_colors = true
	_carts.use_custom_data = true
	_carts.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, "cart_car")
	_carts.custom_aabb = BagView.BOUNDS
	_carts.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _carts
	node.material_override = Materials.tray()
	node.position.y = BagView.BELT_HEIGHT
	add_child(node)


## The machine changed: other towers, other rails.
func rebuild(sim: SimWorld) -> void:
	for cell: Vector2i in _cranes:
		_cranes[cell].home.queue_free()
	_cranes.clear()
	var towers: PackedInt32Array = sim.towers()
	for index: int in range(0, towers.size(), TOWER_ROW):
		var cell: Vector2i = Vector2i(towers[index], towers[index + 1])
		_cranes[cell] = _build_crane(cell, towers[index + 2])
	_build_rails(sim)


## Takes over the last snapshot.
func refresh(sim: SimWorld) -> void:
	BagView.fill(_carts, sim.cart_buffer(), sim.carts_shown())
	var towers: PackedInt32Array = sim.towers()
	for index: int in range(0, towers.size(), TOWER_ROW):
		var crane: Crane = _cranes.get(Vector2i(towers[index], towers[index + 1]))
		if crane != null and crane.count != towers[index + 3]:
			crane.count = towers[index + 3]
			crane.place = towers[index + 4]
			crane.board.text = str(crane.count)
			crane.board.modulate = (
				Palette.negative() if crane.count >= TOWER_BAGS else Palette.TEXT
			)


func move(seconds: float) -> void:
	for cell: Vector2i in _cranes:
		var crane: Crane = _cranes[cell]
		var column: int = int(crane.place / float(ROWS)) % COLUMNS
		var level: int = int(crane.place / float(ROWS * COLUMNS))
		var x: float = move_toward(
			crane.mast.position.x, FIRST_COLUMN + column * COLUMN, seconds * CRANE_SPEED
		)
		crane.mast.position.x = x
		crane.fork.position.x = x
		crane.fork.position.y = move_toward(
			crane.fork.position.y, FIRST_LEVEL + level * LEVEL, seconds * FORK_SPEED
		)


func _build_crane(cell: Vector2i, dir: int) -> Crane:
	var crane: Crane = Crane.new()
	crane.home = Node3D.new()
	crane.home.position = Floors.spot(cell)
	crane.home.rotation_degrees.y = -90.0 * dir
	add_child(crane.home)
	crane.mast = _piece(crane.home, "tower_crane", cell)
	crane.fork = _piece(crane.home, "tower_carriage", cell)
	crane.mast.position = Vector3(FIRST_COLUMN, 0.0, AISLE)
	crane.fork.position = Vector3(FIRST_COLUMN, FIRST_LEVEL, AISLE)
	crane.board = Prop.text(crane.home, "0", BOARD, DIGITS)
	crane.board.rotation_degrees.x = BOARD_TILT
	return crane


func _piece(parent: Node3D, model: String, cell: Vector2i) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, model)
	node.material_override = Materials.tall_machine(_floors)
	if _floors > 1:
		node.set_instance_shader_parameter(&"home", Floors.level(cell))
	parent.add_child(node)
	return node


func _build_rails(sim: SimWorld) -> void:
	for old: Node in _rails.get_children():
		old.queue_free()
	var tiles: Array[Transform3D] = []
	var bows: Array[Transform3D] = []
	for start: Dictionary in sim.parts_of(PartCatalog.index_of("cart_start")):
		var config: Variant = start.get("config")
		if not config is Dictionary:
			continue
		var fields: Dictionary = config
		var pair: Array = fields["partner"]
		var goal_x: int = pair[0]
		var goal_y: int = pair[1]
		var way: Vector2i = _step(DIRS.find(str(start["dir"])))
		var from: Vector3 = Floors.spot(Fields.cell(start) + way)
		var to: Vector3 = Floors.spot(Vector2i(goal_x, goal_y))
		var length: float = from.distance_to(to)
		var along: Basis = Basis(Vector3.UP, atan2(from.z - to.z, to.x - from.x))
		var count: int = ceili(length)
		for index: int in count:
			var place: Transform3D = Transform3D(along, from.lerp(to, index / float(count)))
			tiles.append(place.scaled_local(Vector3(length / count, 1.0, 1.0)))
		for spot: Vector3 in bow_spots(from, to):
			var is_free: bool = bows.all(
				func(bow: Transform3D) -> bool: return bow.origin.distance_to(spot) > BOW_GAP
			)
			if is_free:
				bows.append(Transform3D(along, spot))
	_many("cart_rail", tiles)
	_many("cart_post", bows)


## Where a rail wants to be held: at both ends, and wherever it crosses one of the lines that all
## rails share, so that bows of rails side by side stand in a row.
static func bow_spots(from: Vector3, to: Vector3) -> Array[Vector3]:
	var spots: Array[Vector3] = [from, to]
	var axis: int = (to - from).abs().max_axis_index()
	var low: float = minf(from[axis], to[axis])
	var high: float = maxf(from[axis], to[axis])
	var line: float = ceilf(low / BOW_EVERY) * BOW_EVERY
	while line < high:
		var part: float = (line - from[axis]) / (to[axis] - from[axis])
		if minf(line - low, high - line) > BOW_EVERY / 3.0:
			spots.append(from.lerp(to, part))
		line += BOW_EVERY
	return spots


func _many(model: String, places: Array[Transform3D]) -> void:
	if places.is_empty():
		return
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, model)
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = Materials.machine()
	_rails.add_child(node)


static func _step(dir: int) -> Vector2i:
	return [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP][dir]
