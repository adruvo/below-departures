class_name RuleEditor
extends VBoxContainer
## Which bags leave the belt at a diverter. One question on top, the possible answers below as
## the same marks that are on the bags.

## The rule as the simulation wants it.
signal changed(rule: Dictionary)

const WAYS: Array[Dictionary] = [
	{"by": "flight", "name": "RULE_BY_FLIGHT"},
	{"by": "gate", "name": "RULE_BY_GATE"},
	{"by": "status", "name": "RULE_BY_STATUS"},
	{"by": "kind", "name": "RULE_BY_KIND"},
	{"by": "airline", "name": "RULE_BY_AIRLINE"},
	{"by": "class", "name": "RULE_BY_CLASS"},
	{"by": "time_left", "name": "RULE_BY_TIME"},
]
const SECONDS: PackedInt32Array = [10, 20, 30, 45, 60]
const WIDTH: float = 460.0

var _airport: Airport
var _rule: Dictionary = {"by": "none", "except": false}
var _by: String = "flight"
var _sentence: Label
var _ways: HFlowContainer
var _answers: HFlowContainer
var _except: CheckButton


func set_up(airport: Airport, rule: Dictionary) -> void:
	_airport = airport
	_rule = rule.duplicate(true)
	_by = str(rule.get("by", "none"))
	if _by == "none":
		_by = "flight"
	add_theme_constant_override("separation", 10)
	_sentence = Ui.paragraph(self, "", &"AccentLabel", WIDTH)
	_sentence.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_ways = Ui.flow(self)
	_ways.custom_minimum_size.x = WIDTH
	add_child(HSeparator.new())
	_answers = Ui.flow(self)
	_answers.custom_minimum_size = Vector2(WIDTH, 60.0)
	_except = CheckButton.new()
	_except.text = "RULE_EXCEPT"
	_except.add_theme_font_size_override("font_size", 24)
	_except.toggled.connect(_on_except)
	add_child(_except)
	for way: Dictionary in WAYS:
		var by: String = way["by"]
		if _is_useful(by):
			var button: Button = _chip(_ways, str(way["name"]), _choose_way.bind(by))
			button.set_meta(&"by", by)
	_refresh()


## The first control, for the focus of keyboard and pad.
func first_answer() -> Control:
	var control: Control = _answers.get_child(0)
	return control


## The button of a flight, null when it is not among the answers now. Hints point at it.
func button_of_flight(flight: int) -> Control:
	return button_of_answer(flight)


func button_of_answer(answer: Variant) -> Control:
	return _find(_answers, &"answer", answer)


## The switch that turns a rule around.
func except_switch() -> Control:
	return _except


## The button of a kind of rule, "status" for example.
func button_of_way(by: String) -> Control:
	return _find(_ways, &"by", by)


## Class only matters where there are such bags. On the first airport one kind of rule is enough;
## from the second one on a gate in a rule saves the clicks for every new flight.
func _is_useful(by: String) -> bool:
	if by == "gate":
		return _airport.id != Onboarding.FIRST_AIRPORT
	if by != "class":
		return true
	return _airport.flight_defs.any(func(flight: Dictionary) -> bool: return flight.has("priority"))


func _choose_way(by: String) -> void:
	_by = by
	_refresh.call_deferred()


func _refresh() -> void:
	_sentence.text = RuleText.sentence(_airport, _rule)
	_except.set_pressed_no_signal(Fields.flag(_rule, "except"))
	for button: Button in _ways.get_children():
		button.set_pressed_no_signal(is_same(button.get_meta(&"by"), _by))
	Ui.clear(_answers)
	match _by:
		"flight":
			_list_flights()
		"gate":
			for stand: int in _airport.stand_count():
				_list_gate(stand)
		"status":
			var keys: PackedStringArray = PackedStringArray(RuleText.STATUS_KEYS.keys())
			for status: String in keys:
				var is_check: bool = status in ["unscreened", "cleared", "suspicious"]
				if not is_check or Fields.flag(_airport.map, "security"):
					_answer(RuleText.STATUS_KEYS[status], "status", status)
		"kind":
			for kind: String in _kinds_here():
				_answer(RuleText.KIND_KEYS[kind], "kind", kind)
		"airline":
			for airline: String in _airlines_here():
				_answer(str(_airport.airlines[airline]["name"]), "airline", airline)
		"class":
			_answer("RULE_PRIORITY", "class", "priority")
			_answer("RULE_STANDARD", "class", "standard")
		"time_left":
			for seconds: int in SECONDS:
				_answer("< %d s" % seconds, "seconds", seconds)


func _list_flights() -> void:
	var chosen: Array = _chosen("flight", "flights")
	for state: Dictionary in _airport.sim.flights():
		var flight: int = Fields.whole(state, "id")
		var button: Button = _chip(_answers, "", _toggle.bind("flight", "flights", flight))
		button.set_meta(&"answer", flight)
		button.set_pressed_no_signal(chosen.has(flight))
		var plate: FlightPlate = FlightPlate.create(_airport, flight)
		plate.position = Vector2(8.0, 7.0)
		button.add_child(plate)
		button.custom_minimum_size = Vector2(plate.get_combined_minimum_size().x + 16.0, 54.0)


func _list_gate(stand: int) -> void:
	var button: Button = _chip(_answers, str(stand + 1), _toggle.bind("gate", "gates", stand))
	button.set_meta(&"answer", stand)
	button.set_pressed_no_signal(_chosen("gate", "gates").has(stand))
	button.custom_minimum_size.x = 56.0


func _answer(text: String, field: String, value: Variant) -> void:
	var button: Button = _chip(_answers, text, _choose.bind(field, value))
	var same_way: bool = _rule.get("by", "none") == _by
	button.set_meta(&"answer", value)
	button.set_pressed_no_signal(same_way and str(_rule.get(field)) == str(value))


func _choose(field: String, value: Variant) -> void:
	_set_rule({"by": _by, field: value})


## Adds a number to the list of the rule or takes it out. Another kind of rule starts anew.
func _toggle(by: String, field: String, number: int) -> void:
	var chosen: Array = _chosen(by, field)
	if chosen.has(number):
		chosen.erase(number)
	else:
		chosen.append(number)
	chosen.sort()
	_set_rule({"by": by, field: chosen})


func _chosen(by: String, field: String) -> Array:
	if _rule.get("by", "none") != by:
		return []
	var numbers: Array = []
	for number: int in Fields.list(_rule, field):
		numbers.append(number)
	return numbers


func _on_except(on: bool) -> void:
	var rule: Dictionary = _rule.duplicate(true)
	rule["except"] = on
	_apply(rule)


func _set_rule(rule: Dictionary) -> void:
	rule["except"] = _except.button_pressed
	_apply(rule)


func _apply(rule: Dictionary) -> void:
	_rule = rule
	changed.emit(rule)
	# A button that goes away during its own click would let the click fall through to the floor.
	_keep_focus.call_deferred()


## The answers are made again, so the focus goes back to the one that was pressed.
func _keep_focus() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	var answer: Variant = null
	if focused != null and focused.get_parent() == _answers:
		answer = focused.get_meta(&"answer")
	_refresh()
	if answer != null:
		UiOverlay.focus(button_of_answer(answer))


static func _find(parent: Control, field: StringName, value: Variant) -> Control:
	for button: Control in parent.get_children():
		if is_same(button.get_meta(field), value):
			return button
	return null


func _kinds_here() -> PackedStringArray:
	var kinds: PackedStringArray = PackedStringArray()
	for state: Dictionary in _airport.sim.flights():
		var definition: Dictionary = _airport.flight_defs[Fields.whole(state, "id")]
		for kind: String in Fields.group(definition, "mix"):
			if not kinds.has(kind):
				kinds.append(kind)
	return kinds


func _airlines_here() -> PackedStringArray:
	var airlines: PackedStringArray = PackedStringArray()
	for state: Dictionary in _airport.sim.flights():
		var airline: String = _airport.flight_defs[Fields.whole(state, "id")]["airline"]
		if not airlines.has(airline):
			airlines.append(airline)
	return airlines


func _chip(parent: Control, text: String, action: Callable) -> Button:
	var button: Button = Ui.button(parent, text, &"ChipButton", action)
	button.toggle_mode = true
	button.custom_minimum_size.y = 48.0
	return button
