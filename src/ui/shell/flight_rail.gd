class_name FlightRail
extends Control
## The steel rail at the top with a tag for each of the next flights, in the order in which they
## leave. As many as fit; a flight in trouble is always there, and the last tag says how many more
## there are. It opens the whole board.

signal board_pressed

const STEP: float = 132.0
## From the end of the rail to the first tag.
const LEAD: float = 14.0
const TOP: float = 12.0
const RAIL_HEIGHT: float = 7.0
const MORE_WIDTH: float = 60.0
const MORE_HEIGHT: float = 44.0
const FEWEST: int = 2
const MOST: int = 8
const REFRESH_SECONDS: float = 0.25

## How wide it may be. The tags are as many as fit in there.
var room: float = 1000.0:
	set(value):
		if value != room:
			room = value
			_arrange()

var _port: Port
var _tags: Dictionary[int, FlightTag] = {}
var _more: Button
var _until_refresh: float = 0.0
var _shown: Array[FlightNow] = []


func set_up(port: Port) -> void:
	_port = port
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more = Ui.button(self, "", &"PlainSmall", board_pressed.emit)
	_more.focus_mode = Control.FOCUS_NONE
	_more.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_more.tooltip_text = "RAIL_MORE"
	_more.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_more.add_theme_constant_override("icon_max_width", 26)
	for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		_more.add_theme_color_override(state, Tokens.INK)
	_more.add_theme_font_override("font", get_theme_font(&"font", &"TagCode"))
	for state: String in ["normal", "hover", "pressed"]:
		var paper: StyleBoxFlat = MaterialStyles.box(
			Tokens.PAPER if state == "normal" else Tokens.PAPER_HIGH, 0
		)
		paper.corner_radius_bottom_left = Tokens.RADIUS_TAG
		paper.corner_radius_bottom_right = Tokens.RADIUS_TAG
		paper.shadow_color = Tokens.SHADOW
		paper.shadow_size = 6
		_more.add_theme_stylebox_override(state, paper)
	port.read.changed.connect(_on_changed)
	_arrange()


## Which of the flights hang there: the next ones, and of the later ones those in trouble.
static func choose(flights: Array[FlightNow], places: int) -> Array[FlightNow]:
	var ahead: Array[FlightNow] = flights.filter(
		func(flight: FlightNow) -> bool: return flight.is_ahead()
	)
	var chosen: Array[FlightNow] = ahead.filter(
		func(flight: FlightNow) -> bool: return flight.is_in_trouble()
	)
	chosen = chosen.slice(0, places)
	for flight: FlightNow in ahead:
		if chosen.size() >= places:
			break
		if not chosen.has(flight):
			chosen.append(flight)
	return ahead.filter(func(flight: FlightNow) -> bool: return chosen.has(flight))


func places() -> int:
	return clampi(floori((room - LEAD * 2.0 - MORE_WIDTH) / STEP), FEWEST, MOST)


func tag_of(flight: int) -> FlightTag:
	return _tags.get(flight)


func tags() -> Array[FlightTag]:
	return _tags.values()


func more_button() -> Button:
	return _more


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh > 0.0 or not visible:
		return
	_until_refresh = REFRESH_SECONDS
	for flight: int in _tags:
		_tags[flight].refresh()


func _on_changed(what: StringName) -> void:
	if what == AirportReader.FLIGHTS:
		_arrange()


func _arrange() -> void:
	if _port == null:
		return
	var flights: Array[FlightNow] = _port.read.flights()
	var chosen: Array[FlightNow] = choose(flights, places())
	if chosen != _shown:
		_shown = chosen
		_hang()
	var ahead: int = 0
	for flight: FlightNow in flights:
		ahead += int(flight.is_ahead())
	var rest: int = ahead - chosen.size()
	# With nothing left out it is still the way to the whole board.
	var text: String = "+%d" % rest if rest > 0 else ""
	_more.icon = null if rest > 0 else Ui.icon("board")
	if _more.text != text:
		_more.text = text


func _hang() -> void:
	for flight: int in _tags.keys():
		if not _shown.has(_tags[flight].flight):
			_take_off(flight)
	for place: int in _shown.size():
		var flight: FlightNow = _shown[place]
		var goal: Vector2 = Vector2(LEAD + place * STEP, TOP)
		var tag: FlightTag = _tags.get(flight.index)
		if tag == null:
			tag = _add_tag(flight)
			tag.position = goal
			_move(tag, goal, Vector2(goal.x, -tag.size.y - 10.0))
		elif not tag.position.is_equal_approx(goal):
			_move(tag, goal, tag.position)
	var width: float = LEAD + _shown.size() * STEP
	_more.position = Vector2(width, RAIL_HEIGHT)
	_more.size = Vector2(MORE_WIDTH, MORE_HEIGHT)
	size = Vector2(width + MORE_WIDTH + LEAD, TOP + FlightTag.HEAD + FlightTag.FOOT)
	queue_redraw()


func _add_tag(flight: FlightNow) -> FlightTag:
	var tag: FlightTag = FlightTag.create(_port.read, flight)
	tag.mouse_entered.connect(_port.stage.flight_pointed.emit.bind(flight.index))
	tag.mouse_exited.connect(_port.stage.flight_pointed.emit.bind(-1))
	tag.pressed.connect(_port.stage.flight_wanted.emit.bind(flight.index))
	add_child(tag)
	_tags[flight.index] = tag
	return tag


func _take_off(flight: int) -> void:
	var tag: FlightTag = _tags[flight]
	_tags.erase(flight)
	tag.disabled = true
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tag.is_hovered():
		_port.stage.flight_pointed.emit(-1)
	if not is_visible_in_tree() or Juice.reduced_motion:
		tag.queue_free()
		return
	var tween: Tween = tag.create_tween()
	tween.tween_property(tag, "position:y", -tag.size.y - 10.0, Tokens.TAG_LEAVES).set_ease(
		Tween.EASE_IN
	)
	tween.tween_callback(tag.queue_free)


func _move(tag: FlightTag, goal: Vector2, from: Vector2) -> void:
	if not is_visible_in_tree() or Juice.reduced_motion:
		tag.position = goal
		return
	tag.position = from
	var tween: Tween = tag.create_tween()
	(
		tween
		. tween_property(tag, "position", goal, Tokens.TAG_TIME)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)


func _draw() -> void:
	var rail: Rect2 = Rect2(0.0, 0.0, size.x, RAIL_HEIGHT)
	draw_rect(rail, Tokens.STEEL_LOW)
	draw_rect(rail.grow_individual(0.0, 0.0, 0.0, -4.0), Tokens.STEEL_HIGH)
