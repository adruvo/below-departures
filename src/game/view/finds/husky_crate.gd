class_name HuskyCrate
extends ViewLayer
## A husky that waits for its flight in an open crate, and looks where the player points.

const NECK: Vector3 = Vector3(0.24, 0.36, 0.0)
const MOST: float = 1.25
const QUICK: float = 5.0
## So far away nobody sees where it looks.
const SEEN: float = 45.0

var told: Dictionary = {}

var _head: MeshInstance3D
var _floor: Plane


func set_up(stage: ViewStage) -> void:
	var told_crate: Dictionary = told.merged({"model": "finds/husky_crate"})
	var place: Transform3D = SceneryView.place_of(told_crate, stage.airport.size.x)
	var crate: Node3D = Node3D.new()
	crate.transform = place
	add_child(crate)
	Prop.single(crate, "finds/husky_crate", Vector3.ZERO)
	_head = Prop.single(crate, "finds/husky_head", NECK)
	_floor = Plane(Vector3.UP, place.origin.y + NECK.y)


func move(moment: ViewMoment) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or moment.distance > SEEN:
		return
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var spot: Variant = _floor.intersects_ray(
		camera.project_ray_origin(mouse), camera.project_ray_normal(mouse)
	)
	if spot == null:
		return
	var at: Vector3 = spot
	var way: Vector3 = _head.get_parent_node_3d().global_transform.affine_inverse() * at - NECK
	var wanted: float = clampf(atan2(-way.z, way.x), -MOST, MOST)
	_head.rotation.y = lerp_angle(_head.rotation.y, wanted, 1.0 - exp(-QUICK * moment.delta))
