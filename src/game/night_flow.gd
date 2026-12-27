class_name NightFlow
extends Node
## Leads through the pages after a day: report, reached goal, new contract, unlock. Afterwards
## the player builds with the clock stopped.

signal finished
## The airport has just reached its goal, before any page opens.
signal goal_celebrated
signal next_airport_pressed
## The schedule of the day once more, from the empty hall or with the same machine.
signal day_again_pressed(with_machine: bool)
signal menu_pressed
## The town comes with its plans tonight.
signal works_wanted

## The band of every airport once more, for as long as the last page stands.
const ENDING_MUSIC: StringName = &"everybody_home"
## The part that the report advised and the player wants to begin with, "" for none.
var wanted_part: String = ""

var _airport: Airport
var _port: Port
var _content: Control
var _desk: PageDesk


func set_up(airport: Airport, port: Port, content: Control, desk: PageDesk) -> void:
	_airport = airport
	_port = port
	_content = content
	_desk = desk


func begin() -> void:
	var is_ending: bool = Career.is_ending(_airport)
	if not _is_goal_new() and not is_ending:
		_open_report()
		return
	Audio.play(&"goal")
	Audio.music.hold(Audio.seconds_of(&"goal"))
	var words: String = "GOAL_SMALL"
	if is_ending:
		words = "ENDING_SMALL"
	elif not _port.read.reports.last_day().is_fine():
		words = "GOAL_SMALL_ROUGH"
	# No confetti for a day on which every fifth bag stayed behind.
	if words != "GOAL_SMALL_ROUGH":
		goal_celebrated.emit()
	var moment: GoalMoment = GoalMoment.create(_airport.id, words)
	moment.done.connect(_after_moment)
	_desk.open(moment)
	# The whole screen belongs to the world now. Nobody builds during a feast.
	_content.hide()


func _after_moment() -> void:
	_content.show()
	_open_report()


func _open_report() -> void:
	wanted_part = ""
	var report: ReportPage = ReportPage.create(_port, Career.is_ending(_airport))
	report.part_wanted.connect(func(kind: String) -> void: wanted_part = kind)
	_open(report, _after_report)


func open_contracts() -> void:
	if can_sign() or has_card():
		var page: ContractPage = ContractPage.create(_port)
		page.news_heard.connect(open_contracts)
		_open(page, _after_contract)
	else:
		_after_contract()


## Whether the calendar has something to say tonight, even when nobody wants to sign. The first
## morning of all begins in the hall.
func has_card() -> bool:
	var evening: Dictionary = _airport.sim.evening()
	var is_first: bool = (
		_airport.id == Onboarding.FIRST_AIRPORT and Fields.whole(_airport.sim.books(), "day") == 1
	)
	if _airport.is_day() or evening.is_empty() or is_first:
		return false
	return Fields.flag(evening, "is_quiet") or not str(evening["card"]).is_empty()


func can_sign() -> bool:
	return not _airport.is_day() and not Fields.list(_airport.sim.books(), "offers").is_empty()


func can_unlock() -> bool:
	var has_stamp: bool = Fields.whole(_airport.sim.books(), "stamps") > 0
	return not _airport.is_day() and has_stamp and not _airport.sim.unlock_choices().is_empty()


func _after_report() -> void:
	if Session.kind == Session.Kind.DAILY:
		_open_daily()
	elif Edition.is_over(_airport):
		open_demo_end()
	elif Career.is_ending(_airport):
		_open_ending()
	elif _is_goal_new():
		var index: int = Catalog.airports().find(_airport.id) + 1
		var next: String = "" if index >= Catalog.airports().size() else Catalog.airports()[index]
		var goal: GoalPage = GoalPage.create(_airport.id, next)
		goal.next_pressed.connect(next_airport_pressed.emit)
		goal.stay_wanted.connect(_port.orders.stay_open)
		_open(goal, open_contracts)
	else:
		open_contracts()


## The end of the campaign. Whoever stays goes on as on any other night.
func _open_ending() -> void:
	Career.keep(_airport)
	Audio.music.perform(ENDING_MUSIC)
	SaveProfile.mark_hint(Save.data, Career.ENDING)
	var page: EndingPage = EndingPage.create()
	page.menu_pressed.connect(menu_pressed.emit)
	_open(page, open_contracts)


## The demo has nothing more to play. The airport waits in the save for the full game.
func open_demo_end() -> void:
	_open(DemoEndPage.create(), menu_pressed.emit)


## The day is all there is: what is in the till now is the score.
func _open_daily() -> void:
	var till: int = Fields.whole(_airport.sim.books(), "money")
	Session.keep(_airport)
	var page: DailyPage = DailyDesk.open_page(Session.date, till, _airport.sim.plan())
	page.play_pressed.connect(day_again_pressed.emit)
	_open(page, menu_pressed.emit)


## The profile does not know: it may have been saved while the report was open.
func _is_goal_new() -> bool:
	return (
		Session.is_career()
		and Fields.flag(Fields.group(_airport.sim.books(), "report"), "goal_is_new")
	)


func _after_contract() -> void:
	if can_sign():
		Events.toast_requested.emit("TOAST_CONTRACTS_WAIT")
	if can_unlock():
		_open(UnlockPage.create(_port), _after_unlock)
	else:
		_after_unlock()


func _after_unlock() -> void:
	if _port.read.evening.is_works_evening():
		works_wanted.emit()
	else:
		finished.emit()


func _open(page: Page, next: Callable) -> void:
	page.done.connect(next)
	_desk.open(page)
