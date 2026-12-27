class_name Improvement
extends Node
## Takes the player to the place the report talked about, once the pages of the night are closed,
## and keeps it marked until the machine changes or the airport opens.

const MARK: Color = Color(1.0, 0.45, 0.25, 1.0)
const DISTANCE: float = 26.0

var _view: AirportView
var _hint: HintCard
var _marker: Marker = Marker.new()


func set_up(view: AirportView, hint: HintCard) -> void:
	_view = view
	_hint = hint
	view.add_child(_marker)
	view.airport.machine_changed.connect(put_away)
	view.floor_changed.connect(_on_floor_changed)


## Shows the place of today's tip, if it has one.
func show_place() -> void:
	var report: Variant = _view.airport.sim.books().get("report")
	if not report is Dictionary:
		return
	var page: Dictionary = report
	var tip: Variant = page.get("tip")
	if not tip is Dictionary:
		return
	var found: Dictionary = tip
	var words: Dictionary = TipText.whole(_view.airport, found, Fields.list(page, "damages"))
	if not TipText.has_place(words):
		return
	var cell: Vector2i = TipText.place(words)
	_view.show_floor(Floors.of(cell))
	_view.rig.look_at_cell(Vector2(Floors.flat(cell)), DISTANCE, AirportView.START_YAW)
	_marker.show_over(Rect2i(cell, Vector2i.ONE), MARK)
	_hint.show_hint(TipText.sentence(_view.airport, words), null, false)


func put_away() -> void:
	_marker.visible = false


func is_shown() -> bool:
	return _marker.visible


func _on_floor_changed(_floor: int) -> void:
	put_away()
