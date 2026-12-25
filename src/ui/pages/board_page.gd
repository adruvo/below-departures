class_name BoardPage
extends Page
## A page on a clipboard: a head, a sheet as long as it needs to be, and the way on below it. What
## is longer than the picture scrolls, the head and the way on stay.

const EDGE: float = 40.0
const LEAST_EDGE: float = 14.0
const BAR_GAP: int = 14
const RING: int = 6

## How wide the clipboard is, as long as there is room.
var width: float = 1000.0
## Where it hangs: 0 at the left or the top, 1 at the other end.
var align: Vector2 = Vector2(0.5, 0.4)
## So high is the sheet whatever is on it, as long as there is room. 0: as high as what is on it.
var sheet: float = 0.0

var board: Clipboard
var head: VBoxContainer
var body: VBoxContainer
var foot: HBoxContainer

var _scroll: ScrollContainer
var _clear: MarginContainer


func _ready() -> void:
	board = Clipboard.new()
	head = Ui.column(board.page, 4)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.page.add_child(_scroll)
	_clear = MarginContainer.new()
	_clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clear.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_clear)
	body = Ui.column(_clear, Tokens.GAP)
	foot = Ui.row(board.page, Tokens.GAP)
	body.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	add_child(board)
	await super()


## Width of a line on the sheet.
func inner_width() -> float:
	var steel: float = board.get_theme_stylebox(&"panel").get_minimum_size().x
	var paper: float = board.sheet.get_theme_stylebox(&"panel").get_minimum_size().x
	return _board_width() - steel - paper


## How high what is on the sheet may be before it has to scroll.
func room_for_sheet() -> float:
	var room: float = size.y - 2.0 * LEAST_EDGE - Clipboard.CLIP
	_scroll.custom_minimum_size.y = 0.0
	return maxf(room - board.get_combined_minimum_size().y, Tokens.ROW * 2.0)


func _board_width() -> float:
	return minf(width, get_viewport_rect().size.x - 2.0 * LEAST_EDGE)


func _title(text: String, small: String = "") -> Label:
	if not small.is_empty():
		Ui.label(head, small, &"PaperNote")
	return Ui.paragraph(head, text, &"PaperTitle", 200.0)


## Pushes what follows in the foot to the right.
func _push() -> void:
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(gap)


func _way_on(text: String, action: Callable = finish) -> Button:
	first = Ui.button(foot, text, &"GoButton", action)
	return first


func _fit() -> void:
	if board == null or not is_inside_tree():
		return
	var wanted: float = body.get_combined_minimum_size().y
	var there: float = room_for_sheet()
	if sheet > 0.0:
		there = minf(there, sheet)
	# The ring of the focus and a shadow lie outside of a control.
	_scroll.clip_contents = wanted > there
	_clear.add_theme_constant_override("margin_left", RING if wanted > there else 0)
	_clear.add_theme_constant_override("margin_right", BAR_GAP if wanted > there else 0)
	_scroll.custom_minimum_size.y = minf(maxf(wanted, sheet), there)
	board.size = Vector2(_board_width(), 0.0)
	var most: Vector2 = size - board.size
	var edge: Vector2 = Vector2(EDGE, EDGE + Clipboard.CLIP).min(most * 0.5).max(
		Vector2(LEAST_EDGE, LEAST_EDGE + Clipboard.CLIP)
	)
	board.position = (edge + (most - edge - Vector2(edge.x, LEAST_EDGE)) * align).round()
