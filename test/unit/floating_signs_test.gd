extends GdUnitTestSuite

## Rules, jams and mishaps float over the hall: in every airport, wherever the camera is, none of
## them covers another one, lies under a panel or is cut by the edge of the picture.

const CANVASES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1920, 1200)]
const PANELS: Array[Rect2] = [Rect2(20, 20, 560, 90), Rect2(200, 900, 1500, 140)]
const DISTANCES: PackedFloat32Array = [22.0, 60.0, 130.0]
## The camera looks at the hall like CameraRig does.
const TILT: float = 54.0
const TURN: float = 14.0

var _camera: Camera3D
var _canvas: SubViewport
var _groups: Array[Array] = []


func _look(size: Vector2i, middle: Vector2, distance: float) -> void:
	_canvas = auto_free(SubViewport.new())
	_canvas.size = size
	add_child(_canvas)
	_camera = Camera3D.new()
	_canvas.add_child(_camera)
	_camera.fov = 38.0
	_camera.basis = Basis.from_euler(Vector3(deg_to_rad(-TILT), deg_to_rad(TURN), 0.0))
	_camera.position = Vector3(middle.x, 0.0, middle.y) + _camera.basis.z * distance


func _signs_over(airport: Airport) -> Array[Array]:
	var rules: Array[FloatingSign] = []
	var jams: Array[FloatingSign] = []
	var mishaps: MishapView = MishapView.new()
	_canvas.add_child(mishaps)
	for y: int in range(1, airport.size.y, 4):
		for x: int in range(1, airport.size.x, 5):
			var rule: Dictionary = {"by": "gate", "gates": [(x + y) % airport.stand_count()]}
			rules.append(RuleSign.create(airport, rule, Vector3(x, 0.0, y)))
			if (x + y) % 7 == 0:
				jams.append(JamView.Plate.new(Vector2i(x, y)))
			mishaps.handle({"type": "harmed", "reason": "upset", "cell": [x, y]})
	for sign: FloatingSign in rules + jams:
		_canvas.add_child(sign)
	mishaps.age(MishapView.TURN_SECONDS)
	return [jams, mishaps.shown(), rules]


## Where a sign really is, from its corners in the world.
func _place_of(sign: FloatingSign) -> Rect2:
	var half: Vector3 = Vector3(sign.extent.x, -sign.extent.y, 0.0) * 0.5
	var from: Vector2 = _camera.unproject_position(sign.global_transform * -half)
	var to: Vector2 = _camera.unproject_position(sign.global_transform * half)
	return Rect2(from, to - from).abs()


func test_a_new_sign_gets_a_place_although_the_camera_stands_still() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	_look(CANVASES[0], Vector2(airport.size) * 0.5, 40.0)
	var plates: Array[FloatingSign] = []
	var floating: FloatingSigns = FloatingSigns.new()
	for step: int in 2:
		var plate: FloatingSign = JamView.Plate.new(airport.size / 2 + Vector2i(step * 3, 0))
		_canvas.add_child(plate)
		plates.append(plate)
		floating.follow(_camera, 40.0, [plates], 0.01)
		assert_bool(plate.visible).is_true()
	assert_bool(_place_of(plates[0]).intersects(_place_of(plates[1]))).is_false()


func test_a_sign_that_grows_gets_a_place_again() -> void:
	var middle: Vector2i = Airport.open("puddleton", 1).size / 2
	_look(CANVASES[0], middle, 40.0)
	var mishaps: MishapView = MishapView.new()
	_canvas.add_child(mishaps)
	var jam: FloatingSign = JamView.Plate.new(middle + Vector2i(3, 0))
	_canvas.add_child(jam)
	var floating: FloatingSigns = FloatingSigns.new()
	for step: int in 3:
		mishaps.handle({"type": "harmed", "reason": "upset", "cell": [middle.x, middle.y]})
		mishaps.age(MishapView.TURN_SECONDS)
		for frame: int in 40:
			floating.follow(_camera, 40.0, [mishaps.shown(), [jam]], 0.1)
		assert_bool(_place_of(mishaps.shown()[0]).intersects(_place_of(jam))).is_false()


func _check(id: String) -> void:
	var picture: Rect2 = Rect2(Vector2.ZERO, _canvas.size)
	var taken: Array[Rect2] = PANELS.duplicate()
	for group: Array in _groups:
		for sign: FloatingSign in group:
			if not sign.visible:
				continue
			var place: Rect2 = _place_of(sign)
			(
				assert_bool(picture.encloses(place))
				. override_failure_message("%s: a sign at %s leaves the picture" % [id, place])
				. is_true()
			)
			for other: Rect2 in taken:
				(
					assert_bool(place.intersects(other))
					. override_failure_message("%s: a sign at %s lies on %s" % [id, place, other])
					. is_false()
				)
			taken.append(place)
	assert_int(taken.size()).is_greater(PANELS.size() + 2)


func test_no_sign_covers_another_or_leaves_the_picture() -> void:
	for id: String in GameConfig.AIRPORTS:
		var airport: Airport = Airport.open(id, 1)
		for size: Vector2i in CANVASES:
			for distance: float in DISTANCES:
				_look(size, Vector2(airport.size) * 0.5, distance)
				_groups = _signs_over(airport)
				var floating: FloatingSigns = FloatingSigns.new()
				floating.panels = PANELS
				floating.follow(_camera, distance, _groups, 0.1)
				_check(id)
				remove_child(_canvas)


func test_the_same_mishap_close_by_is_counted_not_repeated() -> void:
	var view: MishapView = auto_free(MishapView.new())
	add_child(view)
	for x: int in 4:
		view.handle({"type": "harmed", "reason": "upset", "cell": [x, 3]})
	assert_int(view.shown().size()).is_equal(1)
	var words: Label3D = view.shown()[0].find_children("*", "Label3D", true, false)[0]
	assert_str(words.text).ends_with("x4")
	view.handle({"type": "harmed", "reason": "broken", "cell": [2, 3]})
	view.handle({"type": "harmed", "reason": "upset", "cell": [30, 3]})
	assert_int(view.shown().size()).is_equal(3)
