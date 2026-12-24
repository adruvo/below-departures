class_name PlaneView
extends Node3D
## One plane, always where its course says. Which model it is depends on how many bags it takes.

const JUMBO_BAGS: int = 80
const JET_BAGS: int = 40
const PROPELLERS: PackedFloat32Array = [-1.25, 1.25]
const PROPELLER_SPEED: float = 26.0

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


## Where the loader brings the bags.
func cargo_door() -> Vector3:
	return transform * Vector3(1.3, 0.98, 0.75)
