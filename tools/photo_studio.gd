extends SubViewport
## A small studio for pictures of single models: transparent ground, three lamps, one camera. What
## stands in it has the materials of the game, so a picture shows what the player will meet.

const LENS: float = 24.0
const SETTLE_FRAMES: int = 6
const RIM: int = 6
## Beside the hall, where neither its lamps nor its shade reach.
const PLACE: Vector3 = Vector3(-60.0, 0.0, -60.0)
## Turn and energy. The first one draws the shadows.
const LAMPS: Array[Array] = [
	[Vector3(-46.0, 38.0, 0.0), 1.15, "fff1dc"],
	[Vector3(-18.0, -64.0, 0.0), 0.35, "cfe0ff"],
	[Vector3(-24.0, 172.0, 0.0), 0.5, "ffffff"],
]
const AIR: Color = Color(0.8, 0.86, 1.0)
const AIR_ENERGY: float = 0.5

var _camera: Camera3D = Camera3D.new()
var _things: Array[MeshInstance3D] = []


func _init() -> void:
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_8X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_camera.fov = LENS
	add_child(_camera)
	for lamp: Array in LAMPS:
		var light: DirectionalLight3D = DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_energy = lamp[1]
		light.light_color = Color(str(lamp[2]))
		light.shadow_enabled = lamp == LAMPS[0]
		light.shadow_blur = 1.6
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		light.directional_shadow_max_distance = 30.0
		add_child(light)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = AIR
	world.environment.ambient_light_energy = AIR_ENERGY
	# Brass and steel are black without something to reflect.
	world.environment.sky = Sky.new()
	world.environment.sky.sky_material = ProceduralSkyMaterial.new()
	world.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	add_child(world)


func clear() -> void:
	for thing: MeshInstance3D in _things:
		thing.queue_free()
	_things.clear()


func put(mesh: Mesh, at: Vector3 = Vector3.ZERO, turn: float = 0.0) -> void:
	var thing: MeshInstance3D = MeshInstance3D.new()
	thing.mesh = mesh
	thing.material_override = Materials.prop()
	thing.position = PLACE + at
	thing.rotation_degrees.y = turn
	add_child(thing)
	_things.append(thing)


## Everything that stands here, seen from `way`, on a square of `side` pixels without empty air.
func take_all(way: Vector3, side: int) -> Image:
	var bounds: AABB = AABB()
	for thing: MeshInstance3D in _things:
		var box: AABB = thing.transform * thing.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var middle: Vector3 = bounds.get_center()
	var away: float = bounds.size.length() * 0.5 / sin(deg_to_rad(LENS) * 0.5)
	return squared(await take(middle + way.normalized() * away, middle, side * 3), side)


## One picture from `eye` towards `aim`, both in the world of the studio.
func take(eye: Vector3, aim: Vector3, pixels: int) -> Image:
	size = Vector2i.ONE * pixels
	_camera.look_at_from_position(eye, aim)
	for frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	return picture


## What is seen of a picture, in the middle of a square.
static func squared(picture: Image, side: int) -> Image:
	var seen: Image = picture.get_region(picture.get_used_rect())
	var room: int = side - 2 * RIM
	var share: float = float(room) / maxi(seen.get_width(), seen.get_height())
	var kept: Vector2i = Vector2i((Vector2(seen.get_size()) * share).round())
	seen.resize(maxi(kept.x, 1), maxi(kept.y, 1), Image.INTERPOLATE_LANCZOS)
	var square: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	square.blit_rect(
		seen, Rect2i(Vector2i.ZERO, seen.get_size()), (square.get_size() - seen.get_size()) / 2
	)
	return square
