class_name UpstairsView
extends ViewLayer
## What the player has put up in front of the desks of each hall, see sim::upstairs: beside the two
## lines, where everybody who checks in passes it. A new one grows out of the floor.

const MODELS: String = "upstairs/%s"
## From the edge of the pit along the line, and beside the opening. Two pieces have room, one on
## each side.
const ALONG: float = 5.2
const BESIDE: float = 2.9
const GROW_SECONDS: float = 0.45

var _airport: Airport
var _stage: ViewStage
var _book: HallBook
## By hall and piece.
var _shown: Dictionary[String, MeshInstance3D] = {}


func set_up(stage: ViewStage) -> void:
	_stage = stage
	_airport = stage.airport
	_book = HallBook.new(_airport, null)
	_refresh(false)


func rebuild() -> void:
	_refresh(true)


func refresh_books() -> void:
	_refresh(true)


func shown() -> PackedStringArray:
	return PackedStringArray(_shown.keys())


func _refresh(is_new: bool) -> void:
	var there: Dictionary[String, bool] = {}
	for hall: int in _airport.source_count():
		var pieces: Array = _book.standing(hall)
		for plot: int in pieces.size():
			var kind: String = str((pieces[plot] as Dictionary)["piece"])
			var key: String = "%d %s" % [hall, kind]
			there[key] = true
			if not _shown.has(key):
				_shown[key] = _put_up(hall, kind, _free_side(hall), is_new)
	for key: String in _shown.keys():
		if not there.has(key):
			_shown[key].queue_free()
			_shown.erase(key)


## 0 or 1: the side of the line on which nothing stands yet.
func _free_side(hall: int) -> int:
	for key: String in _shown:
		if key.begins_with("%d " % hall) and _shown[key].get_meta(&"side") == 0:
			return 1
	return 0


func _put_up(hall: int, kind: String, side: int, is_new: bool) -> MeshInstance3D:
	var out: Vector2 = _airport.outwards(hall)
	var edge: Vector2 = Vector2(Floors.flat(_airport.source_cell(hall))) + Vector2(0.5, 0.5)
	edge += out * 0.5
	var spot: Vector2 = edge + out * ALONG + out.orthogonal() * BESIDE * (1.0 - 2.0 * side)
	var level: float = 0.0 if spot.y > _airport.size.y else DayLight.LEVEL
	# In the models the desk is at +x.
	var turn: float = rad_to_deg(-(-out).angle())
	var node: MeshInstance3D = Prop.single(
		self, MODELS % kind, Vector3(spot.x, level, spot.y), turn
	)
	node.set_meta(&"side", side)
	if is_new and not Juice.reduced_motion:
		node.scale = Vector3(1.0, 0.05, 1.0)
		var grow: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		(
			grow
			. tween_property(node, "scale", Vector3.ONE, GROW_SECONDS)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
	var ground: Rect2 = Prop.footprint(MODELS % kind, node.transform)
	_stage.ground_taken.emit(ground)
	return node
