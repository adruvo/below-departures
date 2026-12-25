class_name EveningFloorView
extends ViewLayer
## What the calendar does to the floor: the windows that passengers look down through, there every
## day, and the red tape around ground that is closed until tomorrow night.

const GLASS: String = "keepsakes/glass_field"
const POST: String = "keepsakes/tape_post"
const SPAN: String = "keepsakes/tape_span"
## Fields between two posts.
const APART: int = 2

## Lines of a chalk cross, in fields.
const CHALK: Vector2 = Vector2(0.86, 0.06)
const CHALK_HEIGHT: float = 0.012

var _airport: Airport
var _tape: Node3D
var _crosses: Node3D
var _taped: Array[Rect2i] = []


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	var windows: Array[Transform3D] = []
	for cell: Vector2i in glass(_airport):
		var middle: Vector3 = Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
		windows.append(Transform3D(Basis.IDENTITY, middle))
	if not windows.is_empty():
		Prop.many(self, GLASS, windows)
	refresh_books()
	_mark_places()
	_airport.turned.connect(refresh_books)
	_airport.turned.connect(_mark_places)


func refresh_books() -> void:
	var areas: Array[Rect2i] = tape(_airport)
	if areas == _taped:
		return
	_taped = areas
	if _tape != null:
		_tape.queue_free()
	_tape = Node3D.new()
	add_child(_tape)
	for area: Rect2i in areas:
		_fence(area)


## Fields of the floor that are a window.
static func glass(airport: Airport) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if airport.map.has("glass"):
		for pair: Array in Fields.list(airport.map, "glass"):
			var x: int = pair[0]
			var y: int = pair[1]
			cells.append(Vector2i(x, y))
	return cells


## Ground that is taped off tonight and tomorrow.
static func tape(airport: Airport) -> Array[Rect2i]:
	var areas: Array[Rect2i] = []
	if airport.map.has("tape"):
		for area: Array in Fields.list(airport.map, "tape"):
			areas.append(Rect2i(Fields.area(area)))
	return areas


## Where a belt would bring something to light, as far as somebody has heard of it.
static func crosses(airport: Airport) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for thing: Dictionary in airport.sim.keepsakes():
		var deed: Dictionary = thing["deed"]
		if deed["do"] == "lay" and thing["is_heard"] and not thing["is_found"]:
			var area: Rect2i = Rect2i(Fields.area(Fields.list(deed, "area")))
			cells.append(area.position + area.size / 2)
	return cells


## Somebody has marked them with chalk.
func _mark_places() -> void:
	if _crosses != null:
		_crosses.queue_free()
	_crosses = Node3D.new()
	add_child(_crosses)
	var chalk: StandardMaterial3D = StandardMaterial3D.new()
	chalk.albedo_color = Color(Tokens.PAPER, 0.8)
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chalk.roughness = 1.0
	var line: PlaneMesh = PlaneMesh.new()
	line.size = CHALK
	line.material = chalk
	for cell: Vector2i in crosses(_airport):
		for turn: float in [40.0, -48.0]:
			var stroke: MeshInstance3D = MeshInstance3D.new()
			stroke.mesh = line
			stroke.position = Vector3(cell.x + 0.5, CHALK_HEIGHT, cell.y + 0.5)
			stroke.rotation_degrees.y = turn
			_crosses.add_child(stroke)


func _fence(area: Rect2i) -> void:
	var posts: Array[Transform3D] = []
	var spans: Array[Transform3D] = []
	var corners: Array[Vector2i] = [
		area.position,
		Vector2i(area.end.x, area.position.y),
		area.end,
		Vector2i(area.position.x, area.end.y)
	]
	for side: int in corners.size():
		var from: Vector2i = corners[side]
		var to: Vector2i = corners[(side + 1) % corners.size()]
		var step: Vector2i = (to - from).sign()
		var turn: Basis = Basis(Vector3.UP, -Vector2(step).angle())
		var length: int = maxi(absi(to.x - from.x), absi(to.y - from.y))
		for field: int in length:
			var at: Vector2 = Vector2(from + step * field)
			if field % APART == 0:
				posts.append(Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, at.y)))
			var middle: Vector2 = at + Vector2(step) * 0.5
			spans.append(Transform3D(turn, Vector3(middle.x, 0.0, middle.y)))
	Prop.many(_tape, POST, posts)
	Prop.many(_tape, SPAN, spans)
