class_name SoftPuff
extends RefCounted
## A round soft cloud that always faces the camera, for smoke and mist.

## A cloud fades within this share of its size before the ground or a wall cuts it off.
const EDGE: float = 0.35

const IN_THE_AIR: StringName = &"in_the_air"
const LOW_SHARE: float = 0.4


## How dense a cloud is during its life: it grows out of nothing and fades again.
static func come_and_go() -> CurveTexture:
	return fading(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 1.0), Vector2(1.0, 0.0)]))


## A course of values over the life of a cloud.
static func fading(points: PackedVector2Array) -> CurveTexture:
	var curve: Curve = Curve.new()
	curve.max_value = 2.0
	for point: Vector2 in points:
		curve.add_point(point)
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = curve
	return texture


## Dense in the middle, nothing at the rim.
static func picture() -> GradientTexture2D:
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	fade.colors = PackedColorArray(
		[Color.WHITE, Color(1.0, 1.0, 1.0, 0.6), Color(1.0, 1.0, 1.0, 0.0)]
	)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


static func mesh(size: float, color: Color) -> QuadMesh:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.disable_fog = true
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = color
	paint.albedo_texture = picture()
	paint.proximity_fade_enabled = true
	paint.proximity_fade_distance = size * EDGE
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = paint
	return quad


## In the air at every quality, but fewer where the picture has to be cheap.
static func thin_out(cloud: GPUParticles3D) -> void:
	cloud.add_to_group(IN_THE_AIR)
	cloud.amount_ratio = share()


## How much of what is in the air the chosen quality shows.
static func share() -> float:
	return LOW_SHARE if Settings.data.quality == SettingsData.Quality.LOW else 1.0
