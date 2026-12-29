class_name WishFloorView
extends ViewLayer
## Ground that a wish is about, framed with chalk: where nothing may stand all day, or where
## nothing may move for a while. The name of the wish is written into the frame.

## Above the paint of the floor and below every belt.
const HEIGHT: float = 0.014
const LINE: float = 0.12
const WORDS: float = 0.62
## The writing keeps this far from the corner.
const INSET: Vector2 = Vector2(0.35, 0.3)

var _airport: Airport
var _frames: Node3D
var _shown: Dictionary[Rect2i, String] = {}


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	refresh_books()
	_airport.turned.connect(refresh_books)


func refresh_books() -> void:
	var places: Dictionary[Rect2i, String] = places_of(_airport)
	if places == _shown:
		return
	_shown = places
	if _frames != null:
		_frames.queue_free()
	_frames = Node3D.new()
	add_child(_frames)
	for area: Rect2i in places:
		_frame(area)
		_write(area, places[area])


## The marked ground of everybody whose contract is signed, with the name of the wish.
static func places_of(airport: Airport) -> Dictionary[Rect2i, String]:
	var places: Dictionary[Rect2i, String] = {}
	for signed: Dictionary in Fields.list(airport.sim.books(), "signed"):
		var contract: Dictionary = airport.contract(str(signed["contract"]))
		if not contract.get("wish") is Dictionary:
			continue
		var wish: Dictionary = contract["wish"]
		for field: String in ["area", "strip"]:
			if wish.has(field):
				places[Rect2i(Fields.area(Fields.list(wish, field)))] = WishText.title(wish)
	return places


func _frame(area: Rect2i) -> void:
	var chalk: StandardMaterial3D = StandardMaterial3D.new()
	chalk.albedo_color = Color(Tokens.PAPER, 0.8)
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chalk.roughness = 1.0
	var size: Vector2 = area.size
	var middle: Vector2 = Vector2(area.position) + size * 0.5
	for side: float in [-0.5, 0.5]:
		var along: Vector2 = middle + Vector2(0.0, size.y * side)
		_line(chalk, along, Vector2(size.x + LINE, LINE))
		_line(chalk, middle + Vector2(size.x * side, 0.0), Vector2(LINE, size.y + LINE))


func _line(chalk: Material, middle: Vector2, size: Vector2) -> void:
	var stroke: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	plane.material = chalk
	stroke.mesh = plane
	stroke.position = Vector3(middle.x, HEIGHT, middle.y)
	stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frames.add_child(stroke)


func _write(area: Rect2i, text: String) -> void:
	var corner: Vector2 = Vector2(area.position.x, area.end.y) + INSET * Vector2(1.0, -1.0)
	var at: Vector3 = Vector3(corner.x, HEIGHT, corner.y)
	var words: Label3D = SignParts.words(_frames, text, at, WORDS, Color(Tokens.PAPER, 0.85))
	words.rotation_degrees.x = -90.0
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
