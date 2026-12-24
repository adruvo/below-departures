class_name Game
extends Node3D
## One airport being played. Connects the picture, the build tool, the panels and the save;
## the rules are in the simulation.

const AUTOSAVE_SECONDS: float = 45.0

var airport: Airport
var tool: BuildTool

var _hud: Hud = Hud.new()
var _input: BuildInput = BuildInput.new()
var _onboarding: Onboarding = Onboarding.new()
var _night: NightFlow = NightFlow.new()
var _improvement: Improvement = Improvement.new()
var _opening: OpeningCheck = OpeningCheck.new()
var _feats: Feats = Feats.new()
var _until_save: float = AUTOSAVE_SECONDS
var _is_closing: bool = false

@onready var view: AirportView = $View
@onready var _layer: CanvasLayer = $Layer


func _ready() -> void:
	airport = Session.open()
	view.set_up(airport)
	tool = BuildTool.new(airport)
	var build_view: BuildView = BuildView.new()
	add_child(build_view)
	build_view.set_up(tool, view)
	_layer.add_child(_hud)
	_hud.set_up(airport, tool, view.overlay)
	add_child(_input)
	_input.set_up(tool, view)
	add_child(_night)
	_night.set_up(airport, _hud, _layer)
	_night.finished.connect(_on_night_ready)
	_night.goal_celebrated.connect(view.joy.show_goal)
	_night.next_airport_pressed.connect(_on_next_airport)
	_night.day_again_pressed.connect(_on_day_again)
	_night.menu_pressed.connect(SceneRouter.go_to_menu)
	add_child(_onboarding)
	_onboarding.set_up(view, _hud, tool)
	add_child(_improvement)
	_improvement.set_up(view, _hud.hint)
	var sound: FlowSound = FlowSound.new()
	add_child(sound)
	sound.set_up(view)
	_connect_hud()
	airport.happened.connect(_on_event)
	_feats.earned.connect(Platform.backend.unlock_achievement)
	_feats.set_up(airport)
	airport.books_changed.connect(_hud.refresh)
	tool.built.connect(_on_built)
	tool.removed.connect(func(_count: int, _money: int) -> void: Audio.play_sfx(&"erase", 0.05))
	tool.refused.connect(_on_refused)
	tool.flip_refused.connect(
		func() -> void:
			Audio.play_ui(&"ui_error")
			Events.toast_requested.emit("TOAST_NO_SIDE")
	)
	tool.copied.connect(_hud.blueprints.offer)
	tool.land_pressed.connect(_on_land_pressed)
	_hud.refresh()
	Platform.backend.set_rich_presence("steam_display", "#Playing_" + airport.id)
	if _onboarding.is_leading():
		open_day()
	if Edition.is_over(airport):
		_night.open_demo_end.call_deferred()
	else:
		_unpack.call_deferred()


func _process(delta: float) -> void:
	view.floating.panels = _hud.covered()
	view.advance(delta)
	_input.enabled = _hud.focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED
	_input.enabled = _input.enabled and not _hud.radial.visible
	_hud.clock.show_time(airport, view.pace, Fields.whole(airport.sim.books(), "day"))
	_hud.show_now()
	tool.fills_rules = not _onboarding.is_leading()
	_until_save -= delta
	if _until_save <= 0.0:
		store()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and airport != null:
		store()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and not DevTools.is_automated():
		if airport != null and airport.is_day() and not get_tree().paused:
			_open_pause()


func _unhandled_input(event: InputEvent) -> void:
	if not _input.enabled:
		return
	if event.is_action_pressed(&"pause"):
		_on_escape()
	elif event.is_action_pressed(&"time_pause"):
		_on_time_pause()
	elif event.is_action_pressed(&"faster"):
		_faster()
	elif event.is_action_pressed(&"slower"):
		view.pace.change(-1)
	elif event.is_action_pressed(&"show_heat"):
		view.overlay.toggle(FlowOverlay.Mode.HEAT)
	elif event.is_action_pressed(&"show_late"):
		view.overlay.toggle(FlowOverlay.Mode.LATE)
	elif event.is_action_pressed(&"show_floor"):
		_change_floor()
	elif event.is_action_pressed(&"show_board"):
		_on_show_board()
	elif event.is_action_pressed(&"show_works"):
		_on_works()
	elif event.is_action_pressed(&"build_menu"):
		_hud.radial.open(RadialItems.list(airport))
	else:
		return
	get_viewport().set_input_as_handled()


func hud() -> Hud:
	return _hud


## Opens the airport, after a question when bags of tomorrow cannot get to their gates.
func open_day() -> void:
	if airport.is_day():
		return
	var worries: Array[Dictionary] = _opening.worries(airport)
	if worries.is_empty() or _onboarding.is_leading():
		_begin_day()
		return
	var dialog: ConfirmDialog = OpeningCheck.dialog(airport, worries)
	UiOverlay.open(_hud, dialog, _layer)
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
	_fly_to(cell)
	tool.put_away()
	tool.look_at_part(cell)


func _fly_to(cell: Vector2i) -> void:
	view.show_floor(Floors.of(cell))
	view.rig.look_at_cell(Vector2(Floors.flat(cell)), Improvement.DISTANCE, AirportView.START_YAW)


func _begin_day() -> void:
	if not airport.order({"do": "open_day"}).is_empty():
		return
	view.pace.paused = false
	_improvement.put_away()
	_hud.board.rebuild()
	store()


## Writes the airport into the save.
func store() -> void:
	_until_save = AUTOSAVE_SECONDS
	if _is_closing:
		return
	Session.keep(airport)
	Save.save_game()


func _connect_hud() -> void:
	_hud.clock.open_pressed.connect(open_day)
	_hud.clock.pause_pressed.connect(_on_time_pause)
	_hud.clock.speed_pressed.connect(_on_speed_pressed)
	_hud.clock.ahead_pressed.connect(view.run_ahead)
	view.came_to_a_stop.connect(_on_came_to_a_stop)
	_hud.purse.contracts_pressed.connect(_on_contracts)
	_hud.purse.works_pressed.connect(_on_works)
	_hud.bar.overlay_pressed.connect(view.overlay.toggle)
	view.overlay.changed.connect(_hud.bar.show_overlay)
	_hud.bar.floor_pressed.connect(_change_floor)
	view.floor_changed.connect(_hud.bar.show_floor)
	_hud.bar.blueprints_pressed.connect(_hud.blueprints.toggle)
	_hud.blueprints.taken.connect(tool.take_stamp)
	_hud.blueprints.code_wanted.connect(
		func(dialog: CodeDialog) -> void: UiOverlay.open(_hud, dialog, _layer)
	)
	_hud.menu_button.pressed.connect(_open_pause)
	_hud.radial.chosen.connect(_on_radial)
	_hud.board.flapped.connect(_on_flapped)
	_hud.board.trouble_line().place_wanted.connect(_fly_to)
	_hud.board.flight_pointed.connect(view.flight_marks.point_out)


func _on_event(event: Dictionary) -> void:
	if str(event["type"]) == "day_ended":
		_on_day_ended()


func _on_day_ended() -> void:
	view.pace.level = 0
	tool.put_away()
	_hud.refresh()
	_night.begin.call_deferred()


func _on_night_ready() -> void:
	_hud.board.rebuild()
	_hud.refresh()
	view.refresh_land()
	_improvement.show_place()
	store()
	_offer_help()


## Nobody has to give up an airport because the till is empty.
func _offer_help() -> void:
	var help: int = airport.sim.help_offered()
	var report: Dictionary = Fields.group(airport.sim.books(), "report")
	var is_working: bool = Fields.whole(report, "delivered") * 2 >= Fields.whole(report, "planned")
	if help == 0 or is_working:
		return
	var text: String = tr("HELP_TEXT").format({"money": Ui.money(help)}) + _worth_selling()
	var dialog: ConfirmDialog = ConfirmDialog.create("HELP_TITLE", text, "HELP_TAKE", "HELP_LATER")
	UiOverlay.open(_hud, dialog, _layer)
	dialog.finished.connect(
		func(is_taken: bool) -> void:
			if is_taken and airport.order({"do": "ask_for_help"}).is_empty():
				Audio.play_sfx(&"stamp")
				store()
	)


## What stands in the hall may be worth more than the town can lend.
func _worth_selling() -> String:
	var best: Dictionary = PartCatalog.dearest(airport)
	if best.is_empty():
		return ""
	return "\n\n" + tr("HELP_SELL").format(best)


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
	Audio.play_sfx(&"place_machine" if is_machine else &"place", 0.06, -3.0)


func _on_refused(_problem: String) -> void:
	Audio.play_ui(&"ui_error")


func _on_land_pressed(parcel: int) -> void:
	var definition: Dictionary = Fields.list(airport.map, "parcels")[parcel]
	var text: String = tr("LAND_TEXT").format({"cost": Ui.money(Fields.whole(definition, "cost"))})
	var dialog: ConfirmDialog = ConfirmDialog.create("LAND_TITLE", text, "LAND_BUY")
	UiOverlay.open(_hud, dialog, _layer)
	dialog.finished.connect(
		func(confirmed: bool) -> void:
			if confirmed:
				_buy_land(parcel)
	)


func _buy_land(parcel: int) -> void:
	var problem: String = airport.order({"do": "buy_parcel", "parcel": parcel})
	if problem.is_empty():
		view.refresh_land()
		Audio.play_sfx(&"stamp")
	else:
		Audio.play_ui(&"ui_error")
		Events.toast_requested.emit("ERROR_" + problem.to_upper())


func _on_contracts() -> void:
	if _night.can_sign() or _night.can_unlock():
		_night.open_contracts()
	else:
		UiOverlay.open(_hud, ContractList.create(airport), _layer)


func _on_works() -> void:
	if WorkCatalog.of(airport).is_empty():
		return
	var works: WorksScreen = WorksScreen.create(airport)
	works.built.connect(_on_work_built)
	UiOverlay.open(_hud, works, _layer)


func _on_work_built() -> void:
	view.show_livery()
	_hud.refresh()
	_hud.board.rebuild()
	store()


## A new airport starts with what the engineer brings along from the last one.
func _unpack() -> void:
	if not Session.is_career():
		return
	var last: Airport = Career.before(airport)
	if last == null or not PackingScreen.has_choice(airport, last):
		return
	var packing: PackingScreen = PackingScreen.create(airport, last)
	packing.done.connect(_on_unpacked.bind(last))
	UiOverlay.open(_hud, packing, _layer)


func _on_unpacked(last: Airport) -> void:
	Career.keep(last)
	view.refresh_land()
	_on_work_built()


func _on_time_pause() -> void:
	if airport.is_day():
		view.pace.paused = not view.pace.paused
		Audio.play_ui(&"ui_click")
	else:
		open_day()


func _on_speed_pressed(level: int) -> void:
	view.pace.choose(level)


## Beyond the highest speed time runs ahead to the next thing that needs the player.
func _faster() -> void:
	if view.pace.level < Pace.SPEEDS.size() - 1:
		view.pace.change(1)
	elif airport.is_day():
		view.run_ahead()


func _on_came_to_a_stop() -> void:
	view.pace.level = 0
	if airport.is_day():
		Audio.play_ui(&"ui_open")


func _change_floor() -> void:
	if airport.floors > 1:
		view.show_floor(1 - view.floor)
		Audio.play_ui(&"ui_click")


func _on_show_board() -> void:
	if InputHints.device == InputGlyphs.Device.GAMEPAD and not _hud.board.is_folded():
		if _hud.board.focus_first():
			return
	_hud.board.set_folded(not _hud.board.is_folded())


func _on_flapped() -> void:
	Audio.play_sfx(&"flap", 0.2, -24.0)


func _on_radial(id: String) -> void:
	match id:
		"erase":
			tool.take_eraser()
		"copy":
			tool.take_copier()
		"blueprint":
			_hud.blueprints.toggle()
		"floors":
			_change_floor()
		"contract":
			_on_contracts()
		"works":
			_on_works()
		_:
			tool.take_part(id)


## Escape first puts things away, then opens the menu.
func _on_escape() -> void:
	if tool.mode != BuildTool.Mode.SELECT:
		tool.cancel()
	else:
		_open_pause()


func _open_pause() -> void:
	if get_tree().paused:
		return
	store()
	get_tree().paused = true
	var menu: PauseMenu = PauseMenu.create(airport)
	menu.resumed.connect(func() -> void: get_tree().paused = false)
	menu.menu_requested.connect(SceneRouter.go_to_menu)
	UiOverlay.open(_hud, menu, _layer)
