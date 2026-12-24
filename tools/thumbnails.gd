extends Node
## Photographs every part for the build bar into assets/textures/parts/, every building work into
## assets/textures/works/, and one bag for the app icon and the start picture in assets/icon/.
## Run: tools\build_thumbnails.cmd (needs a window, the pictures come from the renderer)

const PartScene = preload("res://tools/part_scene.gd")
const SIZE: int = 256
## Everything is taken large, then only what is seen of it is kept.
const PART_SIZE: int = 768
const WORK_TAKEN: int = 1536
## A square, and one that a compressed texture can have.
const WORK_SIZE: int = 384
const RIM: int = 6
const LENS: float = 24.0
const SETTLE_FRAMES: int = 6
const WORK_LIGHT: float = 0.42
const ICON_DIR: String = "res://assets/icon"
const ICON_SIZE: int = 512
const ICON_CORNER: float = 96.0
const ICON_GROUND: Color = Color("ffc72c")
const ICON_FLIGHT: Color = Color("2f7de1")
## Symbol of the flight on the bag of the icon: a triangle that points the way.
const ICON_SYMBOL: int = 2
## A new gate has no model of its own: this is what stands at every gate.
const GATE: Array[Dictionary] = [
	{"model": "loader", "from": "west", "at": [0.0, 0.0], "turn": 20},
	{"model": "loadmaster", "from": "west", "at": [-0.9, 0.9], "turn": 20},
	{"model": "cone", "from": "west", "at": [1.4, 0.9], "turn": 0},
]

## Only here because every dev tool gets one.
var argument: String = ""

var _viewport: SubViewport = SubViewport.new()
var _model: MeshInstance3D = MeshInstance3D.new()
var _camera: Camera3D = Camera3D.new()


func _ready() -> void:
	get_tree().current_scene.queue_free()
	_build_studio()
	DirAccess.make_dir_recursive_absolute(PartCatalog.THUMBNAILS)
	for kind: String in PartCatalog.kinds():
		await _photograph(kind)
	await _photograph_icon()
	_dim_lamps()
	var works: int = await _photograph_works()
	print("%d parts, %d works" % [PartCatalog.kinds().size(), works])
	get_tree().quit()


func _build_studio() -> void:
	_viewport.size = Vector2i(SIZE, SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_8X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_model.material_override = Materials.fresh("machine")
	(_model.material_override as ShaderMaterial).set_shader_parameter("symbols", Materials.SYMBOLS)
	_viewport.add_child(_model)
	_camera.fov = LENS
	_viewport.add_child(_camera)
	for angle: Vector3 in [Vector3(-48.0, 40.0, 0.0), Vector3(-20.0, -70.0, 0.0)]:
		var lamp: DirectionalLight3D = DirectionalLight3D.new()
		lamp.rotation_degrees = angle
		lamp.light_energy = 2.6 if angle.y > 0.0 else 1.2
		_viewport.add_child(lamp)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.83, 1.0)
	world.environment.ambient_light_energy = 1.5
	_viewport.add_child(world)


## White buildings in the light for grey machines would be white spots.
func _dim_lamps() -> void:
	for child: Node in _viewport.get_children():
		if child is DirectionalLight3D:
			(child as DirectionalLight3D).light_energy *= WORK_LIGHT
		elif child is WorldEnvironment:
			(child as WorldEnvironment).environment.ambient_light_energy *= WORK_LIGHT


func _photograph(kind: String) -> void:
	_viewport.size = Vector2i.ONE * PART_SIZE
	_model.visible = false
	var scene: PartScene = PartScene.new()
	_viewport.add_child(scene)
	scene.build(kind)
	var middle: Vector3 = scene.bounds.get_center()
	var way: Vector3 = PartScene.way_to(kind)
	_camera.look_at_from_position(middle + way * scene.bounds.size.length() * 2.3, middle)
	for frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = _seen(SIZE)
	picture.save_png(PartCatalog.THUMBNAILS.path_join(kind + ".png"))
	scene.queue_free()
	_viewport.size = Vector2i(SIZE, SIZE)


## What was photographed without the empty air around it, its longer side so many pixels.
func _seen(side: int) -> Image:
	var picture: Image = _viewport.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	picture = picture.get_region(picture.get_used_rect().grow(RIM))
	var share: float = float(side) / maxi(picture.get_width(), picture.get_height())
	var kept: Vector2i = Vector2i((Vector2(picture.get_size()) * share).round())
	picture.resize(kept.x, kept.y, Image.INTERPOLATE_LANCZOS)
	return picture


## Every work with things of its own, once. Returns how many there are.
func _photograph_works() -> int:
	DirAccess.make_dir_recursive_absolute(WorkCatalog.PICTURES)
	_viewport.size = Vector2i.ONE * WORK_TAKEN
	await _photograph_work("new_gate", GATE, 0.0)
	var count: int = 1
	for id: String in Catalog.airports():
		var look: AirportLook = AirportLook.of(id)
		var width: float = Fields.cell(ContentFiles.parsed("airports/%s.json" % id), "size").x
		for work: String in look.works():
			await _photograph_work(work, look.work(work), width)
			count += 1
	return count


func _photograph_work(work: String, things: Array, width: float) -> void:
	var view: SceneryView = SceneryView.of(things, width)
	_viewport.add_child(view)
	var bounds: AABB = AABB()
	for child: Node in view.get_children():
		var thing: MeshInstance3D = child
		var box: AABB = thing.transform * thing.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var middle: Vector3 = bounds.get_center()
	var away: Vector3 = Vector3(0.4, 0.8, 1.0).normalized()
	_camera.look_at_from_position(middle + away * bounds.size.length() * 2.5, middle)
	for frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = _seen(WORK_SIZE)
	var square: Image = Image.create_empty(WORK_SIZE, WORK_SIZE, false, Image.FORMAT_RGBA8)
	var corner: Vector2i = (square.get_size() - picture.get_size()) / 2
	square.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), corner)
	square.save_png(WorkCatalog.PICTURES.path_join(work + ".png"))
	view.queue_free()


func _photograph_icon() -> void:
	_viewport.size = Vector2i(ICON_SIZE, ICON_SIZE)
	_model.visible = false
	var bag: MultiMesh = MultiMesh.new()
	bag.transform_format = MultiMesh.TRANSFORM_3D
	bag.use_colors = true
	bag.use_custom_data = true
	bag.mesh = ModelLibrary.mesh(ModelLibrary.BAGS, "trolley")
	bag.instance_count = 1
	bag.set_instance_transform(0, Transform3D.IDENTITY)
	bag.set_instance_color(0, Color(ICON_FLIGHT.srgb_to_linear(), BagView.flags(ICON_SYMBOL, 0)))
	bag.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = bag
	instance.material_override = Materials.bag()
	_viewport.add_child(instance)
	var bounds: AABB = bag.mesh.get_aabb()
	var middle: Vector3 = bounds.get_center()
	_camera.look_at_from_position(middle + Vector3(0.55, 1.0, 0.8) * bounds.size.length(), middle)
	_camera.fov = 44.0
	for frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = _viewport.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	picture.save_png(ICON_DIR.path_join("splash.png"))
	var icon: Image = _rounded_ground()
	icon.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i.ZERO)
	icon.save_png(ICON_DIR.path_join("icon.png"))
	instance.queue_free()
	_viewport.size = Vector2i(SIZE, SIZE)
	_camera.fov = LENS


func _rounded_ground() -> Image:
	var ground: Image = Image.create_empty(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
	var half: float = ICON_SIZE * 0.5
	var inner: Vector2 = Vector2.ONE * (half - ICON_CORNER)
	for y: int in ICON_SIZE:
		for x: int in ICON_SIZE:
			var from_middle: Vector2 = Vector2(x + 0.5 - half, y + 0.5 - half).abs() - inner
			var distance: float = from_middle.max(Vector2.ZERO).length() - ICON_CORNER
			ground.set_pixel(x, y, Color(ICON_GROUND, clampf(0.5 - distance, 0.0, 1.0)))
	return ground
