class_name DayLight
extends Node3D
## Sun, sky and lamps through the day. The pit has its own warm light all day long, so the
## machine glows when the apron above goes dark.

const LEVEL: float = 5.0
const LAMP_EVERY: float = 9.0
const LAMP_COLOR: Color = Color(1.0, 0.78, 0.52)
const SUN_NOON: Color = Color(1.0, 0.965, 0.9)
const SUN_LOW: Color = Color(1.0, 0.62, 0.34)
const MOON: Color = Color(0.5, 0.62, 1.0)
const SUNRISE: float = 5.6
const SUNSET: float = 20.3

var _sun: DirectionalLight3D
var _environment: Environment
var _sky: ShaderMaterial
var _pit_lamps: Array[OmniLight3D] = []
var _apron_lamps: Array[SpotLight3D] = []


func _ready() -> void:
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_bias = 0.03
	_sun.shadow_normal_bias = 1.2
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_blend_splits = true
	_sun.light_angular_distance = 0.6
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
	_environment.adjustment_enabled = true
	_environment.adjustment_contrast = 1.06
	_environment.adjustment_saturation = 1.16
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	Events.setting_changed.connect(_on_setting_changed)
	_apply_quality()


## Hangs lamps over a pit of this size and masts over its stands.
func set_up(size: Vector2i, stands: Array[Vector2i]) -> void:
	var across: int = maxi(roundi(size.x / LAMP_EVERY), 1)
	var down: int = maxi(roundi(size.y / LAMP_EVERY), 1)
	for x: int in across:
		for z: int in down:
			var lamp: OmniLight3D = OmniLight3D.new()
			lamp.light_color = LAMP_COLOR
			lamp.omni_range = LAMP_EVERY * 1.25
			lamp.omni_attenuation = 1.2
			lamp.position = Vector3((x + 0.5) * size.x / across, 4.6, (z + 0.5) * size.y / down)
			add_child(lamp)
			_pit_lamps.append(lamp)
	for stand: Vector2i in stands:
		var spot: SpotLight3D = SpotLight3D.new()
		spot.light_color = Color(1.0, 0.93, 0.8)
		spot.spot_range = 17.0
		spot.spot_angle = 44.0
		spot.position = Vector3(stand.x + 3.6, LEVEL + 7.5, -1.0)
		add_child(spot)
		spot.look_at(Vector3(stand.x + 0.5, LEVEL, -7.0))
		_apron_lamps.append(spot)


## `hour` of the day, 0 to 24.
func show_hour(hour: float) -> void:
	var course: float = inverse_lerp(SUNRISE, SUNSET, hour)
	var height: float = sin(clampf(course, 0.0, 1.0) * PI)
	var day: float = smoothstep(0.0, 0.25, height)
	# The sun goes round the open side of the pit, so that the walls never shade the machine.
	var side: float = lerpf(100.0, -25.0, clampf(course, 0.0, 1.0))
	_sun.rotation_degrees = Vector3(-lerpf(24.0, 58.0, height), side, 0.0)
	_sun.light_color = MOON.lerp(SUN_LOW.lerp(SUN_NOON, smoothstep(0.1, 0.6, height)), day)
	_sun.light_energy = lerpf(0.2, 1.5, day)
	_environment.ambient_light_energy = lerpf(0.4, 0.6, day)
	_sky.set_shader_parameter("day", day)
	_sky.set_shader_parameter("dusk", (1.0 - smoothstep(0.1, 0.5, height)) * day)
	RenderingServer.global_shader_parameter_set(&"night", 1.0 - day)
	for lamp: OmniLight3D in _pit_lamps:
		lamp.light_energy = lerpf(2.4, 1.5, day)
	for spot: SpotLight3D in _apron_lamps:
		spot.light_energy = lerpf(9.0, 0.0, day)
		spot.visible = day < 0.98


func _on_setting_changed(key: StringName) -> void:
	if key == &"quality" or key == &"":
		_apply_quality()


func _apply_quality() -> void:
	var quality: SettingsData.Quality = Settings.data.quality
	_environment.ssao_enabled = quality != SettingsData.Quality.LOW
	_environment.ssao_radius = 0.7
	_environment.ssao_intensity = 2.6
	_environment.ssao_light_affect = 0.15
	_environment.ssr_enabled = quality == SettingsData.Quality.HIGH
	_environment.ssr_max_steps = 40
	_environment.ssil_enabled = quality == SettingsData.Quality.HIGH
	_environment.ssil_intensity = 0.7
	_sun.directional_shadow_max_distance = 150.0 if quality == SettingsData.Quality.HIGH else 95.0
	if quality == SettingsData.Quality.LOW:
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	else:
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	var samples: PackedInt32Array = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
	get_viewport().msaa_3d = samples[quality] as Viewport.MSAA
	get_viewport().screen_space_aa = (
		Viewport.SCREEN_SPACE_AA_FXAA
		if quality == SettingsData.Quality.LOW
		else Viewport.SCREEN_SPACE_AA_DISABLED
	)
