class_name CourtView
extends ViewLayer
## The yard in the open that the hall goes around: its ground, one step below the floor, and what
## stands there from the first day. What money builds there comes from WorksView. A thing with
## `until` fills the plot of a landmark and is gone when that one is built, and so is everything
## that lies on the ground of the landmark.

## How far the yard lies below the floor of the hall.
const LEVEL: float = -0.45

## A tree needs no more ground than its trunk.
const TRUNK: float = 0.5

var _things: SceneryView
var _stage: ViewStage
var _built: PackedStringArray = PackedStringArray()


func set_up(stage: ViewStage) -> void:
	var area: Rect2 = stage.airport.court()
	if not area.has_area():
		return
	_stage = stage
	_lay_ground(area, stage.look)
	_built = _works_of(stage)
	_furnish()


## What stands in the yard today besides the landmarks.
static func things_now(stage: ViewStage) -> Array:
	return things_beside(stage.look, _works_of(stage))


## What is left of the yard when these landmarks stand.
static func things_beside(look: AirportLook, works: PackedStringArray) -> Array:
	var taken: Array[Rect2] = []
	for work: String in works:
		for thing: Dictionary in look.work(work):
			if str(thing["from"]) == "court":
				taken.append(ground_of(thing))
	return look.things_in_court().filter(
		func(thing: Dictionary) -> bool:
			if works.has(str(thing.get("until", ""))):
				return false
			var ground: Rect2 = ground_of(thing)
			return not taken.any(func(other: Rect2) -> bool: return other.intersects(ground))
	)


## The ground under a thing of the yard. People walk below the leaves of a tree.
static func ground_of(thing: Dictionary) -> Rect2:
	var place: Transform3D = SceneryView.place_of(thing, 0.0)
	if str(thing["model"]).contains("tree_"):
		var trunk: Vector2 = Vector2.ONE * TRUNK
		return Rect2(Vector2(place.origin.x, place.origin.z) - trunk * 0.5, trunk)
	return Prop.footprint(str(thing["model"]), place)


func refresh_books() -> void:
	if _stage == null:
		return
	var works: PackedStringArray = _works_of(_stage)
	if works != _built:
		_built = works
		_things.queue_free()
		_furnish()


func move(moment: ViewMoment) -> void:
	if _things != null:
		_things.move(moment.seconds)


func _furnish() -> void:
	_things = SceneryView.of(things_beside(_stage.look, _built), 0.0)
	add_child(_things)


static func _works_of(stage: ViewStage) -> PackedStringArray:
	var works: PackedStringArray = PackedStringArray()
	for work: String in stage.look.works():
		if stage.airport.sim.has_work(work):
			works.append(work)
	return works


func _lay_ground(area: Rect2, look: AirportLook) -> void:
	var ground: ShaderMaterial = Materials.fresh("court")
	look.dress(ground, "court")
	var ways: PackedVector4Array = look.rows("ways", "court")
	ground.set_shader_parameter("paths", ways)
	ground.set_shader_parameter("path_count", ways.size())
	var squares: PackedVector3Array = PackedVector3Array()
	for row: Vector4 in look.rows("plazas", "court"):
		squares.append(Vector3(row.x, row.y, row.z))
	ground.set_shader_parameter("squares", squares)
	ground.set_shader_parameter("square_count", squares.size())
	var foot: float = -GroundView.DEPTH
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(area.size.x, LEVEL - foot, area.size.y)
	box.material = ground
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	var middle: Vector2 = area.get_center()
	node.position = Vector3(middle.x, (LEVEL + foot) * 0.5, middle.y)
	add_child(node)
