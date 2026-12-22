class_name NightFlow
extends Node
## Leads through the pages after a day: report, reached goal, new contract, unlock. Afterwards
## the player builds with the clock stopped.

signal finished
signal next_airport_pressed

var _airport: Airport
var _content: Control
var _layer: Node


func set_up(airport: Airport, content: Control, layer: Node) -> void:
	_airport = airport
	_content = content
	_layer = layer


func begin() -> void:
	_open(ReportScreen.create(_airport), _after_report)


func open_contracts() -> void:
	if can_sign():
		_open(ContractScreen.create(_airport), _after_contract)
	else:
		_after_contract()


func can_sign() -> bool:
	return not _airport.is_day() and not Fields.list(_airport.sim.books(), "offers").is_empty()


func can_unlock() -> bool:
	var has_stamp: bool = Fields.whole(_airport.sim.books(), "stamps") > 0
	return not _airport.is_day() and has_stamp and not _airport.sim.unlock_choices().is_empty()


func _after_report() -> void:
	if _goal_is_new():
		Audio.play_sfx(&"goal")
		var goal: GoalScreen = GoalScreen.create(_airport)
		goal.next_pressed.connect(next_airport_pressed.emit)
		_open(goal, open_contracts)
	else:
		open_contracts()


func _after_contract() -> void:
	if can_unlock():
		_open(UnlockScreen.create(_airport), finished.emit)
	else:
		finished.emit()


## Only the day that reached the goal celebrates it.
func _goal_is_new() -> bool:
	var report: Dictionary = Fields.group(_airport.sim.books(), "report")
	return (
		Fields.flag(report, "goal_reached") and not SaveProfile.is_finished(Save.data, _airport.id)
	)


func _open(screen: NightScreen, next: Callable) -> void:
	screen.done.connect(next)
	UiOverlay.open(_content, screen, _layer)
