extends Node
## Photographs every part for the build bar into assets/textures/parts/.
## Run: tools\build_thumbnails.cmd (needs a window, the pictures come from the renderer)

const SIZE: int = 256
const SETTLE_FRAMES: int = 6
## Model for parts whose name is not the name of a model.
const MODELS: Dictionary[String, String] = {
	"belt": "belt_straight",
	"fast_belt": "fast_belt_straight",
	"express_belt": "express_belt_straight",
	"sorter_track": "sorter_track_left",
}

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
	print("%d pictures in %s" % [PartCatalog.kinds().size(), PartCatalog.THUMBNAILS])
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
	_camera.fov = 24.0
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


func _photograph(kind: String) -> void:
	var name_of_model: String = MODELS.get(kind, kind)
	_model.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, name_of_model)
	var bounds: AABB = _model.mesh.get_aabb()
	var middle: Vector3 = bounds.get_center()
	var away: Vector3 = Vector3(0.75, 0.85, 1.0).normalized()
	_camera.look_at_from_position(middle + away * bounds.size.length() * 2.1, middle)
	for frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = _viewport.get_texture().get_image()
	picture.save_png(PartCatalog.THUMBNAILS.path_join(kind + ".png"))
