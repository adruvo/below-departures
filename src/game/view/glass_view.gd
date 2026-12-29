class_name GlassView
extends ViewLayer
## The floor of the hall upstairs, on the one evening on which somebody turns it on: glass over the
## whole pit, with everybody who ever flew from here standing on it and looking down.

const LEVEL: float = DayLight.LEVEL
## Fields from one of them to the next, and how far from the way of the last bag they still stand.
const APART: float = 2.3
const REACH: float = 12.0
const LOOKS: int = 6
const FRIENDS: int = 8
const FEW_FRIENDS: int = 3
const CIRCLE: float = 1.9
## Fields beside the way.
const ASIDE: float = 4.2
const THING_SIZE: float = 1.5
## How fast the glass turns on, in fields a second.
const WAVE: float = 22.0
const DARK_SPEED: float = 0.35
const TURN_SPEED: float = 2.5
const LAMP: Color = Color(1.0, 0.8, 0.5)
const LAMP_ENERGY: float = 5.0
const BAG_LAMP: float = 3.0

## 1 when the lights in the hall are down.
var darkness: float = 0.0

var _airport: Airport
var _figures: Figures
var _panes: ShaderMaterial
var _is_dark: bool = false
var _is_on: bool = false
var _radius: float = 0.0
var _from: Vector2 = Vector2.ZERO
var _look_at: Vector2 = Vector2.ZERO
var _bag_at: Vector2 = Vector2.ZERO
var _lamps: Array[OmniLight3D] = []
var _bag_lamp: OmniLight3D
var _speaking: int = -1


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport


func dim() -> void:
	_is_dark = true


## The glass comes on around the opening the last bag comes from. `to` is its gate.
func turn_on(from: Vector2, to: Vector2, guests: Array[FinaleGuests.Guest]) -> void:
	if _is_on:
		return
	_is_on = true
	_from = from
	_look_at = from
	_bag_at = from
	_lay_glass()
	_figures = Figures.inside(
		AABB(
			Vector3(-2.0, LEVEL - 1.0, -2.0),
			Vector3(_airport.size.x + 4.0, 5.0, _airport.size.y + 4.0)
		)
	)
	add_child(_figures)
	_gather(from, to, guests)
	_bag_lamp = _lamp(Vector3(from.x, 2.2, from.y), 7.0)
	_bag_lamp.light_energy = BAG_LAMP


## Everybody looks there from now on.
func follow(spot: Vector2) -> void:
	_bag_at = spot


## The light goes to this group, -1 for none.
func light(guest: int) -> void:
	_speaking = guest


## Where the group stands that speaks, INF for none.
func speaker() -> Vector2:
	if _speaking < 0 or not _is_on:
		return Vector2.INF
	var at: Vector3 = _lamps[_speaking].position
	return Vector2(at.x, at.z)


func is_on() -> bool:
	return _is_on


func move(moment: ViewMoment) -> void:
	darkness = move_toward(darkness, 1.0 if _is_dark else 0.0, moment.delta * DARK_SPEED)
	if not _is_on:
		return
	_radius += moment.delta * WAVE
	_look_at = _look_at.lerp(_bag_at, 1.0 - exp(-TURN_SPEED * moment.delta))
	_figures.pass_time(moment.delta)
	_figures.gather(_look_at, _from, _radius)
	_panes.set_shader_parameter("radius", _radius)
	_panes.set_shader_parameter("bag", _look_at)
	_bag_lamp.position = Vector3(_look_at.x, _bag_lamp.position.y, _look_at.y)
	for index: int in _lamps.size():
		var wanted: float = LAMP_ENERGY if index == _speaking else 0.0
		var lamp: OmniLight3D = _lamps[index]
		lamp.light_energy = move_toward(lamp.light_energy, wanted, moment.delta * LAMP_ENERGY)
		lamp.visible = lamp.light_energy > 0.0


func _lay_glass() -> void:
	_panes = Materials.fresh("glass_floor")
	_panes.set_shader_parameter("from", _from)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(_airport.size)
	var glass: MeshInstance3D = MeshInstance3D.new()
	glass.mesh = plane
	glass.material_override = _panes
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = Vector3(_airport.size.x * 0.5, LEVEL, _airport.size.y * 0.5)
	add_child(glass)


## A group from every airport beside the way, and all the others around them.
func _gather(from: Vector2, to: Vector2, guests: Array[FinaleGuests.Guest]) -> void:
	var middles: PackedVector2Array = []
	var side: Vector2 = (to - from).normalized().orthogonal() * ASIDE
	var room: Rect2 = Rect2(Vector2.ZERO, _airport.size).grow(-CIRCLE - 0.6)
	for index: int in guests.size():
		var at: Vector2 = from.lerp(to, (index + 0.5) / guests.size())
		at += side if index % 2 == 0 else -side
		middles.append(at.clamp(room.position, room.end))
	var spots: PackedVector2Array = _spots_beside(from, to, middles)
	for look: int in LOOKS:
		var most: int = ceili(float(spots.size() + guests.size() * FRIENDS) / LOOKS) + 1
		_figures.add_model("passenger_%d" % look, most)
	for index: int in guests.size():
		_place_group(middles[index], guests[index])
	for index: int in spots.size():
		_stand(spots[index], index)


func _place_group(middle: Vector2, guest: FinaleGuests.Guest) -> void:
	var count: int = FRIENDS if guest.is_pleased else FEW_FRIENDS
	for index: int in count:
		var angle: float = TAU * (index + 0.5) / count
		_stand(middle + Vector2.from_angle(angle) * CIRCLE, index)
	var at: Vector3 = Vector3(middle.x, LEVEL, middle.y)
	if guest.is_pleased:
		Prop.single(self, guest.model, at).scale = Vector3.ONE * THING_SIZE
	var lamp: OmniLight3D = _lamp(at + Vector3.UP * 2.4, 6.0)
	lamp.visible = false
	_lamps.append(lamp)


func _stand(at: Vector2, number: int) -> void:
	var figure: Figure = _figures.take("passenger_%d" % (number % LOOKS))
	if figure == null:
		return
	figure.level = LEVEL
	figure.has_case = number % 3 == 0
	figure.place(at, -(_from - at).angle(), -1.0)
	_figures.show_figure(figure)


## Not in rows, not in a group, and only where the last bag passes below.
func _spots_beside(from: Vector2, to: Vector2, middles: PackedVector2Array) -> PackedVector2Array:
	var spots: PackedVector2Array = []
	var fields: Vector2i = Vector2i(Vector2(_airport.size) / APART)
	for number: int in fields.x * fields.y:
		var share: Vector2 = Vector2(fposmod(number * 0.7549, 1.0), fposmod(number * 0.5698, 1.0))
		var field: Vector2 = Vector2(number % fields.x, floorf(float(number) / fields.x))
		var spot: Vector2 = (field + Vector2(0.15, 0.15) + share * 0.7) * APART
		var away: float = Geometry2D.get_closest_point_to_segment(spot, from, to).distance_to(spot)
		var is_free: bool = true
		for middle: Vector2 in middles:
			is_free = is_free and middle.distance_to(spot) > CIRCLE + 1.4
		if is_free and away < REACH * (0.5 + 0.5 * share.x):
			spots.append(spot)
	return spots


func _lamp(at: Vector3, reach: float) -> OmniLight3D:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = LAMP
	lamp.omni_range = reach
	lamp.light_energy = 0.0
	lamp.position = at
	add_child(lamp)
	return lamp
