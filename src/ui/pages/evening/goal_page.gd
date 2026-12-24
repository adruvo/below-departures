class_name GoalPage
extends BoardPage
## The airport reached its target rating. The boarding card for the next one is on the board.

signal next_pressed
## Whoever stays gets a little more to do every day, see native/sim/src/endless.rs.
signal stay_wanted

const WIDTH: float = 920.0

var _airport_id: String
var _next: String = ""
var _stay: Button


## `next` is the airport that opens now, "" after the last one.
static func create(airport_id: String, next: String) -> GoalPage:
	var page: GoalPage = GoalPage.new()
	page.name = "GoalPage"
	page.width = WIDTH
	page._airport_id = airport_id
	page._next = next
	return page


func stay_button() -> Button:
	return _stay


func _build() -> void:
	_title("AIRPORT_" + _airport_id.to_upper(), "GOAL_SMALL")
	Ui.paragraph(body, "GOAL_TEXT_" + _airport_id.to_upper(), &"PaperStory", 200.0)
	if not _next.is_empty():
		var card: BoardingPass = BoardingPass.create(_next, size.x < 1000.0)
		card.pressed.connect(next_pressed.emit)
		card.disabled = false
		card.modulate = Color.WHITE
		body.add_child(card)
	Ui.paragraph(body, "ENDLESS_TEXT", &"PaperNote", 200.0)
	_stay = Ui.button(foot, "GOAL_STAY", &"PlainButton", _stay_here)
	_stay.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_push()
	first = _stay
	if not _next.is_empty():
		_way_on("GOAL_NEXT", next_pressed.emit)


func _leave() -> void:
	_stay_here()


func _stay_here() -> void:
	stay_wanted.emit()
	finish()
