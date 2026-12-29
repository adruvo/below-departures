class_name GlassView
extends ViewLayer
## The floor of the hall upstairs, on the one evening on which somebody turns it on: glass over the
## whole pit, and those who ever flew from here around the one light that is left. It rides with the
## last bag.

const LEVEL: float = DayLight.LEVEL
## How fast the glass turns on, in fields a second.
const WAVE: float = 16.0
const DARK_SPEED: float = 0.3
## The glass is drawn in so many frames before it is needed, with nothing to be seen of it. The
## graphics card builds its shader then and not on the last evening.
const UNSEEN: int = 4
const FOLLOW_SPEED: float = 3.0
const LIGHT: StringName = &"last_bag"
## How far the light of the bag reaches, how strong it is, and how fast it comes.
const REACH: float = 4.6
const STRENGTH: float = 2.6
const LIGHT_SPEED: float = 1.3
## Over whoever speaks.
const LAMP: Color = Color(1.0, 0.8, 0.5)
const LAMP_ENERGY: float = 1.6
const LAMP_REACH: float = 4.0
## At the plane, once the bag is in it.
const PLANE_ENERGY: float = 4.5
const PLANE_REACH: float = 13.0

## 1 when the lights in the hall are down.
var darkness: float = 0.0

var _airport: Airport
var _rig: CameraRig
var _crowd: GlassCrowd
var _panes: ShaderMaterial
var _glass: MeshInstance3D
var _unseen: int = UNSEEN
var _is_dark: bool = false
var _is_on: bool = false
var _has_light: bool = false
var _radius: float = 0.0
var _light: float = 0.0
var _from: Vector2 = Vector2.ZERO
var _bag_at: Vector2 = Vector2.ZERO
## Where the light is: it runs after the bag, and is never far behind.
var _lit: Vector2 = Vector2.ZERO
## From a field of the pit to the pane through which the eye sees it.
var _over: Vector2 = Vector2.ZERO
var _gone: float = 0.0
var _lamp: OmniLight3D
var _speaking: int = -1
var _plane: Vector3 = Vector3.INF


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	_rig = stage.rig


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(LIGHT, Vector4(0.0, 0.0, 1.0, 0.0))


## The last evening is still to come here.
func prepare() -> void:
	_lay_glass()


## `guests` will come once the glass is on.
func dim(guests: Array[FinaleGuests.Guest]) -> void:
	_is_dark = true
	ModelLibrary.fetch(GlassCrowd.models_of(guests))


## The glass comes on around the beginning of the way that the last bag goes. `away` and `yaw` are
## from where the camera will look at it.
func turn_on(way: FinaleWay, guests: Array[FinaleGuests.Guest], away: float, yaw: float) -> void:
	if _is_on:
		return
	_is_on = true
	_from = way.fields[0]
	_bag_at = _from
	_lit = _from
	_glass.show()
	_panes.set_shader_parameter("from", _from)
	_over = CameraRig.leaning(away, yaw) * LEVEL
	var seen: PackedVector2Array = []
	for field: Vector2 in way.fields:
		seen.append(field + _over)
	_crowd = GlassCrowd.new()
	add_child(_crowd)
	_crowd.set_up(seen, way.times, _airport.size, guests)
	_lamp = OmniLight3D.new()
	_lamp.light_color = LAMP
	_lamp.omni_range = LAMP_REACH
	_lamp.light_energy = 0.0
	# No bright dot in the glass beside the bag.
	_lamp.light_specular = 0.0
	add_child(_lamp)


## The light and all eyes go there from now on.
func follow(spot: Vector2) -> void:
	if not _is_on:
		return
	if not _has_light:
		_has_light = true
		_lit = spot
	_bag_at = spot
	_gone = _crowd.gone_at(spot + _over, _gone)


## How many of the groups the bag has come to.
func passed() -> int:
	return _crowd.passed(_gone) if _is_on else 0


## The light has gone up into the plane.
func lift_light(to: Vector2) -> void:
	_has_light = false
	_speaking = -1
	_plane = Vector3(to.x, LEVEL + 3.5, to.y)


## This group speaks, -1 for none.
func light(guest: int) -> void:
	_speaking = guest
	if guest >= 0 and _is_on:
		var at: Vector2 = _crowd.middle_of(guest)
		_lamp.position = Vector3(at.x, LEVEL + 2.2, at.y)


func is_on() -> bool:
	return _is_on


func move(moment: ViewMoment) -> void:
	darkness = move_toward(darkness, 1.0 if _is_dark else 0.0, moment.delta * DARK_SPEED)
	if _glass == null:
		return
	if not _is_on:
		_unseen -= 1
		_glass.visible = _unseen > 0
		return
	_radius += moment.delta * WAVE
	_lit = _lit.lerp(_bag_at, 1.0 - exp(-FOLLOW_SPEED * moment.delta))
	_light = move_toward(_light, 1.0 if _has_light else 0.0, moment.delta * LIGHT_SPEED)
	var strength: float = maxf(_light * STRENGTH, 0.0001)
	RenderingServer.global_shader_parameter_set(LIGHT, Vector4(_lit.x, _lit.y, REACH, strength))
	var pane: Vector2 = _rig.point_over(_lit, LEVEL)
	_crowd.watch(pane, _gone, _from, _radius, moment.delta)
	_panes.set_shader_parameter("radius", _radius)
	_panes.set_shader_parameter("bag", pane)
	var wanted: float = LAMP_ENERGY if _speaking >= 0 else 0.0
	if _plane != Vector3.INF and _lamp.light_energy < 0.05:
		_lamp.position = _plane
		_lamp.omni_range = PLANE_REACH
	if _plane != Vector3.INF and _lamp.position == _plane:
		wanted = PLANE_ENERGY
	_lamp.light_energy = move_toward(_lamp.light_energy, wanted, moment.delta * LAMP_ENERGY * 2.0)
	_lamp.visible = _lamp.light_energy > 0.0


func _lay_glass() -> void:
	_panes = Materials.fresh("glass_floor")
	_panes.set_shader_parameter("radius", 0.0)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(_airport.size)
	_glass = MeshInstance3D.new()
	_glass.mesh = plane
	_glass.material_override = _panes
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.position = Vector3(_airport.size.x * 0.5, LEVEL, _airport.size.y * 0.5)
	add_child(_glass)
