class_name Game
extends Node3D
## One airport being played. Connects the picture, the build tool, the panels and the save;
## the rules are in the simulation.

const AUTOSAVE_SECONDS: float = 45.0
const VIEW: PackedScene = preload("res://src/game/view/airport_view.tscn")

var airport: Airport
var tool: BuildTool
var view: AirportView
var reader: AirportReader:
	get:
		return port.read
var orders: Orders:
	get:
		return port.orders
var port: Port

var _ui: AirportUi
var _link: UiLink
var _input: BuildInput
var _onboarding: Onboarding
var _night: NightFlow
var _improvement: Improvement
var _opening: OpeningCheck = OpeningCheck.new()
var _feats: Feats = Feats.new()
var _until_save: float = AUTOSAVE_SECONDS
var _is_closing: bool = false

@onready var _layer: CanvasLayer = $Layer


func _ready() -> void:
	airport = Session.open()
	if airport == null:
		_stand_still()
		Rescue.ask_about_lost_airport(_layer)
		return
	view = VIEW.instantiate()
	add_child(view)
	view.set_up(airport)
	tool = BuildTool.new(airport)
	var build_view: BuildView = BuildView.new()
	add_child(build_view)
	build_view.set_up(tool, view)
	port = Port.new(airport)
	_link = ShellLink.new() if Shell.is_wanted() else HudLink.new()
	add_child(_link)
	_ui = _link.join(self, _layer)
	_input = BuildInput.new()
	add_child(_input)
	_input.set_up(tool, view)
	_night = NightFlow.new()
	add_child(_night)
	_night.set_up(airport, _ui, _layer)
	_night.finished.connect(_on_night_ready)
	_night.goal_celebrated.connect(view.joy.show_goal)
	_night.next_airport_pressed.connect(_on_next_airport)
	_night.day_again_pressed.connect(_on_day_again)
	_night.menu_pressed.connect(SceneRouter.go_to_menu)
	_onboarding = Onboarding.new()
	add_child(_onboarding)
	_onboarding.set_up(view, _ui, tool)
	_improvement = Improvement.new()
	add_child(_improvement)
	_improvement.set_up(view, _ui.hint)
	var sound: FlowSound = FlowSound.new()
	add_child(sound)
	sound.set_up(view)
	view.came_to_a_stop.connect(func() -> void: view.pace.level = 0)
	airport.happened.connect(_on_event)
	airport.broke_down.connect(_on_broke_down)
	_feats.earned.connect(Platform.backend.unlock_achievement)
	_feats.set_up(airport)
	tool.built.connect(_on_built)
	tool.removed.connect(func(_count: int, _money: int) -> void: Audio.play(&"erase"))
	tool.refused.connect(_on_refused)
	tool.flip_refused.connect(
		func() -> void:
			Audio.play(&"ui_error")
			Events.toast_requested.emit("TOAST_NO_SIDE")
	)
	tool.land_pressed.connect(LandSale.ask.bind(airport, _ui, _layer, view.refresh_land))
	_ui.refresh()
	Platform.backend.set_rich_presence("steam_display", "#Playing_" + airport.id)
	if _onboarding.is_leading():
		open_day()
	if Edition.is_over(airport):
		_night.open_demo_end.call_deferred()
	else:
		Unpacking.offer.call_deferred(airport, _ui, _layer, _on_unpacked)
	Rescue.tell_about_changes.call_deferred(airport, _ui, _layer)


func _process(delta: float) -> void:
	view.floating.panels = _ui.covered()
	view.advance(delta)
	_input.enabled = _ui.focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED
	_input.enabled = _input.enabled and not _ui.is_choosing()
	_link.advance(delta)
	tool.fills_rules = not _onboarding.is_leading()
	_until_save -= delta
	if _until_save <= 0.0:
		store()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and airport != null:
		store()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and not DevTools.is_automated():
		if airport != null and airport.is_day() and not get_tree().paused:
			open_pause()


func _unhandled_input(event: InputEvent) -> void:
	if not _input.enabled:
		return
	if event.is_action_pressed(&"pause"):
		_on_escape()
	elif event.is_action_pressed(&"time_pause"):
		pause_time()
	elif event.is_action_pressed(&"faster"):
		_faster()
	elif event.is_action_pressed(&"slower"):
		view.pace.change(-1)
	elif event.is_action_pressed(&"show_heat"):
		view.overlay.toggle(FlowOverlay.Mode.HEAT)
	elif event.is_action_pressed(&"show_late"):
		view.overlay.toggle(FlowOverlay.Mode.LATE)
	elif event.is_action_pressed(&"show_floor"):
		change_floor()
	elif event.is_action_pressed(&"show_board"):
		_link.show_board()
	elif event.is_action_pressed(&"show_trouble"):
		_link.show_trouble()
	elif event.is_action_pressed(&"show_blueprints"):
		_ui.blueprints.toggle()
	elif event.is_action_pressed(&"show_works"):
		open_works()
	elif event.is_action_pressed(&"build_menu"):
		_link.open_wheel()
	else:
		return
	get_viewport().set_input_as_handled()


func ui() -> AirportUi:
	return _ui


## Opens the airport, after a question when bags of tomorrow cannot get to their gates.
func open_day() -> void:
	if airport.is_day():
		return
	var worries: Array[Dictionary] = _opening.worries(airport)
	if worries.is_empty() or _onboarding.is_leading():
		_begin_day()
		return
	var dialog: ConfirmDialog = OpeningCheck.dialog(airport, worries)
	UiOverlay.open(_ui, dialog, _layer)
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure:
				_opening.wave_through(worries)
				_begin_day()
			else:
				_show_worry(worries[0])
	)


func _show_worry(fault: Dictionary) -> void:
	var cell: Vector2i = Fields.cell(fault)
	fly_to(cell)
	tool.put_away()
	tool.look_at_part(cell)


func fly_to(cell: Vector2i) -> void:
	view.show_floor(Floors.of(cell))
	view.rig.look_at_cell(Vector2(Floors.flat(cell)), Improvement.DISTANCE, AirportView.START_YAW)


func _begin_day() -> void:
	if not airport.order({"do": "open_day"}).is_empty():
		return
	view.pace.paused = false
	_improvement.put_away()
	view.errands.add(_ui.board.rebuild)
	store(true)


## Writes the airport into the save.
func store(is_morning: bool = false) -> void:
	_until_save = AUTOSAVE_SECONDS
	if _is_closing:
		return
	Session.keep(airport, is_morning)
	Save.save_game()


## Nothing of an airport that is not there, or can go no further, may move or be ordered.
func _stand_still() -> void:
	_is_closing = true
	set_process(false)
	set_process_unhandled_input(false)


func _on_broke_down() -> void:
	_stand_still()
	get_tree().paused = true
	Rescue.tell_about_bug(airport, _ui, _layer)


func _on_event(event: Dictionary) -> void:
	if str(event["type"]) == "day_ended":
		_on_day_ended()


func _on_day_ended() -> void:
	view.pace.level = 0
	tool.put_away()
	_ui.refresh()
	view.errands.add(_night.begin)


func _on_night_ready() -> void:
	view.errands.add(_ui.board.rebuild)
	_ui.refresh()
	view.refresh_land()
	_improvement.show_place()
	store()
	TillHelp.offer(airport, _ui, _layer, store)


func _on_day_again(with_machine: bool) -> void:
	store()
	_is_closing = true
	Session.play_daily(Session.date, with_machine)
	SceneRouter.go_to_game()


func _on_next_airport() -> void:
	store()
	var next: int = GameConfig.AIRPORTS.find(airport.id) + 1
	_is_closing = true
	SaveProfile.open_airport(Save.data, GameConfig.AIRPORTS[next])
	Save.save_game()
	SceneRouter.go_to_game()


func _on_built(parts: Array, _money: int) -> void:
	var is_machine: bool = false
	for part: Dictionary in parts:
		is_machine = is_machine or not PartPanel.WITH_SIDES.has(str(part["kind"]))
		var is_blank: bool = str(RuleText.rule_of(part).get("by", "none")) == "none"
		if PartCatalog.WITH_RULE.has(str(part["kind"])) and is_blank:
			# A diverter without a rule does nothing, so it asks for one at once. The tool stays in
			# the hand for the next one.
			tool.selected.emit(airport.sim.part_at(Fields.cell(part)))
	if is_machine:
		Audio.play(&"place_machine")
	else:
		Audio.desk.lay(parts.size())


func _on_refused(_problem: String) -> void:
	Audio.play(&"ui_error")


func open_contracts() -> void:
	if _night.can_sign() or _night.can_unlock():
		_night.open_contracts()
	else:
		UiOverlay.open(_ui, ContractList.create(airport), _layer)


func open_works() -> void:
	if WorkCatalog.of(airport).is_empty():
		return
	var works: WorksScreen = WorksScreen.create(airport)
	works.built.connect(_on_work_built)
	UiOverlay.open(_ui, works, _layer)


func _on_work_built() -> void:
	view.show_livery()
	_ui.refresh()
	_ui.board.rebuild()
	store()


func _on_unpacked() -> void:
	view.refresh_land()
	_on_work_built()


func pause_time() -> void:
	if airport.is_day():
		view.pace.paused = not view.pace.paused
	else:
		open_day()


## Beyond the highest speed time runs ahead to the next thing that needs the player.
func _faster() -> void:
	if view.pace.level < Pace.SPEEDS.size() - 1:
		view.pace.change(1)
	elif airport.is_day():
		view.run_ahead()


func change_floor() -> void:
	if airport.floors > 1:
		view.show_floor(1 - view.floor)
		Audio.play(&"ui_click")


## Escape first puts things away, then opens the menu.
func _on_escape() -> void:
	if tool.mode != BuildTool.Mode.SELECT:
		tool.cancel()
	else:
		open_pause()


## A page over the hall that came from one of the panels.
func open_page(page: Control) -> void:
	UiOverlay.open(_ui, page, _layer)


func open_pause() -> void:
	if get_tree().paused:
		return
	store()
	get_tree().paused = true
	var menu: PauseMenu = PauseMenu.create(airport)
	menu.resumed.connect(func() -> void: get_tree().paused = false)
	menu.menu_requested.connect(SceneRouter.go_to_menu)
	UiOverlay.open(_ui, menu, _layer)
