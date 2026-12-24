class_name AirportView
extends Node3D
## The whole picture of one airport. `advance` runs the simulation at the player's pace and
## shows the result; everything else here reacts to what the airport reports.

## The simulation went on; `motions` are triples of cell and MotionKind.
signal stepped(motions: PackedInt32Array)
## The player looks at another floor.
signal floor_changed(floor: int)
## Time ran ahead and stopped: somebody is needed, or the day is over.
signal came_to_a_stop

## Between these distances of the camera models lose their details.
const NEAR_DETAIL: float = 60.0
const FAR_DETAIL: float = 220.0
## Between these the picture turns from the work at one machine to the overview: bags grow brighter,
## everything that hangs above them steps back.
const NEAR_WORK: float = 24.0
const OVERVIEW: float = 62.0
## What the first look shows beside the machine: apron above the gates, and floor to build on.
const GATES_ABOVE: float = 1.0
const SMALLEST_VIEW: Vector2 = Vector2(20.0, 11.0)
## On the first day it shows no more than this of a machine, from the first opening on.
const FIRST_VIEW: Vector2 = Vector2(38.0, 22.0)
## From the south, or from the east when the machine lies along the west wall.
const START_YAW: float = 15.0
## No airport opens further away: from here the symbols on the bags can still be told apart.
const START_FARTHEST: float = 90.0
const SIDE_YAW: float = 64.0
## How fast one floor fades and the other comes up, in shares per second.
const FLOOR_SPEED: float = 4.0
## Seconds that a football team is there before its first bag, and after it.
const TEAM_EARLY: float = 9.0
const TEAM_STAYS: float = 14.0
## In the north of the terminal, over the cups.
const BOARD_AT: Vector3 = Vector3(-6.4, DayLight.LEVEL + 0.7, 1.05)
## Microseconds a frame for the steps of a clock that runs ahead.
const AHEAD_BUDGET: int = 9000
## A new picture of all bags is made in so many frames. From the steps of a beat to the moment it is
## shown there are three of them at 120 frames a second; a slow machine does all of it in the last.
const ROUNDS: int = 2
## No colours of the house: everything stays as it was built.
const BARE: Color = Color(0.0, 0.0, 0.0, 0.0)
## Above everything: the height of a deck that is not there.
const NO_DECK: float = 1000.0

var airport: Airport
var pace: Pace = Pace.new()
var view_time: float = 0.0
## The floor on show, see Floors.
var floor: int = 0
var overlay: FlowOverlay = FlowOverlay.new()
var marks: FloorMarksView = FloorMarksView.new()
var decor: DecorView = DecorView.new()
var ducts: DuctView = DuctView.new()
var tunnels: TunnelView = TunnelView.new()
var halls: HallPlateView = HallPlateView.new()
var works: WorksView = WorksView.new()
var mishaps: MishapView = MishapView.new()
var trouble: TroubleView = TroubleView.new()
var jams: JamView = JamView.new()
var faults: FaultView = FaultView.new()
var flight_marks: FlightMarks = FlightMarks.new()
var gates: GateBoardView = GateBoardView.new()
var cups: CupView = CupView.new()
var board: HallBoardView = HallBoardView.new()
var joy: CelebrationView = CelebrationView.new()
var floating: FloatingSigns = FloatingSigns.new()
var keepers: KeeperView = KeeperView.new()

var _window: Rect2 = Rect2()
var _rounds_left: int = 0
var _lookout: Lookout
var _floor_share: float = 0.0
var _weather: WeatherView = WeatherView.new()

@onready var rig: CameraRig = $CameraRig
@onready var ground: GroundView = $Ground
@onready var machine: MachineView = $Machine
@onready var signs: SignView = $Signs
@onready var ghost: GhostView = $Ghost
@onready var _bags: BagView = $Bags
@onready var _apron: ApronView = $Apron
@onready var _crowd: CrowdView = $Crowd
@onready var _crew: CrewView = $Crew
@onready var _terminal: TerminalView = $Terminal
@onready var _light: DayLight = $DayLight


func set_up(new_airport: Airport) -> void:
	airport = new_airport
	var has_deck: bool = airport.floors > 1
	RenderingServer.global_shader_parameter_set(&"deck", Floors.HEIGHT if has_deck else NO_DECK)
	RenderingServer.global_shader_parameter_set(&"shown_floor", 0.0)
	machine.floors = airport.floors
	_bags.set_up(airport.floors)
	rig.top = Floors.HEIGHT if has_deck else 0.0
	var look: AirportLook = AirportLook.of(airport.id)
	ground.set_up(airport, look)
	add_child(marks)
	marks.set_up(look)
	marks.refresh(_is_own)
	add_child(decor)
	decor.set_up(airport, look)
	decor.furnish()
	signs.set_up(airport)
	_apron.set_up(airport, look)
	_terminal.set_up(airport, look)
	var concourse: ConcourseView = ConcourseView.new()
	add_child(concourse)
	concourse.set_up(airport, look)
	_crowd.set_up(airport, look, _terminal.taken, concourse.taken)
	_crew.set_up(airport, decor)
	add_child(_weather)
	var ceiling: Vector2 = Vector2(ground.width(), airport.size.y)
	_weather.set_up(look.word("weather"), ceiling, GroundView.WEST, ground.depth())
	_weather.add_steam(look.scenery(), airport.size.x)
	add_child(works)
	works.built.connect(_make_room)
	works.set_up(airport, look)
	add_child(mishaps)
	add_child(trouble)
	trouble.set_up(airport)
	add_child(gates)
	gates.set_up(airport)
	add_child(halls)
	halls.set_up(airport)
	add_child(jams)
	jams.set_up(airport)
	add_child(faults)
	faults.set_up(airport)
	add_child(flight_marks)
	flight_marks.set_up(airport)
	add_child(ducts)
	ducts.set_up(airport)
	add_child(tunnels)
	tunnels.set_up(airport)
	add_child(keepers)
	keepers.set_up(airport.floors)
	add_child(cups)
	cups.set_up()
	_show_medals()
	add_child(board)
	board.set_up(airport, BOARD_AT)
	add_child(joy)
	joy.set_up(airport)
	_lookout = Lookout.over(airport)
	show_livery()
	add_child(overlay)
	overlay.set_up(airport)
	_light.set_up(airport, look)
	_light.light_land(_is_own)
	rig.set_limits(airport.size)
	look_at_machine()
	rig.cut()
	airport.machine_changed.connect(rebuild)
	airport.happened.connect(_on_event)
	airport.books_changed.connect(works.refresh)
	airport.books_changed.connect(tunnels.refresh)
	airport.books_changed.connect(ducts.refresh)
	Events.setting_changed.connect(_on_setting_changed)
	if airport.is_day():
		_apron.restore(airport.sim.flights())
	rebuild()


## Runs the airport for one frame of `delta` real seconds.
func advance(delta: float) -> void:
	var seconds: float = pace.airport_seconds(delta)
	view_time += seconds
	if airport.is_day():
		_run_day(delta)
	if not pace.is_ahead and not _window.encloses(rig.window().grow(-3.0)):
		_take_snapshot()
		_show_bags()
	RenderingServer.global_shader_parameter_set(&"step_share", pace.share)
	RenderingServer.global_shader_parameter_set(&"view_time", view_time)
	_apron.move(seconds)
	_crowd.walk(seconds)
	_crew.walk(seconds)
	works.move(seconds)
	tunnels.move(seconds)
	keepers.move(seconds)
	keepers.rails.seek(delta)
	var tempo: float = 1.0 if delta <= 0.0 else seconds / delta
	_weather.move(tempo)
	trouble.move(seconds, tempo, rig.current_distance(), floor)
	var is_foggy: bool = _is_foggy()
	_light.show_fog(1.0 if is_foggy else 0.0, delta)
	_weather.show_mist(is_foggy)
	_light.show_power(Fields.number(airport.sim.fuse(), "dark") <= 0.0, delta)
	signs.follow(rig.current_distance(), delta)
	mishaps.age(delta)
	gates.move(delta)
	halls.follow(rig.camera, delta)
	board.move(delta)
	joy.move(delta, rig.window())
	jams.follow(delta)
	faults.follow(delta)
	floating.follow(rig.camera, rig.current_distance(), _floating_groups(), delta)
	RenderingServer.global_shader_parameter_set(
		&"overview", smoothstep(NEAR_WORK, OVERVIEW, rig.current_distance())
	)
	_light.follow(rig.current_distance())
	ducts.follow(rig.current_distance())
	_set_detail(rig.current_distance())
	_fade_floors(delta)
	_light.show_hour(airport.clock_minutes() / 60.0 if airport.is_day() else 22.5)
	_weather.show_day(_light.day, _light.dusk)
	works.show_day(_light.day)


## The machine that a sign on the screen speaks about, `BuildTool.NOWHERE` where there is none.
func cell_of_sign(at: Vector2) -> Vector2i:
	return floating.cell_at(at, rig.camera, rig.current_distance(), _floating_groups())


func _floating_groups() -> Array[Array]:
	return [jams.shown(floor), mishaps.shown(), faults.shown(floor), signs.shown()]


func _run_day(delta: float) -> void:
	var steps: int = pace.advance(delta)
	if pace.is_running_ahead:
		_run_ahead(steps)
	elif steps > 0:
		airport.run(steps)
	if steps > 0:
		_window = rig.window()
		_rounds_left = ROUNDS
	elif _rounds_left > 0:
		_go_on_with_snapshot()
	if not airport.is_day():
		pace.finish()
	if pace.is_beat:
		while _rounds_left > 0:
			_go_on_with_snapshot()
		machine.move_belts(airport.sim)
		var motions: PackedInt32Array = airport.sim.motions()
		_react(motions)
		stepped.emit(motions)
		_show_bags()
		_lead_crowd()


## Step by step, so that it ends with the tick in which somebody is needed. A big airport gets as
## far as there is time in a frame.
func _run_ahead(steps: int) -> void:
	var end: int = Time.get_ticks_usec() + AHEAD_BUDGET
	for step: int in steps:
		airport.run(1)
		if _lookout.is_needed() or not airport.is_day():
			pace.is_running_ahead = false
			came_to_a_stop.emit()
			return
		if Time.get_ticks_usec() > end:
			return


## Time runs until something needs the player.
func run_ahead() -> void:
	pace.paused = false
	pace.is_running_ahead = true
	_lookout.begin()


## Paints rails, machines and vehicles in the colours of the house.
func show_livery() -> void:
	paint_house(Fields.whole(airport.sim.books(), "livery"))


## 0 leaves everything as it was built, 1 is the first livery of the airport.
func paint_house(livery: int) -> void:
	var look: AirportLook = AirportLook.of(airport.id)
	var paint: Color = look.livery(livery - 1) if livery > 0 else BARE
	RenderingServer.global_shader_parameter_set(&"house", paint)
	ground.paint_kerb(paint if livery > 0 else look.color("kerb"))


## Shows the upper floor or the lower one, where there are two.
func show_floor(wanted: int) -> void:
	if wanted == floor or wanted >= airport.floors:
		return
	floor = wanted
	rig.set_level(Floors.HEIGHT * floor)
	ground.show_floor(floor)
	signs.floor = floor
	halls.show_floor(floor)
	floor_changed.emit(floor)


func _fade_floors(delta: float) -> void:
	if _floor_share != float(floor):
		_floor_share = move_toward(_floor_share, float(floor), delta * FLOOR_SPEED)
		RenderingServer.global_shader_parameter_set(&"shown_floor", _floor_share)


## The further away, the coarser models may get without anybody seeing it.
func _set_detail(distance: float) -> void:
	var far: float = clampf(inverse_lerp(NEAR_DETAIL, FAR_DETAIL, distance), 0.0, 1.0)
	get_viewport().mesh_lod_threshold = lerpf(1.0, 4.0, far)


## The start of every visit: the machine with its gates and check-in halls, filling the screen.
## Where nothing is built yet, it is the way that the first belt will take.
func look_at_machine() -> void:
	var way: FirstWay = FirstWay.of(airport)
	var area: Rect2 = Rect2(airport.sim.machine_area())
	if not area.has_area():
		area = way.area()
	# The gates and the noses of the planes above them.
	area = Rect2(0.0, -GATES_ABOVE, 1.0, 1.0).merge(area).expand(SMALLEST_VIEW)
	if Fields.whole(airport.sim.books(), "day") <= 1:
		area = area.intersection(_first_view(way))
	rig.frame(area.grow(1.0), [START_YAW, SIDE_YAW])
	rig.come_closer(START_FARTHEST)


## On the first day the eye belongs to one belt, not to the whole hall.
func _first_view(way: FirstWay) -> Rect2:
	var corner: Vector2 = Vector2(0.0, -GATES_ABOVE)
	return Rect2(corner, FIRST_VIEW).merge(way.area())


## The player bought land.
func refresh_land() -> void:
	ground.refresh_land()
	marks.refresh(_is_own)
	decor.furnish()
	_crew.refresh_ground()
	_light.light_land(_is_own)


func _is_own(field: Vector2) -> bool:
	for area: Rect2 in airport.own_land():
		if area.has_point(field):
			return true
	return false


func rebuild() -> void:
	machine.rebuild(airport.sim)
	ground.refresh_deck()
	decor.refresh()
	_crew.refresh_ground()
	signs.rebuild()
	faults.refresh()
	trouble.refresh()
	keepers.rebuild(airport.sim)
	_take_snapshot()
	_show_bags()
	_lead_crowd()


## A landmark stands now: nobody sits or walks where it is.
func _make_room(things: Array) -> void:
	_weather.add_steam(things, airport.size.x)
	for thing: Dictionary in things:
		var area: Rect2 = SceneryView.area_of(thing, airport.size.x)
		_terminal.make_room(area)
		_crowd.keep_free(area)


func shown_bags() -> int:
	return _bags.shown_count()


func _take_snapshot() -> void:
	_window = rig.window()
	_rounds_left = 0
	airport.sim.take_snapshot(_window)


func _go_on_with_snapshot() -> void:
	airport.sim.take_snapshot_round(_window, ROUNDS - _rounds_left, ROUNDS)
	_rounds_left -= 1


func _show_bags() -> void:
	_bags.refresh(airport.sim, rig.current_distance())
	keepers.refresh(airport.sim)


func _react(motions: PackedInt32Array) -> void:
	machine.react(motions, view_time, _window)
	for index: int in range(0, motions.size(), 3):
		if motions[index + 2] != 0:
			continue
		var cell: Vector2i = Vector2i(motions[index], motions[index + 1])
		for source: int in airport.source_count():
			if airport.source_cell(source) == cell:
				_crowd.serve(source)


## People come in while their flight checks in, and more of them when the belt is full.
func _lead_crowd() -> void:
	var people: PackedInt32Array = PackedInt32Array()
	people.resize(airport.source_count())
	if airport.is_day():
		var waiting: PackedInt32Array = airport.sim.queues()
		for source: int in people.size():
			people[source] = waiting[source] * 2
		_lead_team(people)
		for flight: Dictionary in airport.flights():
			var left: int = Fields.whole(flight, "planned") - Fields.whole(flight, "checked_in")
			if left <= 0:
				continue
			var definition: Dictionary = airport.flight_defs[Fields.whole(flight, "id")]
			var first: float = Fields.list(definition, "checkin")[0]
			var hall: int = Fields.whole(definition, "source")
			if airport.now() > first - 8.0 and not airport.is_hatch(hall):
				people[hall] += mini(left, 7)
	for source: int in people.size():
		_crowd.set_demand(source, people[source])


## A team stands in line before its bags come down.
func _lead_team(people: PackedInt32Array) -> void:
	var news: Dictionary = airport.sim.trouble()
	var hall: int = -1
	if news.get("what") == "team":
		var from: float = Fields.number(news, "at") / Airport.TICKS_PER_SECOND
		if airport.now() > from - TEAM_EARLY and airport.now() < from + TEAM_STAYS:
			hall = Fields.whole(airport.flight_defs[Fields.whole(news, "flight")], "source")
			people[hall] = CrowdView.PLAYERS
	_crowd.lead_team(hall)


func _is_foggy() -> bool:
	return airport.is_day() and airport.sim.trouble().get("what") == "fog"


func _show_medals() -> void:
	cups.show_medals(Fields.list(airport.sim.books(), "medals"))


func _on_event(event: Dictionary) -> void:
	_apron.handle(event)
	mishaps.handle(event)
	match str(event["type"]):
		"plane_left":
			for flight: Dictionary in airport.sim.flights():
				if flight["id"] == event["flight"] and Fields.whole(flight, "lost") == 0:
					joy.wave_off(Fields.whole(event, "stand"), Fields.whole(flight, "id"))
		"day_started":
			_apron.clear()
			mishaps.clear()
			rebuild()
		"day_ended":
			_show_medals()
			decor.furnish()
			rebuild()
		"trouble":
			trouble.refresh()
			if event["what"] == "motor" and event["stage"] == "begins":
				var failing: Dictionary = airport.sim.failing()
				var ticks: float = Fields.number(failing, "until") - Fields.number(failing, "at")
				_crew.call_to(Fields.cell(event), ticks / Airport.TICKS_PER_SECOND)


func _on_setting_changed(key: StringName) -> void:
	if key == &"color_safe_palette" or key == &"":
		airport.refresh_look()
		rebuild()
