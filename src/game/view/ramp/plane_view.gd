class_name PlaneView
extends Node3D
## One plane, always where its course says. Which model it is depends on how many bags it takes.

const JUMBO_BAGS: int = 80
const JET_BAGS: int = 40
const PROPELLERS: PackedFloat32Array = [-1.25, 1.25]
const PROPELLER_SPEED: float = 26.0

## Snow that slides off both wings when a plane begins to move.
const FLAKES: int = 70
const SNOW_SECONDS: float = 1.6
const WINGS: Vector3 = Vector3(0.7, 0.05, 2.4)

var _snow: GPUParticles3D
var _propellers: Array[MeshInstance3D] = []


static func model_for(bags: int) -> String:
	if bags >= JUMBO_BAGS:
		return "plane_jumbo"
	return "plane_jet" if bags >= JET_BAGS else "plane_prop"


static func create(model: String, color: Color) -> PlaneView:
	var plane: PlaneView = PlaneView.new()
	Prop.paint(Prop.single(plane, model, Vector3.ZERO), color)
	if model == "plane_prop":
		for side: float in PROPELLERS:
			plane._propellers.append(Prop.single(plane, "propeller", Vector3(1.24, 1.86, side)))
	return plane


func follow(course: PlaneCourse, now: float, seconds: float) -> void:
	transform = course.pose(now)
	if course.is_rolling(now):
		for propeller: MeshInstance3D in _propellers:
			propeller.rotate_x(seconds * PROPELLER_SPEED)


## Once for each plane.
func shed_snow() -> void:
	if _snow != null:
		return
	var course: ParticleProcessMaterial = ParticleProcessMaterial.new()
	course.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	course.emission_box_extents = WINGS
	course.direction = Vector3.LEFT
	course.spread = 30.0
	course.initial_velocity_min = 0.1
	course.initial_velocity_max = 0.5
	course.gravity = Vector3(0.0, -1.7, 0.0)
	course.scale_min = 0.5
	course.scale_max = 1.4
	var flake: SphereMesh = SphereMesh.new()
	flake.radius = 0.05
	flake.height = 0.07
	flake.radial_segments = 6
	flake.rings = 3
	var white: StandardMaterial3D = StandardMaterial3D.new()
	white.albedo_color = Color("f4f9fd")
	flake.material = white
	_snow = GPUParticles3D.new()
	_snow.amount = FLAKES
	_snow.lifetime = SNOW_SECONDS
	_snow.one_shot = true
	_snow.explosiveness = 0.7
	_snow.process_material = course
	_snow.draw_pass_1 = flake
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_snow.position = Vector3(-0.3, 1.5, 0.0)
	add_child(_snow)
	_snow.emitting = true


## Where the loader brings the bags.
func cargo_door() -> Vector3:
	return transform * Vector3(1.3, 0.98, 0.75)
