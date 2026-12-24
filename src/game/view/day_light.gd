class_name DayLight
extends Node3D
## Sun, sky and lamps through the day. The pit has its own warm light all day long, so the
## machine glows when the apron above goes dark.

const LEVEL: float = 5.0
const MOON: Color = Color(0.5, 0.62, 1.0)
## Light of the masts on the apron, unless the look says otherwise.
const MAST: Color = Color(1.0, 0.93, 0.8)
const SUNRISE: float = 5.6
const SUNSET: float = 20.3
## How high the sun stands at noon, unless the look of the airport says more.
const HIGHEST: float = 58.0
## Fog lies upstairs, the machine below stays clear. How much
## denser it gets per unit of height, and how fast it comes.
const FOG_DENSITY: float = -0.022
const FOG_SPEED: float = 0.5
const MAST_ENERGY: float = 12.0
## How fast the lamps go out and on again.
const POWER_SPEED: float = 1.6
## What is left of the sun meanwhile, and of all the light there is.
const DARK_SUN: float = 0.12
const DARK_EXPOSURE: float = 0.42
## How long the picture is exposed.
const EXPOSURE: float = 1.12
const CONTRAST: float = 1.06
const SATURATION: float = 1.2
## Shadows are a little cool and lights a little warm: brightness, and the color it becomes.
const SPLIT_TONE: Dictionary[float, Color] = {
	0.0: Color(0.0, 0.0, 0.0),
	0.25: Color(0.25, 0.26, 0.297),
	0.6: Color(0.614, 0.603, 0.586),
	1.0: Color(1.0, 1.0, 1.0),
}
## How high the lamps in the terminal and in a yard beside the pit hang, and how far apart.
const ROOM_LAMP: float = 3.6
const ROOM_LAMP_GAP: float = 9.0
const ROOM_LAMP_REACH: float = 13.0
## A hall in the south is one long room: fewer lamps, but strong ones.
const CONCOURSE_LAMP_GAP: float = 10.0
const CONCOURSE_LAMP: float = 1.7
## How far the shadows of the sun reach, in distances of the camera: to the far edge of the picture.
const SHADOW_REACH: float = 2.0
## The reach changes in steps, or shadows would shimmer all the time while the camera zooms.
const SHADOW_STEP: float = 20.0
## The farthest reach, by quality.
const SHADOW_MOST: PackedFloat32Array = [80.0, 120.0, 160.0]
const SHADOW_SPLIT: float = 0.5
## Pixels of the shadow maps: of the sun, and of all lamps together.
const SUN_SHADOWS: PackedInt32Array = [2048, 4096, 4096]
const LAMP_SHADOWS: PackedInt32Array = [2048, 4096, 4096]
## How many of the pixels of the screen the world is drawn with. Text always has all of them.
const PIXELS: PackedFloat32Array = [0.75, 1.0, 1.0]
## From farther away the dark of corners is smaller than the eye can see.
const FINE_REACH: float = 200.0

## 1 at noon, 0 at night.
var day: float = 1.0
## 1 while the sun is low.
var dusk: float = 0.0

var _look: AirportLook
var _sun: DirectionalLight3D
var _environment: Environment
var _sky: ShaderMaterial
var _pit: LampView = LampView.new()
## The hour on show.
var _hour: float = -1.0
var _fog: float = 0.0
## 1 with light in the hall, 0 while the fuse is out.
var _power: float = 1.0
## Fog that never leaves this airport.
var _haze: float = 0.0
var _apron_lamps: Array[SpotLight3D] = []
## In the terminal and in the yard. Only airports that ask for them have these.
var _room_lamps: Array[OmniLight3D] = []
## How strong each of them is beside the others.
var _room_lamp_shares: PackedFloat32Array = PackedFloat32Array()
var _room_light: float = 0.0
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
	_environment.tonemap_exposure = EXPOSURE
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.55
	_environment.glow_bloom = 0.04
	_environment.glow_hdr_threshold = 1.1
	_environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_environment.fog_height = LEVEL - 1.6
	_environment.fog_density = 0.0
	_environment.fog_sky_affect = 1.0
	_environment.adjustment_enabled = true
	_environment.adjustment_contrast = CONTRAST
	_environment.adjustment_saturation = SATURATION
	_environment.adjustment_color_correction = _split_tone()
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	Events.setting_changed.connect(_on_setting_changed)
	_apply_quality()


static func _split_tone() -> GradientTexture1D:
	var tone: Gradient = Gradient.new()
	tone.offsets = PackedFloat32Array(SPLIT_TONE.keys())
	tone.colors = PackedColorArray(SPLIT_TONE.values())
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = tone
	return texture


## Hangs lamps over the pit of an airport and masts over its stands.
func set_up(airport: Airport, look: AirportLook) -> void:
	_look = look
	var size: Vector2i = airport.size
	look.dress(_sky, "sky")
	_haze = look.number("haze", "light", 0.0)
	_room_light = look.number("hall", "light", 0.0)
	_fog = _haze
	_apply_fog()
	add_child(_pit)
	_pit.set_up(size, airport.court(), look)
	if look.number("aurora", "land", 0.0) > 0.0:
		_aurora = AuroraView.new()
		add_child(_aurora)
		_aurora.set_up(size.x, look)
	for number: int in airport.stand_count():
		var stand: Vector2i = airport.chute_cell(number)
		var spot: SpotLight3D = SpotLight3D.new()
		spot.light_color = look.color_or("mast", "light", MAST)
		spot.spot_range = 17.0
		spot.spot_angle = 40.0
		spot.spot_angle_attenuation = 1.6
		spot.position = Vector3(stand.x + 3.6, LEVEL + 7.5, -1.0)
		add_child(spot)
		spot.look_at(Vector3(stand.x + 0.5, LEVEL, -7.0))
		_apron_lamps.append(spot)
	var yard: float = look.number("yard", "land", 0.0)
	if yard > 0.0:
		_hang_room_lamps(Vector2(size.x + yard * 0.5, 0.0), size.y)
	if _room_light > 0.0:
		_hang_room_lamps(Vector2(TerminalView.FRONT * 0.5, LEVEL), size.y)
	if look.has_group("concourse"):
		_hang_concourse_lamps(size)


## Along the hall in the south.
func _hang_concourse_lamps(size: Vector2i) -> void:
	var west: float = TerminalView.FRONT
	var length: float = size.x - west
	var count: int = roundi(length / CONCOURSE_LAMP_GAP)
	for index: int in count:
		var column: float = west + (index + 0.5) * length / count
		_hang_room_lamp(Vector3(column, ROOM_LAMP + 0.8, size.y + 5.0), CONCOURSE_LAMP)


## A row of lamps from north to south. `at` is its column and the height of the floor.
func _hang_room_lamps(at: Vector2, length: float) -> void:
	var count: int = maxi(roundi(length / ROOM_LAMP_GAP), 1)
	for index: int in count:
		_hang_room_lamp(Vector3(at.x, at.y + ROOM_LAMP, (index + 0.5) * length / count))


## `share` makes it stronger than the other lamps of the airport.
func _hang_room_lamp(at: Vector3, share: float = 1.0) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = _look.color("lamp", "light")
	lamp.omni_range = ROOM_LAMP_REACH
	lamp.position = at
	_room_lamp_shares.append(share)
	add_child(lamp)
	_room_lamps.append(lamp)


func light_land(is_own: Callable) -> void:
	_hour = -1.0
	_pit.light_land(is_own)


func follow(distance: float) -> void:
	var quality: SettingsData.Quality = Settings.data.quality
	var reach: float = ceilf(distance * SHADOW_REACH / SHADOW_STEP) * SHADOW_STEP
	_sun.directional_shadow_max_distance = minf(reach, SHADOW_MOST[quality])
	var is_near: bool = distance < FINE_REACH
	_environment.ssao_enabled = is_near and quality != SettingsData.Quality.LOW
	_pit.follow(distance)


## How far its light moves over the ground for every field it falls, towards the sun.
func sun_way() -> Vector2:
	var fall: Vector3 = -_sun.basis.z
	return Vector2(fall.x, fall.z) / minf(fall.y, -0.1)


## `share` 1 is thick fog. It comes and goes slowly.
func show_fog(share: float, delta: float) -> void:
	var wanted: float = maxf(share, _haze)
	if _fog == wanted:
		return
	_fog = move_toward(_fog, wanted, delta * FOG_SPEED)
	_apply_fog()


## The lamps over the machine go down when the fuse has blown, and what is left is red. The day
## outside goes down with them, or nobody would see it at noon.
func show_power(is_on: bool, delta: float) -> void:
	var wanted: float = 1.0 if is_on else 0.0
	if _power == wanted:
		return
	_power = move_toward(_power, wanted, delta * POWER_SPEED)
	_hour = -1.0


func _apply_fog() -> void:
	_environment.fog_enabled = _fog > 0.0
	_environment.fog_height_density = FOG_DENSITY * _fog
	var event: float = clampf((_fog - _haze) / (1.0 - _haze), 0.0, 1.0)
	RenderingServer.global_shader_parameter_set(&"fog_share", event)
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
	day = smoothstep(0.0, 0.25, height)
	dusk = (1.0 - smoothstep(0.1, 0.5, height)) * day
	# The sun goes round the open side of the pit, so that the walls never shade the machine.
	var side: float = lerpf(100.0, -25.0, clampf(course, 0.0, 1.0))
	var highest: float = _look.number("highest", "light", HIGHEST)
	_sun.rotation_degrees = Vector3(-lerpf(minf(24.0, highest), highest, height), side, 0.0)
	var sunlight: Color = _look.color("low", "light").lerp(
		_look.color("noon", "light"), smoothstep(0.1, 0.6, height)
	)
	_sun.light_color = MOON.lerp(sunlight, day)
	_sun.light_energy = (
		lerpf(0.2, _look.number("strength", "light", 1.5), day)
		* (1.0 - 0.45 * clampf((_fog - _haze) / (1.0 - _haze), 0.0, 1.0))
		* lerpf(DARK_SUN, 1.0, _power)
	)
	var mist: Color = Color(0.2, 0.24, 0.34).lerp(Color(0.66, 0.71, 0.76), day)
	# Where fog is at home, the low sun shines through it.
	_environment.fog_light_color = mist.lerp(
		_look.color("low", "light"), dusk * minf(_haze * 3.0, 0.7)
	)
	_environment.ambient_light_energy = lerpf(0.4, _look.number("shade", "light", 0.6), day)
	_environment.tonemap_exposure = EXPOSURE * lerpf(DARK_EXPOSURE, 1.0, _power)
	_sky.set_shader_parameter("day", day)
	_sky.set_shader_parameter("dusk", dusk)
	RenderingServer.global_shader_parameter_set(&"night", 1.0 - day)
	_pit.show_day(day, _power)
	if _aurora != null:
		_aurora.show_day(day)
	# The masts come on while the sun is still going down, so dusk has pools of light too.
	var masts: float = maxf(1.0 - day, smoothstep(0.3, 0.8, dusk))
	for spot: SpotLight3D in _apron_lamps:
		spot.light_energy = MAST_ENERGY * masts
		spot.visible = masts > 0.02
	for index: int in _room_lamps.size():
		var lamp: OmniLight3D = _room_lamps[index]
		lamp.light_energy = lerpf(_room_light * _room_lamp_shares[index], 0.0, day)
		lamp.visible = day < 0.98


func _on_setting_changed(key: StringName) -> void:
	if key == &"quality" or key == &"":
		_apply_quality()


func _apply_quality() -> void:
	var quality: SettingsData.Quality = Settings.data.quality
	_environment.ssao_radius = 0.7
	_environment.ssao_intensity = 2.6
	_environment.ssao_light_affect = 0.15
	var samples: PackedInt32Array = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
	var screen: Viewport = get_viewport()
	screen.msaa_3d = samples[quality] as Viewport.MSAA
	screen.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	screen.scaling_3d_scale = PIXELS[quality]
	screen.positional_shadow_atlas_size = LAMP_SHADOWS[quality]
	RenderingServer.directional_shadow_atlas_set_size(SUN_SHADOWS[quality], true)
	_environment.glow_enabled = quality != SettingsData.Quality.LOW
	get_tree().set_group(SoftPuff.IN_THE_AIR, &"amount_ratio", SoftPuff.share())
	screen.screen_space_aa = (
		Viewport.SCREEN_SPACE_AA_FXAA
		if quality == SettingsData.Quality.LOW
		else Viewport.SCREEN_SPACE_AA_DISABLED
	)
