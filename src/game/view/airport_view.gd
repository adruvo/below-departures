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
var halls: HallPlateView = HallPlateView.new()
var works: WorksView = WorksView.new()
var mishaps: MishapView = MishapView.new()
var jams: JamView = JamView.new()
var faults: FaultView = FaultView.new()
var flight_marks: FlightMarks = FlightMarks.new()
var gates: GateBoardView = GateBoardView.new()
var board: HallBoardView = HallBoardView.new()
var joy: CelebrationView = CelebrationView.new()
var floating: FloatingSigns = FloatingSigns.new()
var keepers: KeeperView = KeeperView.new()
## What the start and the end of a day leave to the next pictures.
var errands: Errands = Errands.new()

var _window: Rect2 = Rect2()
## What belonged to the player when the hall was furnished.
var _land: Array[Rect2] = []
var _rounds_left: int = 0
var _lookout: Lookout
var _floor_share: float = 0.0
var _moment: ViewMoment = ViewMoment.new()
## The parts of the picture that need nothing but a ViewLayer has, in the order they are set up:
## furniture comes before the people who walk around it.
var _layers: Array[ViewLayer] = [
	TerminalView.new(),
	ConcourseView.new(),
	ApronView.new(),
	CrowdView.new(),
	CrewView.new(),
	WeatherView.new(),
	works,
	TroubleView.new(),
	TunnelView.new(),
	CupView.new(),
	RoofLight.new(),
]

@onready var rig: CameraRig = $CameraRig
@onready var ground: GroundView = $Ground
@onready var machine: MachineView = $Machine
@onready var signs: SignView = $Signs
@onready var ghost: GhostView = $Ghost
@onready var _bags: BagView = $Bags
@onready var _light: DayLight = $DayLight


func set_up(new_airport: Airport) -> void:
	airport = new_airport
	var has_deck: bool = airport.floors > 1
	RenderingServer.global_shader_parameter_set(&"deck", Floors.HEIGHT if has_deck else NO_DECK)
	RenderingServer.global_shader_parameter_set(&"shown_floor", 0.0)
	machine.floors = airport.floors
	_bags.set_up(airport.floors)
	rig.top = Floors.HEIGHT if has_deck else 0.0
	var stage: ViewStage = ViewStage.of(airport, decor)
	ground.set_up(airport, stage.look)
	add_child(marks)
	marks.set_up(stage.look)
	marks.refresh(_is_own)
	add_child(decor)
	decor.set_up(airport, stage.look)
	decor.furnish()
	_land = Land.owned(airport)
	signs.set_up(airport)
	for layer: ViewLayer in _layers:
		add_child(layer)
		layer.set_up(stage)
	add_child(mishaps)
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
	add_child(keepers)
	keepers.set_up(airport.floors)
	add_child(board)
	board.set_up(airport, BOARD_AT)
	add_child(errands)
	add_child(joy)
	joy.set_up(airport)
	_lookout = Lookout.over(airport)
	show_livery()
	add_child(overlay)
	overlay.set_up(airport)
	_light.set_up(airport, stage.look)
	_light.light_land(_is_own)
	rig.set_limits(airport.size)
	look_at_machine()
	rig.cut()
	airport.machine_changed.connect(rebuild)
	airport.happened.connect(_on_event)
	airport.books_changed.connect(ducts.refresh)
	for layer: ViewLayer in _layers:
		airport.books_changed.connect(layer.refresh_books)
	Events.setting_changed.connect(_on_setting_changed)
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
	keepers.move(seconds)
	keepers.rails.seek(delta)
	var is_foggy: bool = _is_foggy()
	_light.show_fog(1.0 if is_foggy else 0.0, delta)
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
	_moment.delta = delta
	_moment.seconds = seconds
	_moment.tempo = 1.0 if delta <= 0.0 else seconds / delta
	_moment.distance = rig.current_distance()
	_moment.floor = floor
	_moment.day = _light.day
	_moment.dusk = _light.dusk
	_moment.sun_way = _light.sun_way()
	_moment.is_foggy = is_foggy
	for layer: ViewLayer in _layers:
		layer.move(_moment)


## The machine that a sign on the screen speaks about, `BuildTool.NOWHERE` where there is none.
func cell_of_sign(at: Vector2) -> Vector2i:
	return floating.cell_at(at, rig.camera, rig.current_distance(), _floating_groups())


## The sign itself, null where there is none.
func sign_at(at: Vector2) -> FloatingSign:
	return floating.sign_at(at, rig.camera, rig.current_distance(), _floating_groups())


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
		pace.is_stuck = not airport.sim.jams().is_empty()
		while _rounds_left > 0:
			_go_on_with_snapshot()
		machine.move_belts(airport.sim)
		var motions: PackedInt32Array = airport.sim.motions()
		machine.react(motions, view_time, _window)
		stepped.emit(motions)
		_show_bags()
		for layer: ViewLayer in _layers:
			layer.beat(motions)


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
	_light.light_land(_is_own)
	for layer: ViewLayer in _layers:
		layer.refresh_land()
	var land: Array[Rect2] = Land.owned(airport)
	if land != _land:
		_land = land
		decor.furnish(true)


func _is_own(field: Vector2) -> bool:
	for area: Rect2 in Land.owned(airport):
		if area.has_point(field):
			return true
	return false


func rebuild() -> void:
	machine.rebuild(airport.sim)
	ground.refresh_deck()
	decor.refresh()
	signs.rebuild()
	faults.refresh()
	keepers.rebuild(airport.sim)
	_take_snapshot()
	_show_bags()
	for layer: ViewLayer in _layers:
		layer.rebuild()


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


func _is_foggy() -> bool:
	return airport.is_day() and airport.sim.trouble().get("what") == "fog"


func _on_event(event: Dictionary) -> void:
	for layer: ViewLayer in _layers:
		layer.handle(event)
	mishaps.handle(event)
	match str(event["type"]):
		"plane_left":
			for flight: Dictionary in airport.sim.flights():
				if flight["id"] == event["flight"] and Fields.whole(flight, "lost") == 0:
					joy.wave_off(Fields.whole(event, "stand"), Fields.whole(flight, "id"))
		"day_started":
			mishaps.clear()
			errands.add(rebuild)
		"day_ended":
			errands.add(rebuild)
			errands.add(decor.furnish.bind(true))


func _on_setting_changed(key: StringName) -> void:
	if key == &"color_safe_palette" or key == &"":
		airport.refresh_look()
		rebuild()
