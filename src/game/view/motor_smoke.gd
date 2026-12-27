class_name MotorSmoke
extends Node3D
## Smoke over a tired motor, or a thing on the belt that grows when it stops, and a sign that is
## seen from everywhere.

const SMOKE_HEIGHT: float = 0.62
const ICON_HEIGHT: float = 0.9
const ICON_SIZE: float = 1.1
const READING_DISTANCE: float = 32.0
const THING_HEIGHT: float = 0.5
## A thing on the belt before the belt stands still and afterwards, and how fast it grows.
const SMALL: float = 0.55
const LARGE: float = 2.1
const GROWTH: float = 3.0

## The second of the day at which the belt stands still.
var stops_at: float = 0.0

var _smoke: GPUParticles3D = _new_smoke()
var _icon: Sprite3D = Sprite3D.new()
var _cell: Vector2i
## Where the sign stands when something lies on the belt: behind it, so that both can be seen.
var _beside: Vector3 = Vector3.ZERO
var _thing: MeshInstance3D


func _init() -> void:
	add_child(_smoke)
	_icon.texture = Ui.icon("warning")
	_icon.pixel_size = ICON_SIZE / _icon.texture.get_height()
	# It stands on its foot, so that it points at the belt from everywhere.
	_icon.offset.y = _icon.texture.get_height() * 0.5
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.no_depth_test = true
	_icon.shaded = false
	add_child(_icon)
	put_out()


func put_on(cell: Vector2i, thing: String = "") -> void:
	_cell = cell
	_smoke.position = Floors.spot(cell, SMOKE_HEIGHT)
	_smoke.emitting = thing.is_empty()
	_beside = Vector3.ZERO if thing.is_empty() else Vector3(0.0, 0.0, -1.1)
	if not thing.is_empty() and _thing == null:
		_thing = Prop.single(self, thing, Vector3.ZERO)
		_thing.scale = Vector3.ONE * SMALL
	if _thing != null:
		_thing.visible = not thing.is_empty()
		_thing.position = Floors.spot(cell, THING_HEIGHT)
	visible = true


func put_out() -> void:
	_smoke.emitting = false
	visible = false


## Smoke on the floor that is not on show is only told by the sign.
func move(moment: ViewMoment, time: float, now: float) -> void:
	_smoke.speed_scale = clampf(moment.tempo, 0.0, 2.0)
	if visible:
		var far: float = maxf(1.0, moment.distance / READING_DISTANCE)
		_icon.scale = Vector3.ONE * far
		_icon.position = Floors.spot(_cell, ICON_HEIGHT + 0.12 * sin(time * 3.0)) + _beside
		_smoke.visible = Floors.of(_cell) == moment.floor
		if _thing != null:
			var wanted: float = LARGE if now >= stops_at else SMALL
			var grown: float = 1.0 if Juice.reduced_motion else minf(moment.seconds * GROWTH, 1.0)
			_thing.scale = Vector3.ONE * lerpf(_thing.scale.x, wanted, grown)


static func _new_smoke() -> GPUParticles3D:
	var course: ParticleProcessMaterial = ParticleProcessMaterial.new()
	course.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	course.emission_sphere_radius = 0.18
	course.direction = Vector3.UP
	course.spread = 14.0
	course.gravity = Vector3(0.12, 0.25, 0.0)
	course.initial_velocity_min = 0.9
	course.initial_velocity_max = 1.4
	course.scale_min = 0.7
	course.scale_max = 1.3
	course.scale_curve = SoftPuff.fading([Vector2(0.0, 0.35), Vector2(1.0, 1.9)])
	course.alpha_curve = SoftPuff.fading([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	var smoke: GPUParticles3D = GPUParticles3D.new()
	smoke.amount = 60
	smoke.lifetime = 3.6
	smoke.preprocess = smoke.lifetime
	smoke.process_material = course
	smoke.draw_pass_1 = SoftPuff.mesh(1.5, Color(0.3, 0.3, 0.33))
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke
