class_name GoalScreen
extends NightScreen
## The airport reached its target rating.

signal next_pressed

var _airport: Airport


static func create(airport: Airport) -> GoalScreen:
	var screen: GoalScreen = GoalScreen.new()
	screen.name = "GoalScreen"
	screen._airport = airport
	return screen


func _build() -> void:
	_title("AIRPORT_" + _airport.id.to_upper(), "GOAL_SMALL")
	var is_last: bool = _airport.id == GameConfig.AIRPORTS[-1]
	Ui.paragraph(_page, "GOAL_TEXT_" + _airport.id.to_upper(), &"BodyLabel", 720.0)
	Ui.paragraph(_page, "ENDLESS_TEXT", &"DimLabel", 720.0)
	var row: HBoxContainer = Ui.row(_page, 20)
	row.alignment = BoxContainer.ALIGNMENT_END
	var stay: Button = Ui.button(row, "GOAL_STAY", &"SmallButton", _stay)
	var go: Button = null
	if not is_last:
		go = Ui.button(row, "GOAL_NEXT", &"PrimaryButton", func() -> void: next_pressed.emit())
	UiOverlay.focus(go if go != null else stay)


func _leave() -> void:
	_stay()


## Whoever stays gets a little more to do every day, see native/sim/src/endless.rs.
func _stay() -> void:
	_airport.order({"do": "stay_open"})
	finish()
