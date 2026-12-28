class_name GroundView
extends Node3D
## The block of earth the airport stands in: pit, walls, pillars, the apron slab above.

const LEVEL: float = DayLight.LEVEL
## For an opening that an airport does not have.
const NOWHERE: float = -100.0
const DEPTH: float = 1.3
## How far the ground upstairs goes north, unless the look of the airport says more.
const APRON: float = 26.0
## How far the ground upstairs goes west of the pit: the terminal and a strip of land.
const WEST: float = 18.0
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
var _for_sale: LandForSaleView = LandForSaleView.new()
var _kerb: StandardMaterial3D = StandardMaterial3D.new()
## Only where there is an upper floor.
var _deck: DeckView
var _floor_shown: int = 0
var _grid: float = 0.0
var _grid_wanted: float = 0.0


func set_up(airport: Airport, look: AirportLook) -> void:
	_airport = airport
	_look = look
	var size: Vector2 = Vector2(airport.size)
	add_child(_for_sale)
	_build_floor(size)
	if look.is_table():
		var fixed: SolidsView = SolidsView.new()
		add_child(fixed)
		fixed.set_up(airport, look, null)
		refresh_land()
		return
	_build_plateau(size)
	var walls: HallWalls = HallWalls.new()
	add_child(walls)
	walls.set_up(airport, look, yard())
	_build_kerb(size)
	var solids: SolidsView = SolidsView.new()
	add_child(solids)
	solids.set_up(airport, look, _apron_material(size))
	_build_edge(size)
	var south: float = size.y + ConcourseView.depth_of(look)
	var block: Rect2 = Rect2(-WEST, -depth(), width() + WEST, depth() + south)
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
	_for_sale.refresh(_airport, _look)
	refresh_deck()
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
	_for_sale.show_floor(floor)


## The edge above the walls shows the colours of the house.
func paint_kerb(color: Color) -> void:
	_kerb.albedo_color = color


## Prices on the land for sale. The menu has nothing to sell.
func show_prices(on: bool) -> void:
	_for_sale.show_prices(on)


func show_grid(on: bool) -> void:
	_grid_wanted = 1.0 if on else 0.0


## How far the ground upstairs goes north.
func depth() -> float:
	return depth_of(_look)


## How far the ground upstairs goes east: over the hall and the yard beside it.
func width() -> float:
	return _airport.size.x + yard()


## Width of the yard for people who check in on the east side, at the level of the pit.
func yard() -> float:
	return yard_of(_look)


static func depth_of(look: AirportLook) -> float:
	return look.number("depth", "land", APRON)


static func yard_of(look: AirportLook) -> float:
	return look.number("yard", "land", 0.0)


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
	_floor.set_shader_parameter("emblem_at", emblem_area(_airport).get_center())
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
	for stand: int in Doors.gates(_airport):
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
	var court: Rect2 = _airport.court()
	_floor.set_shader_parameter(
		"court", Vector4(court.position.x, court.position.y, court.size.x, court.size.y)
	)
	if _look.is_table():
		return
	# The rim of the slab on the open sides.
	var earth: ShaderMaterial = _apron_material(size)
	for part: Rect2 in _slab(size):
		_block(
			Vector3(part.position.x, -DEPTH, part.position.y),
			Vector3(part.end.x, -0.01, part.end.y),
			earth
		)


## The ground plan of the hall: all of it, or the two arms around the yard.
func _slab(size: Vector2) -> Array[Rect2]:
	var court: Rect2 = _airport.court()
	if not court.has_area():
		return [Rect2(Vector2.ZERO, size)]
	var north: Rect2 = Rect2(0.0, 0.0, size.x, court.position.y)
	return [north, Rect2(0.0, court.position.y, court.position.x, court.size.y)]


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
	for numbers: Array in Land.low(_airport):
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
		number.text = Doors.short(_airport, stand)
		number.font = Prop.get_font()
		number.font_size = 128
		number.pixel_size = NUMBER_HEIGHT / 128.0
		number.depth = 0.0
		var cell: Vector2 = Vector2(_airport.chute_cell(stand))
		var away: Vector2 = cell - _airport.way_out(stand) * NUMBER_AWAY
		var at: Vector3 = Vector3(away.x + 0.5, PAINT_ABOVE, away.y)
		_mesh(number, paint, at).rotation_degrees.x = -90.0


## The emblem lies in the middle of the land the airport starts with.
static func emblem_area(airport: Airport) -> Rect2:
	var land: Array[Rect2] = Land.owned(airport)
	var middle: Vector2 = airport.size * 0.5 if land.is_empty() else land[0].get_center()
	return Rect2(middle, Vector2.ZERO).grow(EMBLEM * 0.5)


## A clean edge where the hall is cut open towards the camera.
func _build_edge(size: Vector2) -> void:
	var stone: StandardMaterial3D = StandardMaterial3D.new()
	stone.albedo_color = _look.color("kerb").lerp(Color(0.2, 0.2, 0.21), 0.6)
	stone.roughness = 0.7
	var court: Rect2 = _airport.court()
	var corners: PackedVector2Array = [Vector2(0.0, size.y), Vector2(width(), size.y)]
	if court.has_area():
		# Around the yard, and around the strip for people beside the hall if there is one.
		var inner: Vector2 = court.position
		corners = [Vector2(0.0, size.y), Vector2(inner.x, size.y), inner, Vector2(size.x, inner.y)]
		if yard() > 0.0:
			corners.append_array([size, Vector2(width(), size.y)])
	corners.append(Vector2(width(), 0.0))
	for index: int in corners.size() - 1:
		_beam(corners[index], corners[index + 1], stone)


## A piece of the edge from corner to corner, outside of the floor.
func _beam(from: Vector2, to: Vector2, stone: Material) -> void:
	var along: Vector2 = (to - from).normalized()
	var out: Vector2 = Vector2(-along.y, along.x) * EDGE_WIDTH
	var area: Rect2 = Rect2(from, Vector2.ZERO).expand(to).expand(from + out).expand(to + out)
	_block(
		Vector3(area.position.x, -EDGE_DEPTH, area.position.y),
		Vector3(area.end.x, EDGE_TOP, area.end.y),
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
	for stand: int in Doors.gates(_airport):
		stands.append(Vector4(_airport.chute_cell(stand).x + 0.5, 0.0, 0.0, 0.0))
	material.set_shader_parameter("stand_count", stands.size())
	stands.resize(MOST)
	material.set_shader_parameter("stands", stands)
	var last: float = 0.0
	for stand: Vector4 in stands:
		last = maxf(last, stand.x)
	var east: float = last + RampRoad.EAST_OF_LAST
	var road: Vector4 = Vector4(RampRoad.WEST, RampPlaces.REAR_ROAD, east, RampPlaces.FRONT_ROAD)
	material.set_shader_parameter("road", road)
	material.set_shader_parameter("road_corner", RampRoad.CORNER)
	material.set_shader_parameter("taxiway", RampPlaces.TAXIWAY)
	material.set_shader_parameter("east", size.x + yard())
	var openings: Vector4 = Vector4.ONE * NOWHERE
	var count: int = 0
	for source: int in _airport.source_count():
		if _airport.outwards(source) == Vector2.LEFT and count < 4:
			openings[count] = Floors.flat(_airport.source_cell(source)).y + 0.5
			count += 1
	material.set_shader_parameter("openings", openings)
	material.set_shader_parameter("hall_long", size.y)
	material.set_shader_parameter("hall_band", _look.color("desk"))
	material.set_shader_parameter("pools", _look.pools(size.x, MOST_POOLS))
	_look.dress(material, "land")
	return material


## A kerb and a railing keep people from falling into the picture.
func _build_kerb(size: Vector2) -> void:
	_kerb.albedo_color = _look.color("kerb")
	_kerb.roughness = 0.6
	_block(Vector3(-0.22, LEVEL, -0.22), Vector3(width(), LEVEL + 0.12, 0.0), _kerb)
	_block(Vector3(-0.22, LEVEL, 0.0), Vector3(0.0, LEVEL + 0.12, size.y), _kerb)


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
