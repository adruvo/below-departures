class_name TieView
extends ViewLayer
## Lines on the floor and over belts from a hold bar to the field it waits for, and a frame
## around that field.

const ABOVE: float = 0.014
## Where a machine stands the line goes over it, or nobody could follow it.
const OVER_MACHINES: float = 0.595
const WIDE: float = 0.075
const FRAME: float = 1.16
const INK: float = 0.95
const PAINT: Color = Color("f2efe4")
## A line is broken into strokes, so that it is no edge of a belt.
const STROKE: float = 0.3
const GAP: float = 0.18

var _airport: Airport
var _strokes: MultiMesh = MultiMesh.new()


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	_strokes.transform_format = MultiMesh.TRANSFORM_3D
	_strokes.mesh = plane
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _strokes
	var material: ShaderMaterial = Materials.fresh("floor_paint")
	material.set_shader_parameter("paint", PAINT)
	material.set_shader_parameter("ink", INK)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func rebuild() -> void:
	var places: Array[Transform3D] = []
	for bar: Dictionary in _airport.sim.parts_of(PartCatalog.index_of("hold_bar")):
		var hold: HoldNow = HoldNow.read(bar)
		if hold != null and hold.by == HoldNow.FIELD:
			for stroke: Transform3D in strokes(Fields.cell(bar), hold.cell):
				places.append(_over_machines(stroke))
	_strokes.instance_count = places.size()
	for index: int in places.size():
		_strokes.set_instance_transform(index, places[index])


func _over_machines(stroke: Transform3D) -> Transform3D:
	var at: Vector2i = Floors.on(
		int(stroke.origin.y > Floors.HEIGHT), Vector2i(Vector2(stroke.origin.x, stroke.origin.z))
	)
	var is_taken: bool = not _airport.sim.part_at(at).is_empty()
	return stroke.translated(Vector3.UP * (OVER_MACHINES - ABOVE)) if is_taken else stroke


## The strokes of one tie: along the rows first, then along the columns, as belts lie.
static func strokes(from: Vector2i, to: Vector2i) -> Array[Transform3D]:
	var start: Vector3 = Floors.spot(from, ABOVE)
	var end: Vector3 = Floors.spot(to, ABOVE)
	var corner: Vector3 = Vector3(end.x, start.y, start.z)
	var found: Array[Transform3D] = _line(start, corner)
	found.append_array(_line(corner, end))
	var half: float = FRAME * 0.5
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var middle: Vector3 = end + side * half
		found.append(_stroke(middle, side.rotated(Vector3.UP, PI * 0.5), FRAME + WIDE))
	return found


static func _line(from: Vector3, to: Vector3) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	var length: float = from.distance_to(to)
	var count: int = floori(length / (STROKE + GAP))
	for index: int in count:
		var way: Vector3 = from.direction_to(to)
		found.append(_stroke(from + way * (index + 0.5) * length / count, way, STROKE))
	return found


static func _stroke(middle: Vector3, way: Vector3, length: float) -> Transform3D:
	var turn: Basis = Basis(Vector3.UP, atan2(-way.z, way.x))
	return Transform3D(turn * Basis.from_scale(Vector3(length, 1.0, WIDE)), middle)
