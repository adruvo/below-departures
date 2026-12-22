class_name DayLight
extends Node3D
## Sun, sky and lamps through the day. The pit has its own warm light all day long, so the
## machine glows when the apron above goes dark.

const LEVEL: float = 5.0
const MOON: Color = Color(0.5, 0.62, 1.0)
const SUNRISE: float = 5.6
const SUNSET: float = 20.3
## How high the sun stands at noon, unless the look of the airport says more.
const HIGHEST: float = 58.0
## Fog lies upstairs, the machine below stays clear. How much
## denser it gets per unit of height, and how fast it comes.
const FOG_DENSITY: float = -0.14
const FOG_SPEED: float = 0.5
## How far the shadows of the sun reach, in distances of the camera: to the far edge of the picture.
const SHADOW_REACH: float = 2.0
## The reach changes in steps, or shadows would shimmer all the time while the camera zooms.
const SHADOW_STEP: float = 20.0
## The farthest reach, by quality.
const SHADOW_MOST: PackedFloat32Array = [80.0, 120.0, 160.0]
const SHADOW_SPLIT: float = 0.5
## From farther away reflections and the dark of corners are smaller than the eye can see.
const FINE_REACH: float = 200.0

var _look: AirportLook
var _sun: DirectionalLight3D
var _environment: Environment
var _sky: ShaderMaterial
var _pit: LampView = LampView.new()
## The hour on show.
var _hour: float = -1.0
var _fog: float = 0.0
var _apron_lamps: Array[SpotLight3D] = []
## Only where there are northern lights.
var _aurora: AuroraView


func _ready() -> void:
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_bias = 0.03
	_sun.shadow_normal_bias = 1.2
	# The camera looks down from afar: nothing stands in the first splits of four.
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_split_1 = SHADOW_SPLIT
	add_child(_sun)
	_environment = Environment.new()
	_sky = Materials.fresh("sky")
	var sky: Sky = Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	_environment.sky = sky
	_environment.background_mode = Environment.BG_SKY
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_environment.tonemap_exposure = 1.12
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.55
	_environment.glow_bloom = 0.04
	_environment.glow_hdr_threshold = 1.1
	_environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_environment.fog_height = LEVEL - 1.6
	_environment.fog_density = 0.0
	_environment.fog_sky_affect = 1.0
	_environment.adjustment_enabled = true
	_environment.adjustment_contrast = 1.06
	_environment.adjustment_saturation = 1.16
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	Events.setting_changed.connect(_on_setting_changed)
	_apply_quality()


## Hangs lamps over a pit of this size and masts over its stands.
func set_up(size: Vector2i, stands: Array[Vector2i], look: AirportLook) -> void:
	_look = look
	look.dress(_sky, "sky")
	add_child(_pit)
	_pit.set_up(size, look)
	if look.number("aurora", "land", 0.0) > 0.0:
		_aurora = AuroraView.new()
		add_child(_aurora)
		_aurora.set_up(size.x, look)
	for stand: Vector2i in stands:
		var spot: SpotLight3D = SpotLight3D.new()
		spot.light_color = Color(1.0, 0.93, 0.8)
		spot.spot_range = 17.0
		spot.spot_angle = 44.0
		spot.position = Vector3(stand.x + 3.6, LEVEL + 7.5, -1.0)
		add_child(spot)
		spot.look_at(Vector3(stand.x + 0.5, LEVEL, -7.0))
		_apron_lamps.append(spot)


func light_land(is_own: Callable) -> void:
	_hour = -1.0
	_pit.light_land(is_own)


func follow(distance: float) -> void:
	var quality: SettingsData.Quality = Settings.data.quality
	var reach: float = ceilf(distance * SHADOW_REACH / SHADOW_STEP) * SHADOW_STEP
	_sun.directional_shadow_max_distance = minf(reach, SHADOW_MOST[quality])
	var is_near: bool = distance < FINE_REACH
	_environment.ssao_enabled = is_near and quality != SettingsData.Quality.LOW
	_environment.ssr_enabled = is_near and quality == SettingsData.Quality.HIGH
	_pit.follow(distance)


## `share` 1 is thick fog. It comes and goes slowly.
func show_fog(share: float, delta: float) -> void:
	if _fog == share:
		return
	_fog = move_toward(_fog, share, delta * FOG_SPEED)
	_environment.fog_enabled = _fog > 0.0
	_environment.fog_height_density = FOG_DENSITY * _fog
	_hour = -1.0


## `hour` of the day, 0 to 24.
func show_hour(hour: float) -> void:
	if hour == _hour:
		return
	_hour = hour
	var course: float = inverse_lerp(
		_look.number("sunrise", "light", SUNRISE), _look.number("sunset", "light", SUNSET), hour
	)
	var height: float = sin(clampf(course, 0.0, 1.0) * PI)
	var day: float = smoothstep(0.0, 0.25, height)
	# The sun goes round the open side of the pit, so that the walls never shade the machine.
	var side: float = lerpf(100.0, -25.0, clampf(course, 0.0, 1.0))
	var highest: float = _look.number("highest", "light", HIGHEST)
	_sun.rotation_degrees = Vector3(-lerpf(minf(24.0, highest), highest, height), side, 0.0)
	var sunlight: Color = _look.color("low", "light").lerp(
		_look.color("noon", "light"), smoothstep(0.1, 0.6, height)
	)
	_sun.light_color = MOON.lerp(sunlight, day)
	_sun.light_energy = (
		lerpf(0.2, _look.number("strength", "light", 1.5), day) * (1.0 - 0.45 * _fog)
	)
	_environment.fog_light_color = Color(0.2, 0.24, 0.34).lerp(Color(0.8, 0.84, 0.88), day)
	_environment.ambient_light_energy = lerpf(0.4, _look.number("shade", "light", 0.6), day)
	_sky.set_shader_parameter("day", day)
	_sky.set_shader_parameter("dusk", (1.0 - smoothstep(0.1, 0.5, height)) * day)
	RenderingServer.global_shader_parameter_set(&"night", 1.0 - day)
	_pit.show_day(day)
	if _aurora != null:
		_aurora.show_day(day)
	for spot: SpotLight3D in _apron_lamps:
		spot.light_energy = lerpf(9.0, 0.0, day)
		spot.visible = day < 0.98


func _on_setting_changed(key: StringName) -> void:
	if key == &"quality" or key == &"":
		_apply_quality()


func _apply_quality() -> void:
	var quality: SettingsData.Quality = Settings.data.quality
	_environment.ssao_radius = 0.7
	_environment.ssao_intensity = 2.6
	_environment.ssao_light_affect = 0.15
	_environment.ssr_max_steps = 40
	var samples: PackedInt32Array = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
	get_viewport().msaa_3d = samples[quality] as Viewport.MSAA
	get_viewport().screen_space_aa = (
		Viewport.SCREEN_SPACE_AA_FXAA
		if quality == SettingsData.Quality.LOW
		else Viewport.SCREEN_SPACE_AA_DISABLED
	)
