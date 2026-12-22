class_name GroundView
extends Node3D
## The block of earth the airport stands in: pit, walls, pillars, the apron slab above.

const LEVEL: float = DayLight.LEVEL
const DEPTH: float = 1.3
## How far the ground upstairs goes north, unless the look of the airport says more.
const APRON: float = 26.0
## How far the ground upstairs goes west of the pit: the terminal and a strip of land.
const WEST: float = 18.0
const WALL: float = 4.0
## Heaps of leftovers on land for sale: one for so many fields, so many things in one.
const FIELDS_PER_HEAP: float = 27.0
const HEAP: int = 3
const HEAP_REACH: float = 0.85
## Size of the sign painted on the floor, in fields.
const EMBLEM: float = 7.0
## The beam around the open sides.
const EDGE_WIDTH: float = 0.24
const EDGE_TOP: float = 0.05
const EDGE_DEPTH: float = 0.35
## The shaders have room for this many gates, openings and pieces of land.
const MOST: int = 24
const MOST_POOLS: int = 8
const LISTS: Dictionary[String, String] = {"door": "doors", "room": "rooms", "low": "low_ground"}
## The number of a gate on the floor: its height, how far from the wall it lies, above the stone.
const NUMBER_HEIGHT: float = 2.6
const NUMBER_AWAY: float = 5.6
const PAINT_ABOVE: float = 0.008

var _airport: Airport
var _look: AirportLook
var _floor: ShaderMaterial
var _barriers: Node3D
## Only where there is an upper floor.
var _deck: DeckView
var _floor_shown: int = 0
var _grid: float = 0.0
var _grid_wanted: float = 0.0


func set_up(airport: Airport, look: AirportLook) -> void:
	_airport = airport
	_look = look
	var size: Vector2 = Vector2(airport.size)
	_build_floor(size)
	_build_plateau(size)
	_build_walls(airport)
	_build_solids()
	_build_edge(size)
	var block: Rect2 = Rect2(-WEST, -depth(), width() + WEST, depth() + size.y)
	var outskirts: OutskirtsView = OutskirtsView.new()
	add_child(outskirts)
	outskirts.set_up(look, block, -DEPTH)
	if airport.floors > 1:
		_deck = DeckView.new()
		add_child(_deck)
		_deck.set_up(airport, look)
	refresh_land()


## The player bought land, or the airport was just opened.
func refresh_land() -> void:
	var size: Vector2i = _airport.size
	var codes: Image = Image.create_from_data(
		size.x, size.y, false, Image.FORMAT_R8, _airport.sim.ground().slice(0, size.x * size.y)
	)
	_floor.set_shader_parameter("ground", ImageTexture.create_from_image(codes))
	if _barriers != null:
		_barriers.queue_free()
	refresh_deck()
	_barriers = Node3D.new()
	add_child(_barriers)
	var parcels: Array = _airport.map["parcels"]
	var owned: PackedByteArray = _airport.sim.owned_parcels()
	for index: int in parcels.size():
		if owned[index] == 0:
			var parcel: Dictionary = parcels[index]
			_fence(parcel)
	show_floor(_floor_shown)


## A slide or a lift was built or taken away.
func refresh_deck() -> void:
	if _deck != null:
		_deck.refresh()


## `floor` is what the player looks at.
func show_floor(floor: int) -> void:
	_floor_shown = floor
	if _deck != null:
		_deck.show_fence(floor == 1)
	for parcel: Node3D in _barriers.get_children():
		parcel.visible = parcel.position.y == Floors.HEIGHT * floor


## Prices on the land for sale. The menu has nothing to sell.
func show_prices(on: bool) -> void:
	for price: Node in _barriers.find_children("*", "Label3D", true, false):
		(price as Label3D).visible = on


func show_grid(on: bool) -> void:
	_grid_wanted = 1.0 if on else 0.0


## How far the ground upstairs goes north.
func depth() -> float:
	return _look.number("depth", "land", APRON)


## How far the ground upstairs goes east: over the hall and the yard beside it.
func width() -> float:
	return _airport.size.x + yard()


## Width of the yard for people who check in on the east side, at the level of the pit.
func yard() -> float:
	return _look.number("yard", "land", 0.0)


func _process(delta: float) -> void:
	if _grid != _grid_wanted:
		_grid = move_toward(_grid, _grid_wanted, delta * 5.0)
		_floor.set_shader_parameter("grid", _grid)
		if _deck != null:
			_deck.show_grid(_grid)


func _build_floor(size: Vector2) -> void:
	_floor = Materials.fresh("pit_floor")
	_floor.set_shader_parameter("symbols", Materials.SYMBOLS)
	_floor.set_shader_parameter("emblem_size", EMBLEM)
	_floor.set_shader_parameter("emblem_at", _emblem_place(size))
	_look.dress(_floor, "floor")
	var warm: Image = Image.create_from_data(
		_airport.size.x,
		_airport.size.y,
		false,
		Image.FORMAT_R8,
		_airport.sim.warm_ground().slice(0, _airport.size.x * _airport.size.y)
	)
	_floor.set_shader_parameter("warm", ImageTexture.create_from_image(warm))
	var gates: PackedVector2Array = PackedVector2Array()
	for stand: int in _airport.stand_count():
		gates.append(Vector2(_airport.chute_cell(stand)) + Vector2(0.5, 0.5))
	_floor.set_shader_parameter("gate_count", gates.size())
	gates.resize(MOST)
	_floor.set_shader_parameter("gates", gates)
	_tell_shader("door", _doors())
	_tell_shader("room", _rooms())
	_tell_shader("low", _low_ground())
	if _look.number("lane_ink", "floor", 0.0) > 0.0:
		_paint_gate_numbers()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	_mesh(plane, _floor, Vector3(size.x * 0.5, 0.0, size.y * 0.5))
	# The rim of the slab on the open sides.
	var earth: ShaderMaterial = _apron_material(size)
	_block(Vector3(0.0, -DEPTH, 0.0), Vector3(size.x, -0.01, size.y), earth)


## Check-in belts for the shader: where they are and which way they go.
func _doors() -> PackedVector4Array:
	var doors: PackedVector4Array = PackedVector4Array()
	for source: int in _airport.source_count():
		var at: Vector2 = Vector2(Floors.flat(_airport.source_cell(source))) + Vector2(0.5, 0.5)
		if Floors.of(_airport.source_cell(source)) == 0 and not _airport.is_hatch(source):
			var way: Vector2 = -_airport.outwards(source)
			doors.append(Vector4(at.x, at.y, way.x, way.y))
	return doors


## The pieces of land downstairs, each with a frieze of its own.
func _rooms() -> PackedVector4Array:
	var rooms: PackedVector4Array = PackedVector4Array()
	var parcels: Array = _airport.map["parcels"]
	for parcel: Dictionary in parcels:
		var area: Rect2 = Fields.area(Fields.list(parcel, "area"))
		if Floors.of(Vector2i(area.position)) == 0:
			rooms.append(Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	return rooms


func _low_ground() -> PackedVector4Array:
	var low: PackedVector4Array = PackedVector4Array()
	for numbers: Array in _airport.low_ground():
		var area: Rect2 = Fields.area(numbers)
		low.append(Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	return low


## A list and how long it is.
func _tell_shader(what: String, list: PackedVector4Array) -> void:
	_floor.set_shader_parameter(what + "_count", list.size())
	list.resize(MOST)
	_floor.set_shader_parameter(LISTS[what], list)


## The number of every gate, large on the floor where its lane ends.
func _paint_gate_numbers() -> void:
	var paint: ShaderMaterial = Materials.fresh("floor_paint")
	paint.set_shader_parameter("paint", _look.color("lane_letters", "floor"))
	for stand: int in _airport.stand_count():
		var number: TextMesh = TextMesh.new()
		number.text = str(stand + 1)
		number.font = Prop.get_font()
		number.font_size = 128
		number.pixel_size = NUMBER_HEIGHT / 128.0
		number.depth = 0.0
		var cell: Vector2 = Vector2(_airport.chute_cell(stand))
		var at: Vector3 = Vector3(cell.x + 0.5, PAINT_ABOVE, cell.y + NUMBER_AWAY)
		_mesh(number, paint, at).rotation_degrees.x = -90.0


## The emblem lies in the middle of the land the airport starts with.
func _emblem_place(size: Vector2) -> Vector2:
	var land: Array[Rect2] = _airport.own_land()
	return size * 0.5 if land.is_empty() else land[0].get_center()


## A clean edge where the hall is cut open towards the camera.
func _build_edge(size: Vector2) -> void:
	var stone: StandardMaterial3D = StandardMaterial3D.new()
	stone.albedo_color = _look.color("kerb").lerp(Color(0.2, 0.2, 0.21), 0.6)
	stone.roughness = 0.7
	_block(
		Vector3(0.0, -EDGE_DEPTH, size.y), Vector3(width(), EDGE_TOP, size.y + EDGE_WIDTH), stone
	)
	_block(
		Vector3(width(), -EDGE_DEPTH, 0.0),
		Vector3(width() + EDGE_WIDTH, EDGE_TOP, size.y + EDGE_WIDTH),
		stone
	)


func _build_plateau(size: Vector2) -> void:
	var material: ShaderMaterial = _apron_material(size)
	var north: float = -depth()
	_block(Vector3(-WEST, -DEPTH, north), Vector3(-0.2, LEVEL, size.y), material)
	_block(Vector3(-0.2, -DEPTH, north), Vector3(width(), LEVEL, -0.2), material)
	if yard() > 0.0:
		_block(Vector3(size.x, -DEPTH, -0.2), Vector3(width(), 0.0, size.y), material)


func _apron_material(size: Vector2) -> ShaderMaterial:
	var material: ShaderMaterial = Materials.fresh("apron")
	var stands: PackedVector4Array = PackedVector4Array()
	for stand: int in _airport.stand_count():
		stands.append(Vector4(_airport.chute_cell(stand).x + 0.5, 0.0, 0.0, 0.0))
	material.set_shader_parameter("stand_count", stands.size())
	stands.resize(MOST)
	material.set_shader_parameter("stands", stands)
	material.set_shader_parameter("east", size.x + yard())
	material.set_shader_parameter("pools", _look.pools(size.x, MOST_POOLS))
	_look.dress(material, "land")
	return material


func _build_walls(airport: Airport) -> void:
	var size: Vector2 = Vector2(airport.size)
	var places: Dictionary[String, Array] = {}
	for model: String in _look.walls + PackedStringArray([_look.word("wall_plain")]):
		var empty: Array[Transform3D] = []
		places[model] = empty
	var gates: Array[float] = []
	for stand: int in airport.stand_count():
		gates.append(airport.chute_cell(stand).x + 0.5)
	var openings: Array[float] = []
	for source: int in airport.source_count():
		if airport.is_hatch(source):
			gates.append(airport.source_cell(source).x + 0.5)
		elif airport.outwards(source) == Vector2.LEFT:
			openings.append(Floors.flat(airport.source_cell(source)).y + 0.5)
	var north: int = roundi(size.x / WALL)
	var stretch: float = size.x / (north * WALL)
	for index: int in north:
		var basis: Basis = Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(1, 1, stretch))
		var at: Vector3 = Vector3((index + 0.5) * WALL * stretch, 0.0, 0.0)
		places[_wall(index, at.x, gates)].append(Transform3D(basis, at))
	var west: int = roundi(size.y / WALL)
	# A look with walls for every pier starts with those of the first one, and the west side is hers.
	var walls_of_it: int = mini(_look.walls.size(), roundi(_look.number("pier", "", 4000.0) / WALL))
	var first_in_west: int = 0 if walls_of_it < _look.walls.size() else 3
	stretch = size.y / (west * WALL)
	for index: int in west:
		var basis: Basis = Basis.from_scale(Vector3(1.0, 1.0, stretch))
		var at: Vector3 = Vector3(0.0, 0.0, (index + 0.5) * WALL * stretch)
		places[_wall(first_in_west + index % walls_of_it, at.z, openings)].append(
			Transform3D(basis, at)
		)
	var beside: int = roundi(yard() / WALL)
	for index: int in beside:
		var at: Vector3 = Vector3(size.x + (index + 0.5) * yard() / beside, 0.0, 0.0)
		places[_wall(north + index, at.x, gates)].append(Prop.turned(at, -90.0))
	for model: String in places:
		var list: Array[Transform3D] = places[model]
		Prop.many(self, model, list)
	var lamps: Array[Transform3D] = []
	for index: int in int(size.x / 8.0):
		lamps.append(Prop.turned(Vector3(4.5 + index * 8.0, 3.3, 0.05), -90.0))
	for index: int in int(size.y / 8.0):
		lamps.append(Prop.turned(Vector3(0.05, 3.3, 2.6 + index * 8.0), 0.0))
	if not _look.word("wall_lamp").is_empty():
		Prop.many(self, _look.word("wall_lamp"), lamps)
	# A kerb and a railing keep people from falling into the picture.
	var kerb: StandardMaterial3D = StandardMaterial3D.new()
	kerb.albedo_color = _look.color("kerb")
	kerb.roughness = 0.6
	_block(Vector3(-0.22, LEVEL, -0.22), Vector3(width(), LEVEL + 0.12, 0.0), kerb)
	_block(Vector3(-0.22, LEVEL, 0.0), Vector3(0.0, LEVEL + 0.12, size.y), kerb)


## Walls take turns. Only one with nothing in the way may stand behind a gate, `openings` says
## where those are along the wall.
func _wall(index: int, middle: float, openings: Array[float]) -> String:
	var wanted: String = _look.walls[index % _look.walls.size()]
	for opening: float in openings:
		if _look.walls_with_furniture.has(wanted) and absf(opening - middle) < WALL * 0.5 + 0.4:
			return _look.word("wall_plain")
	return wanted


func _build_solids() -> void:
	var pillars: Array[Transform3D] = []
	var solids: Array = _airport.map["solid"]
	for solid: Array in solids:
		var area: Rect2 = Fields.area(solid)
		if Floors.of(Vector2i(area.position)) > 0:
			# A pillar goes through both floors and is built from the ground up.
			continue
		if area.size == Vector2.ONE:
			var middle: Vector2 = area.get_center()
			pillars.append(Prop.turned(Vector3(middle.x, 0.0, middle.y), 0.0))
		else:
			_block(
				Vector3(area.position.x, 0.0, area.position.y),
				Vector3(area.end.x, LEVEL, area.end.y),
				_apron_material(Vector2(_airport.size))
			)
	Prop.many(self, _look.word("pillar"), pillars)


## Barriers along the open sides of land that is for sale, and a sign with its price.
func _fence(parcel: Dictionary) -> void:
	var place_of: Rect2 = Fields.area(Fields.list(parcel, "area"))
	var home: Node3D = Node3D.new()
	home.position.y = Floors.level(Vector2i(place_of.position))
	_barriers.add_child(home)
	var area: Rect2 = Floors.flat_area(place_of)
	var places: Array[Transform3D] = []
	for step: int in int(area.size.x / 2.0):
		places.append(
			Prop.turned(
				Vector3(area.position.x + 1.0 + step * 2.0, 0.0, area.position.y + 0.35), 90.0
			)
		)
	for step: int in int(area.size.y / 2.0):
		places.append(
			Prop.turned(
				Vector3(area.position.x + 0.35, 0.0, area.position.y + 1.0 + step * 2.0), 0.0
			)
		)
	Prop.many(home, "barrier", places)
	var middle: Vector2 = area.get_center()
	var price: Label3D = Prop.text(
		home, Ui.money(Fields.whole(parcel, "cost")), Vector3(middle.x, 0.03, middle.y), 2.0
	)
	price.modulate = Color(Palette.ACCENT, 0.85)
	price.rotation_degrees.x = -90.0
	var price_tag: Rect2 = Rect2(middle, Vector2.ZERO).grow_individual(4.5, 2.2, 4.5, 2.2)
	_scatter_leftovers(home, area, price_tag)


## What the last owner left behind lies in heaps, with bare ground between them.
func _scatter_leftovers(home: Node3D, area: Rect2, price_tag: Rect2) -> void:
	var places: Array[Array] = []
	for model: String in _look.leftovers:
		var none: Array[Transform3D] = []
		places.append(none)
	for heap: int in int(area.get_area() / FIELDS_PER_HEAP):
		# Steps that never fall into rows.
		var share: Vector2 = Vector2(
			fposmod(0.5 + heap * 0.7549, 1.0), fposmod(0.5 + heap * 0.5698, 1.0)
		)
		var middle: Vector2 = (
			area.position + Vector2.ONE * 2.0 + share * (area.size - Vector2.ONE * 4.0)
		)
		if price_tag.grow(1.0).has_point(middle):
			continue
		for part: int in HEAP:
			var turn: float = heap * 71.0 + part * 360.0 / HEAP
			var at: Vector2 = middle + Vector2.from_angle(deg_to_rad(turn)) * HEAP_REACH
			var kind: int = (heap * 3 + part) % places.size()
			places[kind].append(Prop.turned(Vector3(at.x, 0.0, at.y), turn + part * 31.0))
	for kind: int in places.size():
		var mine: Array[Transform3D] = places[kind]
		if not mine.is_empty():
			Prop.many(home, _look.leftovers[kind], mine)


func _block(from: Vector3, to: Vector3, material: Material) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = to - from
	_mesh(box, material, (from + to) * 0.5)


func _mesh(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
	return node
