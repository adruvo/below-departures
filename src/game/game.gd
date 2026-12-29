class_name Game
extends Node3D
## One airport being played: the airport, its picture, the build tool, the port for the interface,
## and a list of modules that do the rest. The rules are in the simulation.

const VIEW: PackedScene = preload("res://src/game/view/airport_view.tscn")

var airport: Airport
var tool: BuildTool
var view: AirportView
var port: Port
var reader: AirportReader:
	get:
		return port.read
var orders: Orders:
	get:
		return port.orders
var desk: PageDesk

var link: ShellLink = ShellLink.new()
var guide: GuideDesk = GuideDesk.new()
var keeper: SaveKeeper = SaveKeeper.new()
var pages: PageOpener = PageOpener.new()
var day: DayDesk = DayDesk.new()
var night: NightDesk = TableDesk.new() if Session.is_board() else NightDesk.new()
var builder: BuildDesk = BuildDesk.new()
var shift: ShiftDesk = ShiftDesk.new()
var finale: FinaleDesk = FinaleDesk.new()

## On its way to another scene: nothing may move or be written any more.
var is_closing: bool = false

## In the order they join and are asked.
var _modules: Array[GameModule] = [
	link,
	guide,
	keeper,
	pages,
	day,
	night,
	builder,
	shift,
	finale,
	AdviceDesk.new(),
	KeyDesk.new(),
	ThinkPause.new(),
	Listeners.new(),
	AwayPause.new(),
	PadRumble.new(),
]

@onready var layer: CanvasLayer = $Layer


func _ready() -> void:
	airport = Session.open()
	if airport == null:
		stand_still()
		Rescue.ask_about_lost_airport(layer)
		return
	view = VIEW.instantiate()
	add_child(view)
	view.set_up(airport)
	tool = BuildTool.new(airport)
	var build_view: BuildView = BuildView.new()
	add_child(build_view)
	build_view.set_up(tool, view)
	port = Port.new(airport)
	for module: GameModule in _modules:
		add_child(module)
		module.join(self)
	airport.broke_down.connect(_on_broke_down)
	ui().refresh()
	for module: GameModule in _modules:
		module.begin()


func _process(delta: float) -> void:
	view.signs.panels = ui().covered() + view.halls.boxes()
	view.advance(delta)
	for module: GameModule in _modules:
		module.advance(delta)


func _exit_tree() -> void:
	# Without an airport nobody has taken them.
	for module: GameModule in _modules:
		if module.get_parent() == null:
			module.free()


func ui() -> Shell:
	return link.ui


func fly_to(cell: Vector2i) -> void:
	view.show_floor(Floors.of(cell))
	var place: Vector2 = Vector2(Floors.flat(cell))
	view.rig.look_at_cell(place, Improvement.DISTANCE, AirportView.START_YAW, port.stage.eye)


func change_floor() -> void:
	if airport.floors > 1:
		view.show_floor(1 - view.floor)
		Audio.play(&"ui_click")


## Nothing of an airport that is not there, or can go no further, may move or be ordered.
func stand_still() -> void:
	is_closing = true
	set_process(false)


func _on_broke_down() -> void:
	stand_still()
	get_tree().paused = true
	Rescue.tell_about_bug(airport, desk)
