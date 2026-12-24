class_name ConcourseView
extends ViewLayer
## The hall along the south edge of the pit, for an airport whose people check in there: a strip of
## the floor of the house at the level of the machine and a road with taxis before it. `concourse`
## in the look says how deep both are and what stands there, once for every pier.

## The foot of the block that the airport stands on.
const DEPTH: float = 1.3
## The beam along the pit is in between.
const EDGE: float = 0.24


## How far the strip and its road reach south of the pit. 0 where there is none.
static func depth_of(look: AirportLook) -> float:
	if not look.has_group("concourse"):
		return 0.0
	return look.number("hall", "concourse", 0.0) + look.number("road", "concourse", 0.0)


func set_up(stage: ViewStage) -> void:
	var airport: Airport = stage.airport
	var look: AirportLook = stage.look
	if not look.has_group("concourse"):
		return
	position.z = airport.size.y
	_build_ground(airport.size.x, look)
	var every: float = look.number("every", "concourse", airport.size.x)
	var things: Dictionary[String, Array] = {}
	var concourse: Dictionary = look.group("concourse")
	for pier: int in int(airport.size.x / every):
		Prop.sort_things(Fields.list(concourse, "things"), Vector3(pier * every, 0.0, 0.0), things)
	# The end of it below the terminal has a front of its own.
	Prop.sort_things(Fields.list(concourse, "once"), Vector3.ZERO, things)
	Prop.scatter(self, things)
	for model: String in things:
		for place: Transform3D in things[model]:
			var ground: Rect2 = Prop.footprint(model, place)
			stage.taken_south.append(Rect2(ground.position + Vector2(0.0, position.z), ground.size))
			var there: Transform3D = place.translated(Vector3(0.0, 0.0, position.z))
			stage.seats_south.append_array(Seats.of(model, there))


func _build_ground(width: float, look: AirportLook) -> void:
	var stone: ShaderMaterial = Materials.fresh("concourse")
	look.dress(stone, "floor")
	stone.set_shader_parameter("edge", position.z)
	stone.set_shader_parameter("hall", look.number("hall", "concourse", 0.0))
	stone.set_shader_parameter("band_color", look.color("band", "concourse"))
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width + GroundView.WEST, DEPTH, depth_of(look) - EDGE)
	box.material = stone
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.position = Vector3((width - GroundView.WEST) * 0.5, -DEPTH * 0.5, EDGE + box.size.z * 0.5)
	add_child(node)
