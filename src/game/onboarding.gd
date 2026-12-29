class_name Onboarding
extends Node
## Hints for new players. The first airport starts with a machine that is almost right; five
## short steps lead to the repair. Later tips come once, when they are useful.

enum Step { WAIT, WATCH, TAKE, PLACE, RULE, RUN, DONE, OFF }

const CHECK_SECONDS: float = 0.2
const FIRST_AIRPORT: String = "puddleton"
const REPAIR: String = "repair"
const REPAIR_CELL: Vector2i = Vector2i(8, 5)
const REPAIR_FLIGHT: int = 0
## Notes of the lesson that ask for something or show it.
const STEPS: int = 5
## Long enough to see the first bag come down and ride past its gate.
const WATCH_SECONDS: float = 9.0
const DONE_SECONDS: float = 6.0
const JAM: int = 6
## Bags without a plane that ride round a loop, before somebody says how to get rid of them.
const MISSED: int = 4
const MARK: Color = Color(1.0, 0.78, 0.17, 1.0)

var step: Step = Step.OFF

var _airport: Airport
var _ui: Shell
var _tool: BuildTool
var _pace: Pace
var _marker: Marker = Marker.new()
var _until_check: float = 0.0
var _done_at: float = 0.0
## When the first bag of the lesson came down.
var _seen_at: float = 0.0
var _tip: String = ""
## Kinds of bags that came down today, need care and were never explained, with their hall.
var _lessons: Dictionary[String, Vector2i] = {}


func set_up(view: AirportView, ui: Shell, tool: BuildTool) -> void:
	_airport = view.airport
	_pace = view.pace
	_ui = ui
	_tool = tool
	view.add_child(_marker)
	ui.hint.dismissed.connect(_on_dismissed)
	_airport.happened.connect(_on_event)
	# Whoever leaves in the middle of the lesson finds it again: it goes on where the machine is.
	var is_new: bool = Fields.whole(_airport.sim.books(), "day") == 1
	is_new = is_new and Session.is_career() and _airport.id == FIRST_AIRPORT
	if is_new and not SaveProfile.has_seen_hint(Save.data, REPAIR):
		view.rig.look_at_cell(Vector2(9.0, 4.5), 27.0, 30.0)
		view.rig.cut()
		_go(Step.WAIT)


func is_leading() -> bool:
	return step != Step.OFF


func _process(delta: float) -> void:
	_until_check -= delta
	if _until_check > 0.0:
		return
	_until_check = CHECK_SECONDS
	if step == Step.OFF:
		_look_for_tip()
	else:
		_lead()


func _lead() -> void:
	if not _airport.is_day():
		# Whatever became of the repair, the day is over.
		_finish()
		return
	if step < Step.RUN and _is_mended():
		_go(Step.RUN)
		return
	match step:
		Step.WAIT:
			if _has_come_down():
				_seen_at = _airport.now()
				_go(Step.WATCH)
		Step.WATCH:
			if _airport.now() >= _seen_at + WATCH_SECONDS:
				_pace.paused = true
				_go(Step.TAKE)
		Step.TAKE:
			_ui.hint.point_at(_ui.button_of("diverter"))
			if _has_diverter():
				_go(Step.RULE)
			elif _tool.kind == "diverter":
				_go(Step.PLACE)
		Step.PLACE:
			if _has_diverter():
				_go(Step.RULE)
			elif _tool.kind != "diverter":
				_go(Step.TAKE)
		Step.RULE:
			_lead_to_rule()
		Step.RUN:
			if not _pace.paused:
				_done_at = _airport.now() + DONE_SECONDS
				_go(Step.DONE)
		Step.DONE:
			if _ui.hint.current().is_empty() and _airport.now() >= _done_at:
				_ui.hint.show_hint("HINT_DONE", null, false)
			elif not _ui.hint.current().is_empty() and _ui.has_open_panel():
				_finish()


func _lead_to_rule() -> void:
	if not _has_diverter():
		_go(Step.TAKE)
		return
	var editor: RuleSheet = _ui.part.sheet
	_marker.visible = editor == null
	if editor != null:
		_ui.hint.point_at(editor.answer_of_flight(REPAIR_FLIGHT))


func _go(next: Step) -> void:
	step = next
	_marker.visible = false
	match step:
		Step.WAIT:
			_ui.hint.show_hint("HINT_SOON")
		Step.WATCH:
			_ui.hint.show_step("HINT_WATCH", 1, STEPS)
		Step.TAKE:
			_ui.hint.show_step("HINT_TAKE", 2, STEPS, _ui.button_of("diverter"))
			_ui.hint.show_key(&"build_menu")
		Step.PLACE:
			_ui.hint.show_step("HINT_PLACE", 3, STEPS)
			_ui.hint.show_key(&"build")
			_ui.hint.cell = REPAIR_CELL
			_marker.show_over(Rect2i(REPAIR_CELL, Vector2i.ONE), MARK)
		Step.RULE:
			# One diverter is all it takes: the hand is empty again, and the question lies open.
			_tool.put_away()
			_tool.look_at_part(REPAIR_CELL)
			_ui.hint.show_step("HINT_RULE", 4, STEPS)
			_ui.hint.show_key(&"build")
			_ui.hint.cell = REPAIR_CELL
			_marker.show_over(Rect2i(REPAIR_CELL, Vector2i.ONE), MARK)
		Step.RUN:
			_ui.hint.show_step("HINT_RUN", 5, STEPS, _ui.pause_button())
			_ui.hint.show_key(&"time_pause")
		Step.DONE, Step.OFF:
			_ui.hint.hide_hint()


func _has_diverter() -> bool:
	return _airport.sim.part_at(REPAIR_CELL).get("kind", "") == "diverter"


## The lesson is about one flight. Whichever way the player found to its gate, it is over then.
func _is_mended() -> bool:
	return not _airport.faults().any(
		func(fault: Dictionary) -> bool: return Fields.list(fault, "flights").has(REPAIR_FLIGHT)
	)


func _has_come_down() -> bool:
	return _airport.flights().any(
		func(flight: Dictionary) -> bool:
			return (
				Fields.whole(flight, "id") == REPAIR_FLIGHT
				and Fields.whole(flight, "checked_in") > 0
			)
	)


func _finish() -> void:
	SaveProfile.mark_hint(Save.data, REPAIR)
	_go(Step.OFF)


func _on_dismissed() -> void:
	_ui.hint.hide_hint()
	if step == Step.DONE:
		_finish()
	elif not _tip.is_empty():
		SaveProfile.mark_hint(Save.data, _tip)
		_tip = ""
		_marker.visible = false


func _on_event(event: Dictionary) -> void:
	if str(event["type"]) == "special_bag":
		var lesson: String = "bag_" + str(event["bag"])
		if _is_new(lesson):
			_lessons[lesson] = Fields.cell(event)


## The first bag of a kind is shown where it comes in, on the first day it can go wrong.
func _teach() -> bool:
	if _lessons.is_empty() or not _airport.is_day():
		_lessons.clear()
		return false
	_tip = _lessons.keys()[0]
	_marker.show_over(Rect2i(_lessons[_tip], Vector2i.ONE), MARK)
	var at: Vector2i = _lessons[_tip]
	_lessons.erase(_tip)
	_ui.hint.show_hint("TIP_" + _tip.to_upper(), null, false)
	_ui.hint.cell = at
	return true


func _look_for_tip() -> void:
	if not _tip.is_empty():
		if _ui.has_open_panel() or not _is_useful(_tip):
			# Its moment is over: it was read, or the player is busy with something else.
			_on_dismissed()
		return
	if _ui.has_open_panel() or not _ui.is_visible_in_tree() or _teach():
		return
	var tips: PackedStringArray = ["night"]
	for id: String in Incidents.names(_airport):
		tips.append("trouble_" + id)
	var others: PackedStringArray = [
		"floors",
		"first_" + _airport.id,
		"drag",
		"security",
		"gate_rule",
		"again",
		"speed",
		"missed",
		"jam",
		"leftovers",
	]
	for tip: String in tips + others:
		if _is_new(tip) and _is_useful(tip):
			_tip = tip
			_ui.hint.show_hint("TIP_" + tip.to_upper(), null, false)
			return


func _is_new(tip: String) -> bool:
	return TipHome.is_open(tip, _airport.id) and not SaveProfile.has_seen_hint(Save.data, tip)


func _is_useful(tip: String) -> bool:
	if tip.begins_with("bag_"):
		return _airport.is_day()
	var day: int = Fields.whole(_airport.sim.books(), "day")
	if not _airport.is_day():
		return _is_useful_at_night(tip, day)
	match tip:
		"speed":
			return day == 2 and _airport.now() > 20.0
		"missed":
			return _airport.sim.missed_riders() >= MISSED
		"jam":
			var waiting: PackedInt32Array = _airport.sim.queues()
			return day > 1 and Array(waiting).max() >= JAM
		"leftovers":
			return day > 1 and _airport.now() > 100.0
	return false


func _is_useful_at_night(tip: String, day: int) -> bool:
	if tip.begins_with("trouble_"):
		return not Incidents.names(_airport).is_empty() and _ui.plan.is_visible_in_tree()
	if tip.begins_with("first_"):
		return day == 1 and _airport.id != FIRST_AIRPORT
	var is_useful: bool = false
	match tip:
		"floors":
			is_useful = _airport.floors > 1
		"night":
			is_useful = day == 2 and _ui.plan.is_visible_in_tree()
		"drag":
			is_useful = SaveProfile.has_seen_hint(Save.data, "night")
		"gate_rule":
			is_useful = _airport.has_gate_rules()
		"again":
			is_useful = not _airport.sim.screening().is_empty()
		"security":
			is_useful = Fields.flag(_airport.map, "security")
	return is_useful
