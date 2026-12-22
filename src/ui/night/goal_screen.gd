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
	Ui.paragraph(_page, "GOAL_TEXT_LAST" if is_last else "GOAL_TEXT", &"BodyLabel", 720.0)
	var row: HBoxContainer = Ui.row(_page, 20)
	row.alignment = BoxContainer.ALIGNMENT_END
	var stay: Button = Ui.button(row, "GOAL_STAY", &"SmallButton", finish)
	var go: Button = null
	if not is_last:
		go = Ui.button(row, "GOAL_NEXT", &"PrimaryButton", func() -> void: next_pressed.emit())
	UiOverlay.focus(go if go != null else stay)
