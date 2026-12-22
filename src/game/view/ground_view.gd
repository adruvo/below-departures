class_name GroundView
extends Node3D
## The block of earth the airport stands in: pit, walls, pillars, the apron slab above.

const LEVEL: float = DayLight.LEVEL
const DEPTH: float = 1.3
const APRON: float = 26.0
const TERMINAL: float = 14.0
const WALL: float = 4.0
const WALLS: PackedStringArray = ["wall_plain", "wall_pipes", "wall_vent", "wall_door"]
## What stands around on land that nobody bought yet.
const LEFTOVERS: PackedStringArray = ["crates", "shelf", "cone", "crates", "cart"]
const WALL_ORDER: PackedInt32Array = [1, 0, 2, 3, 1, 2, 0, 1, 3, 2]

var _airport: Airport
var _floor: ShaderMaterial
var _barriers: Node3D
var _grid: float = 0.0
var _heat: float = 0.0
var _heat_wanted: float = 0.0
var _grid_wanted: float = 0.0


func set_up(airport: Airport) -> void:
	_airport = airport
	var size: Vector2 = Vector2(airport.size)
	_build_floor(size)
	_build_plateau(size)
	_build_walls(airport)
	_build_solids()
	refresh_land()


## The player bought land, or the airport was just opened.
func refresh_land() -> void:
	var size: Vector2i = _airport.size
	var codes: Image = Image.create_from_data(
		size.x, size.y, false, Image.FORMAT_R8, _airport.sim.ground()
	)
	_floor.set_shader_parameter("ground", ImageTexture.create_from_image(codes))
	if _barriers != null:
		_barriers.queue_free()
	_barriers = Node3D.new()
	add_child(_barriers)
	var parcels: Array = _airport.map["parcels"]
	var owned: PackedByteArray = _airport.sim.owned_parcels()
	for index: int in parcels.size():
		if owned[index] == 0:
			var parcel: Dictionary = parcels[index]
			_fence(parcel)


## Prices on the land for sale. The menu has nothing to sell.
func show_prices(on: bool) -> void:
	for price: Node in _barriers.find_children("*", "Label3D", false, false):
		(price as Label3D).visible = on


func show_grid(on: bool) -> void:
	_grid_wanted = 1.0 if on else 0.0


func show_heat(on: bool) -> void:
	_heat_wanted = 1.0 if on else 0.0
	if on:
		refresh_heat()


func is_heat_shown() -> bool:
	return _heat_wanted > 0.5


func refresh_heat() -> void:
	var samples: PackedInt32Array = _airport.sim.heat()
	var most: int = 1
	for value: int in samples:
		most = maxi(most, value)
	var bytes: PackedByteArray = PackedByteArray()
	for value: int in samples:
		bytes.append(int(255.0 * sqrt(float(value) / float(most))))
	var picture: Image = Image.create_from_data(
		_airport.size.x, _airport.size.y, false, Image.FORMAT_R8, bytes
	)
	_floor.set_shader_parameter("heat", ImageTexture.create_from_image(picture))


func _process(delta: float) -> void:
	if _grid != _grid_wanted:
		_grid = move_toward(_grid, _grid_wanted, delta * 5.0)
		_floor.set_shader_parameter("grid", _grid)
	if _heat != _heat_wanted:
		_heat = move_toward(_heat, _heat_wanted, delta * 4.0)
		_floor.set_shader_parameter("heat_share", _heat)


func _build_floor(size: Vector2) -> void:
	_floor = Materials.fresh("pit_floor")
	_floor.set_shader_parameter("size", size)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	_mesh(plane, _floor, Vector3(size.x * 0.5, 0.0, size.y * 0.5))
	# The rim of the slab on the open sides.
	var earth: ShaderMaterial = _apron_material(size)
	_block(Vector3(0.0, -DEPTH, 0.0), Vector3(size.x, -0.01, size.y), earth)


func _build_plateau(size: Vector2) -> void:
	var material: ShaderMaterial = _apron_material(size)
	_block(Vector3(-TERMINAL - 4.0, -DEPTH, -APRON), Vector3(-0.2, LEVEL, size.y), material)
	_block(Vector3(-0.2, -DEPTH, -APRON), Vector3(size.x, LEVEL, -0.2), material)


func _apron_material(size: Vector2) -> ShaderMaterial:
	var material: ShaderMaterial = Materials.fresh("apron")
	var stands: PackedVector4Array = PackedVector4Array()
	for stand: int in _airport.stand_count():
		stands.append(Vector4(_airport.chute_cell(stand).x + 0.5, 0.0, 0.0, 0.0))
	material.set_shader_parameter("stand_count", stands.size())
	stands.resize(8)
	material.set_shader_parameter("stands", stands)
	material.set_shader_parameter("east", size.x)
	return material


func _build_walls(airport: Airport) -> void:
	var size: Vector2 = Vector2(airport.size)
	var places: Dictionary[String, Array] = {}
	for model: String in WALLS:
		var empty: Array[Transform3D] = []
		places[model] = empty
	var north: int = roundi(size.x / WALL)
	var stretch: float = size.x / (north * WALL)
	for index: int in north:
		var basis: Basis = Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(1, 1, stretch))
		var at: Vector3 = Vector3((index + 0.5) * WALL * stretch, 0.0, 0.0)
		places[WALLS[WALL_ORDER[index % WALL_ORDER.size()]]].append(Transform3D(basis, at))
	var west: int = roundi(size.y / WALL)
	stretch = size.y / (west * WALL)
	for index: int in west:
		var basis: Basis = Basis.from_scale(Vector3(1.0, 1.0, stretch))
		var at: Vector3 = Vector3(0.0, 0.0, (index + 0.5) * WALL * stretch)
		places[WALLS[WALL_ORDER[(index + 3) % WALL_ORDER.size()]]].append(Transform3D(basis, at))
	for model: String in places:
		var list: Array[Transform3D] = places[model]
		Prop.many(self, model, list)
	var lamps: Array[Transform3D] = []
	for index: int in int(size.x / 8.0):
		lamps.append(Prop.turned(Vector3(4.5 + index * 8.0, 3.3, 0.05), -90.0))
	for index: int in int(size.y / 8.0):
		lamps.append(Prop.turned(Vector3(0.05, 3.3, 2.6 + index * 8.0), 0.0))
	Prop.many(self, "wall_lamp", lamps)
	# A kerb and a railing keep people from falling into the picture.
	var kerb: StandardMaterial3D = StandardMaterial3D.new()
	kerb.albedo_color = Color("d8a01a")
	kerb.roughness = 0.6
	_block(Vector3(-0.22, LEVEL, -0.22), Vector3(size.x, LEVEL + 0.12, 0.0), kerb)
	_block(Vector3(-0.22, LEVEL, 0.0), Vector3(0.0, LEVEL + 0.12, size.y), kerb)


func _build_solids() -> void:
	var pillars: Array[Transform3D] = []
	var solids: Array = _airport.map["solid"]
	for solid: Array in solids:
		var area: Rect2 = Fields.area(solid)
		if area.size == Vector2.ONE:
			var middle: Vector2 = area.get_center()
			pillars.append(Prop.turned(Vector3(middle.x, 0.0, middle.y), 0.0))
		else:
			_block(
				Vector3(area.position.x, 0.0, area.position.y),
				Vector3(area.end.x, LEVEL, area.end.y),
				_apron_material(Vector2(_airport.size))
			)
	Prop.many(self, "pillar", pillars)


## Barriers along the open sides of land that is for sale, and a sign with its price.
func _fence(parcel: Dictionary) -> void:
	var area: Rect2 = Fields.area(Fields.list(parcel, "area"))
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
	Prop.many(_barriers, "barrier", places)
	var middle: Vector2 = area.get_center()
	var price: Label3D = Prop.text(
		_barriers, Ui.money(Fields.whole(parcel, "cost")), Vector3(middle.x, 0.03, middle.y), 2.0
	)
	price.modulate = Color(Palette.ACCENT, 0.85)
	price.rotation_degrees.x = -90.0
	var clutter: Array[Transform3D] = []
	for step: int in int(area.get_area() / 26.0):
		var at: Vector2 = (
			area.position
			+ Vector2(
				fposmod(3.7 + step * 7.3, area.size.x - 2.0) + 1.0,
				fposmod(2.9 + step * 3.1, area.size.y - 2.0) + 1.0
			)
		)
		clutter.append(Prop.turned(Vector3(at.x, 0.0, at.y), step * 47.0))
	for index: int in LEFTOVERS.size():
		var mine: Array[Transform3D] = []
		for place: int in range(index, clutter.size(), LEFTOVERS.size()):
			mine.append(clutter[place])
		Prop.many(_barriers, LEFTOVERS[index], mine)


func _block(from: Vector3, to: Vector3, material: Material) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = to - from
	_mesh(box, material, (from + to) * 0.5)


func _mesh(mesh: Mesh, material: Material, at: Vector3) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
