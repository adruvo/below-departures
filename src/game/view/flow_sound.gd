class_name FlowSound
extends Node
## Tells the sound what happens in the airport: what moves in the picture and where, what the
## simulation reports, how full it is, how close the camera. What is heard of it is decided by
## SoundDesk.

const NEAR: float = 14.0
const FAR: float = 95.0
## Kinds of motions, sim::event::MotionKind.
const KINDS: int = 25
## Real seconds before a gate closes in which the last call is still worth something.
const LAST_CALL: Vector2 = Vector2(6.0, 14.0)
const LOOK_EVERY: float = 0.5
## The hall is quiet for a moment before the report.
const QUIET_AFTER_DAY: float = 8.0

var _view: AirportView
var _beds: SoundBeds = SoundBeds.new()
var _jam: JamWatch = JamWatch.new()
## Rules of the motions that have a sound, null for the others.
var _rules: Array[SoundRule] = []
var _speed: int = 0
var _is_day: bool = false
var _until_look: float = 0.0
## The best medals before the day ended.
var _medals: Array = []


func set_up(view: AirportView) -> void:
	_view = view
	Audio.enter(view.airport.id)
	for kind: int in KINDS:
		_rules.append(Audio.desk.book.rule_of_motion(kind))
	add_child(_beds)
	_beds.set_up(Audio.bank)
	_is_day = view.airport.is_day()
	_speed = _speed_now()
	_medals = _medals_now()
	view.stepped.connect(_on_stepped)
	view.airport.happened.connect(_on_event)
	view.came_to_a_stop.connect(_on_came_to_a_stop)


func _process(delta: float) -> void:
	var is_day: bool = _view.airport.is_day()
	var is_running: bool = is_day and not _view.pace.paused
	var share: float = 0.0
	if is_running:
		share = Audio.desk.stage.share(_view.airport.sim.bag_count())
	Audio.desk.share = share
	Audio.desk.closeness = _closeness()
	_follow_jam(delta if is_running else 0.0, is_running)
	_beds.share = share
	_beds.closeness = Audio.desk.closeness
	_beds.is_running = is_running
	_beds.is_night = not is_day
	_beds.is_jammed = _jam.is_jammed()
	if is_running:
		_call_the_last(delta)
	Audio.music.play(MusicPlan.Mood.DAY if is_day else MusicPlan.Mood.BUILD)
	Audio.music.layers.share = share
	Audio.music.layers.is_jammed = _jam.is_jammed()
	Audio.music.is_waiting = is_day and not is_running
	_follow_speed(is_day)


## 1 right above the belts, 0 high over the airport.
func _closeness() -> float:
	return 1.0 - clampf(inverse_lerp(NEAR, FAR, _view.rig.current_distance()), 0.0, 1.0)


func _follow_jam(delta: float, is_running: bool) -> void:
	var count: int = _view.signs.jams.shown_count() if is_running or _jam.is_jammed() else 0
	if not _view.airport.is_day():
		count = 0
	var beat: float = 0.0
	if Audio.desk.has_tones and Audio.music.chart != null:
		beat = Audio.music.chart.pulse_seconds()
	if _jam.advance(delta, count, beat):
		Audio.play(&"jam_knock", _view.rig.seen_at(_view.signs.jams.first_cell()), {}, _jam.level())
	elif _jam.is_over() and is_running:
		Audio.play(&"jam_over")


## The last call is for a flight that still waits for bags.
func _call_the_last(delta: float) -> void:
	_until_look -= delta
	if _until_look > 0.0 or not Audio.announcer.may_speak():
		return
	_until_look = LOOK_EVERY
	for state: Dictionary in _view.airport.flights():
		var stand: int = Fields.whole(state, "stand")
		if state["phase"] != "open" or Doors.is_family(_view.airport, stand):
			continue
		var closes: float = Fields.number(state, "close") / Airport.TICKS_PER_SECOND
		var left: float = (closes - _view.airport.now()) / _speed_now()
		var is_short: bool = Fields.whole(state, "loaded") < Fields.whole(state, "planned")
		if is_short and left >= LAST_CALL.x and left <= LAST_CALL.y:
			var flight: Dictionary = _view.airport.flight_defs[Fields.whole(state, "id")]
			Audio.announce(Announcer.LAST_CALL, {"flight": flight["code"], "city": flight["to"]})
			return


## The tower has moved a flight, or something else has gone wrong.
func _announce_trouble(event: Dictionary) -> void:
	var effect: Dictionary = Fields.group(event, "effect")
	# A bag that somebody brings is no trouble.
	if effect["do"] == "bring":
		return
	if effect["do"] != "other_gate":
		Audio.announce(Announcer.TROUBLE)
		return
	var flight: Dictionary = _view.airport.flight_defs[Fields.whole(effect, "flight")]
	var gate: String = Doors.short(_view.airport, Fields.whole(effect, "to"))
	Audio.announce(Announcer.GATE_CHANGE, {"flight": flight["code"], "gate": gate})


## Time runs faster or slower, or it stands.
func _follow_speed(is_day: bool) -> void:
	var speed: int = _speed_now()
	if is_day and _is_day and speed != _speed:
		Audio.play(&"speed_up" if speed > _speed else &"speed_down")
	_speed = speed
	_is_day = is_day


func _speed_now() -> int:
	return 0 if _view.pace.paused else _view.pace.speed()


## Time ran ahead and stands now, because somebody is needed.
func _on_came_to_a_stop() -> void:
	if _view.airport.is_day():
		Audio.play(&"time_stops")
	_speed = Pace.SPEEDS[0]


## Trouble is heard wherever the camera is, the rest only when it is in the picture.
func _on_stepped(motions: PackedInt32Array) -> void:
	if motions.is_empty():
		return
	var window: Rect2 = _view.rig.window()
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(KINDS)
	var cells: PackedInt32Array = PackedInt32Array()
	cells.resize(KINDS)
	for index: int in range(0, motions.size(), 3):
		var kind: int = motions[index + 2]
		var rule: SoundRule = _rules[kind]
		if rule == null:
			continue
		if rule.rank == SoundRule.Rank.MACHINE:
			var at: Vector2i = Floors.flat(Vector2i(motions[index], motions[index + 1]))
			if not window.has_point(at):
				continue
		counts[kind] += 1
		cells[kind] = index
	for kind: int in KINDS:
		if counts[kind] == 0:
			continue
		var cell: Vector2i = Vector2i(motions[cells[kind]], motions[cells[kind] + 1])
		var where: Vector2 = _view.rig.seen_at(cell)
		if _rules[kind].rank == SoundRule.Rank.MACHINE:
			Audio.desk.report(_rules[kind], counts[kind], where.x)
		else:
			Audio.play(_rules[kind].name, where)


func _on_event(event: Dictionary) -> void:
	match str(event["type"]):
		"plane_arrived":
			_say_at_gate(&"landing", event)
		"plane_left":
			_say_at_gate(&"takeoff", event)
		"gate_called":
			_say_at_gate(&"gate_called", event)
		"chute_opened":
			_say_at_gate(&"gate_opens", event)
		"chute_closed":
			var is_whole: bool = Fields.whole(event, "loaded") >= Fields.whole(event, "planned")
			_say_at_gate(&"all_aboard" if is_whole else &"gate_closes", event)
			_say_at_gate(&"plane_door", event)
		"lost":
			Audio.play(&"lost", _view.rig.seen_at(Fields.cell(event)))
		"fuse_blown":
			Audio.play(&"fuse", _view.rig.seen_at(Fields.cell(event)))
		"power_back":
			Audio.play(&"power_back")
		"special_bag":
			var bag: String = tr("BAG_" + str(event["bag"]).to_upper())
			Audio.play(&"special_bag", _view.rig.seen_at(Fields.cell(event)), {"bag": bag})
		"incident":
			var is_wished: bool = Incidents.was_asked_for(_view.airport, str(event["incident"]))
			if event["stage"] == "begins" and not is_wished:
				Audio.play(&"trouble_begins")
				_announce_trouble(event)
		"day_started":
			Audio.play(&"day_starts")
		"day_ended":
			Audio.play(&"day_ends")
			Audio.music.hold(QUIET_AFTER_DAY)
			if _medals_now() != _medals:
				_medals = _medals_now()
				Audio.play(&"medal")


func _medals_now() -> Array:
	return Fields.list(_view.airport.sim.books(), "medals")


func _say_at_gate(sound: StringName, event: Dictionary) -> void:
	var stand: int = Fields.whole(event, "stand")
	var flight: Dictionary = _view.airport.flight_defs[Fields.whole(event, "flight")]
	var words: Dictionary = {"gate": Doors.short(_view.airport, stand), "flight": flight["code"]}
	if Doors.is_family(_view.airport, stand) and sound in [&"gate_opens", &"gate_closes"]:
		words["ending"] = "_HOME"
	Audio.play(sound, _view.rig.seen_at(_view.airport.chute_cell(stand)), words)
