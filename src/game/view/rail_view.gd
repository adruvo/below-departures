class_name RailView
extends Node3D
## The rails of the express carts and the bows that hold them. Rails that run beside each other are
## one bundle: from afar only the longest of them is drawn, thin and pale, and each of the others
## where a cart rides on it. The rail under the pointer is whole. See rail.gdshader.

const HEIGHT: float = 3.4
## Directions as the simulation names them.
const DIRS: PackedStringArray = ["east", "south", "west", "north"]
## A bow holds the rail every so many fields.
const BOW_EVERY: float = 6.0
## Bows closer to each other than this hide what runs below them. The second one is left out.
const BOW_GAP: float = 2.4
## Rails are a bundle when they turn from each other by no more than this, stay this close, and
## the shorter one ends no further than this behind the longer one.
const BUNDLE_ANGLE: float = 14.0
const BUNDLE_WIDTH: float = 4.0
const BUNDLE_PAST: float = 6.0
## Rails and carts on one rail that the shader knows, MOST in rail.gdshader.
const MOST: int = 96
const CARTS: int = 4
## Numbers per cart in SimWorld.cart_riders.
const RIDER_ROW: int = 4
const NO_CART: float = -1.0
## The pointer means a rail when it is this close to it.
const REACH: float = 1.6
const SEEK_SPEED: float = 6.0
## What is left of rails and of bows from afar.
const REST: float = 0.3
const REST_OF_BOWS: float = 0.14


class Rail:
	var station: Vector2i
	var from: Vector3
	var to: Vector3
	## The longest one of its bundle.
	var leads: bool = true

	func length() -> float:
		return from.distance_to(to)

	func distance_to(at: Vector3) -> float:
		return at.distance_to(Geometry3D.get_closest_point_to_segment(at, from, to))


## Where the pointer is, at the height of the rails. `Vector3.INF` when it is nowhere.
var pointer: Vector3 = Vector3.INF

var _rails: Array[Rail] = []
var _numbers: Dictionary[Vector2i, int] = {}
var _sought: PackedFloat32Array = PackedFloat32Array()
var _track: ShaderMaterial = Materials.fresh("rail")
var _bows: ShaderMaterial = Materials.fresh("rail")


func _init() -> void:
	_sought.resize(MOST)
	_track.set_shader_parameter("rest", REST)
	_bows.set_shader_parameter("rest", REST_OF_BOWS)


## The machine changed: other rails.
func rebuild(sim: SimWorld) -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_rails = _rails_of(sim)
	bundle(_rails)
	_numbers.clear()
	for index: int in _rails.size():
		_numbers[_rails[index].station] = index
	var tiles: Array[Transform3D] = []
	var tile_data: PackedColorArray = PackedColorArray()
	var bows: Array[Transform3D] = []
	var bow_data: PackedColorArray = PackedColorArray()
	for index: int in _rails.size():
		var rail: Rail = _rails[index]
		var length: float = rail.length()
		var along: Basis = Basis(
			Vector3.UP, atan2(rail.from.z - rail.to.z, rail.to.x - rail.from.x)
		)
		var count: int = ceili(length)
		var size: float = length / count
		for tile: int in count:
			var place: Transform3D = Transform3D(
				along, rail.from.lerp(rail.to, tile / float(count))
			)
			tiles.append(place.scaled_local(Vector3(size, 1.0, 1.0)))
			tile_data.append(Color(index, tile * size, size, float(rail.leads)))
		for spot: Vector3 in bow_spots(rail.from, rail.to):
			var is_free: bool = bows.all(
				func(bow: Transform3D) -> bool: return bow.origin.distance_to(spot) > BOW_GAP
			)
			if is_free:
				bows.append(Transform3D(along, spot))
				bow_data.append(Color(index, rail.from.distance_to(spot), 0.0, float(rail.leads)))
	_many("cart_rail", tiles, tile_data, _track)
	_many("cart_post", bows, bow_data, _bows)


## Takes over where the carts are.
func refresh(sim: SimWorld) -> void:
	if _rails.is_empty():
		return
	var now: PackedVector4Array = _nobody()
	var before: PackedVector4Array = _nobody()
	var riders: PackedFloat32Array = sim.cart_riders()
	for index: int in range(0, riders.size(), RIDER_ROW):
		var number: int = _numbers.get(Vector2i(int(riders[index]), int(riders[index + 1])), MOST)
		if number >= MOST:
			continue
		for cart: int in CARTS:
			if now[number][cart] == NO_CART:
				var length: float = _rails[number].length()
				now[number][cart] = riders[index + 2] * length
				before[number][cart] = riders[index + 3] * length
				break
	for material: ShaderMaterial in [_track, _bows]:
		material.set_shader_parameter("riders", now)
		material.set_shader_parameter("riders_before", before)


## Brings out the rail under the pointer, `delta` in real seconds.
func seek(delta: float) -> void:
	var wanted: int = rail_at(pointer)
	var has_changed: bool = false
	for index: int in mini(_rails.size(), MOST):
		var goal: float = float(index == wanted)
		if _sought[index] != goal:
			_sought[index] = move_toward(_sought[index], goal, delta * SEEK_SPEED)
			has_changed = true
	if has_changed:
		for material: ShaderMaterial in [_track, _bows]:
			material.set_shader_parameter("sought", _sought)


## Number of the rail at a place, -1 where there is none.
func rail_at(at: Vector3) -> int:
	var nearest: int = -1
	var least: float = REACH
	for index: int in _rails.size():
		var away: float = _rails[index].distance_to(Vector3(at.x, _rails[index].from.y, at.z))
		if away < least:
			least = away
			nearest = index
	return nearest


## How many rails are drawn from afar.
func leaders() -> int:
	return _rails.filter(func(rail: Rail) -> bool: return rail.leads).size()


## Longest first, so that the others find the rail that stands for them.
static func bundle(rails: Array[Rail]) -> void:
	rails.sort_custom(func(a: Rail, b: Rail) -> bool: return a.length() > b.length())
	for index: int in rails.size():
		for longer: int in index:
			if rails[longer].leads and _runs_beside(rails[index], rails[longer]):
				rails[index].leads = false


static func _runs_beside(rail: Rail, longer: Rail) -> bool:
	var way: Vector3 = longer.from.direction_to(longer.to)
	if absf(way.dot(rail.from.direction_to(rail.to))) < cos(deg_to_rad(BUNDLE_ANGLE)):
		return false
	for end: Vector3 in [rail.from, rail.to]:
		var along: float = (end - longer.from).dot(way)
		if along < -BUNDLE_PAST or along > longer.length() + BUNDLE_PAST:
			return false
		if end.distance_to(longer.from + way * along) > BUNDLE_WIDTH:
			return false
	return true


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


static func _rails_of(sim: SimWorld) -> Array[Rail]:
	var rails: Array[Rail] = []
	for start: Dictionary in sim.parts_of(PartCatalog.index_of("cart_start")):
		var config: Variant = start.get("config")
		if not config is Dictionary:
			continue
		var fields: Dictionary = config
		var pair: Array = fields["partner"]
		var goal_x: int = pair[0]
		var goal_y: int = pair[1]
		var rail: Rail = Rail.new()
		rail.station = Fields.cell(start)
		rail.from = Floors.spot(rail.station + _step(DIRS.find(str(start["dir"]))))
		rail.to = Floors.spot(Vector2i(goal_x, goal_y))
		rails.append(rail)
	return rails


static func _nobody() -> PackedVector4Array:
	var places: PackedVector4Array = PackedVector4Array()
	places.resize(MOST)
	places.fill(Vector4.ONE * NO_CART)
	return places


func _many(
	model: String, places: Array[Transform3D], data: PackedColorArray, material: ShaderMaterial
) -> void:
	if places.is_empty():
		return
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, model)
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
		multimesh.set_instance_custom_data(index, data[index])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	add_child(node)


static func _step(dir: int) -> Vector2i:
	return [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP][dir]
