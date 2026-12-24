class_name MenuRow
extends Button
## A line of the departures board that can be taken: when, where to, and a remark, on flaps.

const TIME_CELLS: int = 5
const SMALL: float = 0.84
const EDGE: float = 8.0
const GAP: float = 12.0

var _time: FlapText
var _to: FlapText
var _remark: FlapText
var _is_chosen: bool = false


static func create(line: MenuLine, cells: Vector2i, height: float) -> MenuRow:
	var row: MenuRow = MenuRow.new()
	row.name = String(line.id).to_pascal_case()
	row.theme_type_variation = &"MenuRow"
	row.custom_minimum_size = Vector2(width_of(cells, height), height + 2.0 * EDGE)
	row.accessibility_name = "%s %s" % [_word(line.title), _word(line.remark)]
	var small: float = roundf(height * SMALL)
	row._time = FlapText.create(TIME_CELLS, small)
	row._to = FlapText.create(cells.x, height)
	row._remark = FlapText.create(cells.y, small)
	row._remark.is_right = true
	var x: float = EDGE
	for flaps: FlapText in [row._time, row._to, row._remark]:
		var there: Vector2 = flaps.custom_minimum_size
		flaps.position = Vector2(x, EDGE + (height - there.y) * 0.5)
		row.add_child(flaps)
		x += there.x + GAP
	row.mouse_entered.connect(row.grab_focus)
	row.focus_entered.connect(row._show_chosen.bind(true))
	row.focus_exited.connect(row._show_chosen.bind(false))
	return row


static func width_of(cells: Vector2i, height: float) -> float:
	var small: float = roundf(height * SMALL)
	var flaps: float = FlapText.width_of(TIME_CELLS, small) + FlapText.width_of(cells.x, height)
	return flaps + FlapText.width_of(cells.y, small) + 2.0 * (GAP + EDGE)


## The focus is the choice here, for the mouse as well, so it never hides.
func _show_chosen(is_chosen: bool) -> void:
	_is_chosen = is_chosen
	queue_redraw()


func _draw() -> void:
	if _is_chosen:
		draw_style_box(MaterialStyles.box(Tokens.GO, Tokens.RADIUS_TAG), Rect2(Vector2.ZERO, size))


func show_line(line: MenuLine) -> void:
	_time.show_text(_word(line.time))
	_to.show_text(_word(line.title))
	_remark.show_text(_word(line.remark))


func shown_text() -> String:
	return "%s %s %s" % [_time.shown_text(), _to.shown_text(), _remark.shown_text()]


static func _word(key: String) -> String:
	return TranslationServer.translate(key) if not key.is_empty() else ""
