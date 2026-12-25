extends GdUnitTestSuite

## What the interface does for a hand on a mouse, a keyboard or a pad. Every part is in the hand
## after two steps at most, whichever of them it is.

const GAME: String = "res://src/game/game.tscn"
const LAST_SECONDS: float = 30.0

var _canvas: SubViewport
var _shell: Shell
var _airport: Airport
var _port: Port
var _tool: BuildTool


func before() -> void:
	Settings.use_path(create_temp_dir("shell_use").path_join("settings.cfg"))


func before_test() -> void:
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	_canvas = auto_free(SubViewport.new())
	_canvas.size = Vector2i(1920, 1080)
	add_child(_canvas)
	_airport = Airport.open("meridian", 1)
	_tool = BuildTool.new(_airport)
	_port = Port.new(_airport)
	_shell = Shell.new()
	_shell.set_up(_port)
	ShellLink.set_up_panels(_shell, _tool)
	_canvas.add_child(_shell)
	_port.hand.part_wanted.connect(func(kind: String) -> void: _port.hand.hold(Hand.PART, kind))
	_port.hand.tool_wanted.connect(func(tool: StringName) -> void: _port.hand.hold(tool, ""))
	_port.read.shop.offer(Array(PartCatalog.kinds()))
	_port.read.changed.emit(AirportReader.SHOP)
	await _settle()


func after_test() -> void:
	Settings.set_part_keys(false)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _settle() -> void:
	for frame: int in 3:
		_shell.advance(0.0)
		await await_idle_frame()


func _key(code: Key, shift: bool = false) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = is_pressed
		_canvas.push_input(event)


func _mouse(at: Vector2, is_pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = is_pressed
	_canvas.push_input(event, true)


func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	await _settle()


func _pad(button: JoyButton) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = is_pressed
		_canvas.push_input(event)


func test_every_part_is_two_steps_away_for_a_mouse() -> void:
	for kind: String in PartCatalog.kinds():
		_port.hand.put_away()
		await _settle()
		var tile: ToolTile = _shell.case.tile_with(kind)
		var at: Vector2 = tile.get_global_rect().get_center()
		# A long press opens the drawer, or takes the only part there is.
		_mouse(at, true)
		await await_millis(int(ToolTile.HOLD_SECONDS * 1000.0) + 120)
		_mouse(at, false)
		await _settle()
		if _port.hand.kind != kind or tile.group.parts.size() > 1:
			await _click(_shell.case.drawer.tile_of(kind))
		assert_str(_port.hand.kind).is_equal(kind)
		assert_bool(_shell.case.drawer.visible).is_false()


func test_a_second_press_opens_the_drawer() -> void:
	var tile: ToolTile = _shell.case.tile_of(&"belts")
	await _click(tile)
	assert_str(_port.hand.kind).is_equal("belt")
	assert_bool(_shell.case.drawer.visible).is_false()
	await _click(tile)
	assert_bool(_shell.case.drawer.visible).is_true()
	await _click(_shell.case.drawer.tile_of("express_belt"))
	assert_str(_port.hand.kind).is_equal("express_belt")
	_port.hand.put_away()
	await _click(tile)
	assert_str(_port.hand.kind).override_failure_message("the last part comes first").is_equal(
		"express_belt"
	)


## The key of a group goes on to its next part, so every part is there without looking.
func test_the_key_of_a_group_reaches_all_its_parts() -> void:
	for group: PartGroup in _port.read.shop.groups:
		_port.hand.put_away()
		var found: Dictionary[String, bool] = {}
		for press: int in group.parts.size():
			_key((KEY_0 + group.number) as Key)
			found[_port.hand.kind] = true
		assert_int(found.size()).is_equal(group.parts.size())


## Whoever sees the open drawer takes a part by its place.
func test_a_part_is_two_keys_away() -> void:
	_key(KEY_1)
	_key(KEY_3)
	assert_str(_port.hand.kind).is_equal("express_belt")


func test_with_the_setting_twenty_parts_have_a_key_of_their_own() -> void:
	Settings.set_part_keys(true)
	var kinds: PackedStringArray = PartCatalog.kinds()
	for index: int in mini(kinds.size(), ToolCase.WITH_KEY):
		_port.hand.put_away()
		_key((KEY_0 + (index + 1) % 10) as Key, index >= 10)
		assert_str(_port.hand.kind).is_equal(kinds[index])


## The player gives a key to every part after those.
func test_later_parts_can_have_a_key() -> void:
	var kinds: PackedStringArray = PartCatalog.kinds().slice(0, ToolCase.WITH_KEY)
	assert_dict(ToolCase.later_parts(kinds)).is_empty()
	kinds.append("belt")
	assert_dict(ToolCase.later_parts(kinds)).is_equal({&"part_21": PartCatalog.title("belt")})
	for action: StringName in ToolCase.later_parts(kinds):
		assert_bool(Settings.REMAPPABLE_ACTIONS.has(action)).is_true()
	assert_int(PartCatalog.kinds().size()).is_less_equal(ToolCase.MOST_PARTS)


func test_every_part_is_two_steps_away_for_a_pad() -> void:
	InputHints.set_device(InputGlyphs.Device.GAMEPAD, InputGlyphs.Family.XBOX)
	for kind: String in PartCatalog.kinds():
		_port.hand.put_away()
		var group: PartGroup = _port.read.shop.group_of(kind)
		_shell.wheel.open()
		_shell.wheel.choose(group.number - 1)
		_pad(ToolWheel.CROSS[group.parts.find(group.part_of(kind))])
		_pad(JOY_BUTTON_A)
		assert_str(_port.hand.kind).is_equal(kind)
		assert_bool(_shell.wheel.visible).is_false()


func test_the_wheel_holds_the_tools_in_its_last_place() -> void:
	var taken: Array[String] = []
	_shell.wheel.tool_chosen.connect(func(tool: String) -> void: taken.append(tool))
	_shell.wheel.open()
	_shell.wheel.choose(ToolWheel.TOOLS_PLACE)
	_shell.wheel.change(1)
	_shell.wheel.take()
	assert_array(taken).is_equal(["copy"])


func test_a_place_without_parts_is_not_chosen() -> void:
	_port.read.shop.offer(["belt"])
	_shell.wheel.open()
	_shell.wheel.choose(3)
	_shell.wheel.take()
	assert_str(_port.hand.kind).is_equal("belt")


func test_chips_say_what_is_on() -> void:
	await _click(_shell.tool_button("erase"))
	assert_str(_port.hand.tool).is_equal(Hand.ERASE)
	assert_bool(_shell.tool_button("erase").button_pressed).is_true()
	await _click(_shell.tool_button("erase"))
	assert_bool(_port.hand.is_empty()).is_true()
	_port.stage.show_overlay(Stage.HEAT)
	assert_bool(_shell.tool_button("heat").button_pressed).is_true()
	var chips: ChipRow = _shell.chips
	assert_str(chips.text_of(chips.chip("erase"))).is_equal("TOOL_ERASE")
	assert_bool(_shell.tool_button("undo").disabled).is_true()


func test_the_clock_shows_and_changes_the_speed() -> void:
	var stage: Stage = _port.stage
	var wanted: Array[int] = []
	stage.speed_wanted.connect(func(level: int) -> void: wanted.append(level))
	_airport.order({"do": "open_day"})
	_shell.refresh()
	await _settle()
	var clock: ClockCase = _shell.clock
	assert_str(clock.time_text()).is_equal(_port.read.clock.text())
	await _click(_shell.speed_button(2))
	await _click(_shell.speed_button(4))
	assert_array(wanted).is_equal([2, 4])
	var fastest: Button = _shell.speed_button(4)
	stage.show_pace(false, 4, false)
	assert_str(fastest.text).is_equal("16x")
	assert_bool(fastest.button_pressed).is_true()
	stage.show_pace(false, 4, false, true)
	assert_str(fastest.text).is_equal("8x")
	assert_object(fastest.icon).is_not_null()
	stage.show_pace(true, 0, false)
	assert_bool(_shell.clock.pause_button().button_pressed).is_true()
	assert_bool(_shell.clock.ahead_button().button_pressed).is_false()


func test_the_cursor_says_what_it_costs_or_why_not() -> void:
	var hand: Hand = _port.hand
	var cursor: CursorNote = _shell.cursor
	hand.hold(Hand.PART, "belt")
	hand.count = 14
	hand.cost = 56
	hand.moved.emit()
	assert_str(cursor.text()).is_equal("%s x 14 $56" % tr("PART_BELT"))
	hand.problem = tr("ERROR_NO_GROUND")
	hand.moved.emit()
	assert_str(cursor.text()).is_equal(tr("ERROR_NO_GROUND"))
	hand.problem = ""
	hand.cost = -20
	hand.count = 1
	hand.moved.emit()
	assert_str(cursor.text()).is_equal("%s +$20" % tr("PART_BELT"))
	hand.hold(Hand.NOTHING, "")
	assert_str(cursor.text()).is_empty()


func test_the_note_leads_to_the_worst_place() -> void:
	var places: Array[Vector2i] = []
	_port.stage.place_wanted.connect(func(cell: Vector2i) -> void: places.append(cell))
	var note: TroubleNoteCard = _shell.note
	assert_bool(note.visible).is_false()
	_airport.order({"do": "open_day"})
	_port.read.look(0.0)
	var worry: WorryNow = WorryNow.new()
	worry.title = "Gate 6 stands still"
	worry.detail = "23 bags wait"
	worry.icon = "jam"
	worry.cell = Vector2i(12, 7)
	_port.read.worries.worst = worry
	_port.read.changed.emit(AirportReader.WORRIES)
	await _settle()
	assert_str(_shell.note.title_text()).is_equal(worry.title)
	await _click(_shell.note)
	assert_array(places).is_equal([worry.cell])


func test_the_rail_leads_to_flights_and_opens_the_board() -> void:
	_airport.order({"do": "open_day"})
	_airport.run(20)
	_shell.refresh()
	await _settle()
	var wanted: Array[int] = []
	_port.stage.flight_wanted.connect(func(flight: int) -> void: wanted.append(flight))
	var first: FlightTag = _shell.rail.tags()[0]
	await await_millis(300)
	await _click(first)
	assert_array(wanted).is_equal([first.flight.index])
	await _click(_shell.rail.more_button())
	assert_bool(_shell.table.visible).is_true()
	await _click(_shell.table.line_of(first.flight.index))
	assert_int(wanted.size()).is_equal(2)
	_key(KEY_ESCAPE)
	assert_bool(_shell.table.visible).is_false()


func test_a_flight_in_trouble_is_never_folded_away() -> void:
	var flights: Array[FlightNow] = []
	for index: int in 12:
		var flight: FlightNow = FlightNow.new()
		flight.index = index
		flight.phase = FlightNow.Phase.OPEN
		flights.append(flight)
	flights[0].phase = FlightNow.Phase.GONE
	flights[10].doomed = 3
	var chosen: Array[FlightNow] = FlightRail.choose(flights, 4)
	assert_array(chosen).is_equal([flights[1], flights[2], flights[3], flights[10]])


func test_a_tag_counts_down_at_the_end() -> void:
	_airport.order({"do": "open_day"})
	_shell.refresh()
	var flight: FlightNow = _port.read.flights()[0]
	flight.phase = FlightNow.Phase.OPEN
	flight.planned = 10
	flight.loaded = 4
	flight.closes = _port.read.clock.seconds + 500.0
	var tag: FlightTag = auto_free(FlightTag.create(_port.read, flight))
	assert_str(tag.words()).is_equal("40%")
	assert_str(tag.pill_text()).is_empty()
	flight.closes = _port.read.clock.seconds + LAST_SECONDS
	flight.lost = 2
	flight.doomed = 3
	flight.stamp += 1
	tag.refresh()
	assert_str(tag.words()).is_equal("0:30")
	assert_str(tag.pill_text()).is_equal("-5")


func test_the_power_strip_is_only_there_where_power_is_short() -> void:
	var strip: PowerStrip = _shell.power
	assert_bool(strip.visible).is_equal(_port.read.power.limit > 0)
	_port.read.power.limit = 100
	_port.read.power.draw = 120
	_port.read.changed.emit(AirportReader.POWER)
	assert_str(strip.words()).contains("120 / 100")


func test_a_tip_speaks_after_a_moment() -> void:
	var tip: TipCase = _shell.tip
	tip.show_part(_shell.case.tile_of(&"belts"))
	assert_bool(tip.visible).is_false()
	await await_millis(400)
	assert_bool(tip.visible).is_true()
	tip.show_part(null)
	assert_bool(tip.visible).is_false()


func test_the_wheel_takes_the_place_of_the_case() -> void:
	var case: ToolCase = _shell.case
	var drawer: ToolDrawer = case.drawer
	_shell.wheel.open()
	_port.read.changed.emit(AirportReader.SHOP)
	assert_bool(case.visible).is_false()
	assert_bool(drawer.is_visible_in_tree()).is_false()
	_shell.wheel.close()
	assert_bool(case.visible).is_true()


func test_the_purse_names_the_contracts() -> void:
	var purse: PurseTag = _shell.purse
	var till: TillNow = _port.read.till
	assert_str(purse.contracts_text()).is_equal("%d/%d" % [till.met, till.goal])
	var width: float = purse.size.x
	purse.set_short(true)
	assert_float(purse.size.x).is_less(width)


func test_flights_that_left_stand_at_the_end_of_the_board() -> void:
	var gone: FlightNow = FlightNow.new()
	gone.phase = FlightNow.Phase.GONE
	var next: FlightNow = FlightNow.new()
	next.phase = FlightNow.Phase.OPEN
	assert_array(FlightTable.in_order([gone, next])).is_equal([next, gone])


## The first game of all begins in the morning, not at night.
func test_a_shell_that_opens_by_day_shows_the_rail() -> void:
	_airport.order({"do": "open_day"})
	var shell: Shell = Shell.new()
	shell.set_up(_port)
	ShellLink.set_up_panels(shell, _tool)
	_canvas.add_child(shell)
	shell.advance(0.0)
	assert_bool(shell.rail.visible).is_true()
	assert_bool(shell.plan.visible).is_false()


func test_the_game_with_the_new_interface() -> void:
	var dir: String = create_temp_dir("shell_game")
	DevTools.force_automated = true
	Save.use_path(dir.path_join("save.json"))
	Save.data = SaveMigrations.defaults()
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(3)
	var game: Game = runner.scene() as Game
	var ui: Shell = game.ui()
	assert_bool(ui.rail.visible).is_equal(game.airport.is_day())
	assert_bool(ui.plan.visible).is_equal(not game.airport.is_day())
	var money: int = game.airport.sim.money()
	runner.simulate_key_pressed(KEY_1)
	await runner.await_input_processed()
	assert_str(game.tool.kind).is_equal("belt")
	assert_str(game.port.hand.kind).is_equal("belt")
	game.tool.point_at(Vector2i(6, 8))
	game.tool.press()
	game.tool.point_at(Vector2i(9, 8))
	await runner.simulate_frames(2)
	assert_int(game.port.hand.count).is_greater(3)
	assert_int(game.port.hand.cost).is_greater(0)
	game.tool.release()
	await runner.simulate_frames(12)
	assert_int(game.airport.sim.money()).is_less(money)
	assert_int(game.port.read.till.money).is_equal(game.airport.sim.money())
	game.port.hand.undo_wanted.emit()
	assert_int(game.airport.sim.money()).is_equal(money)
	game.port.stage.overlay_wanted.emit(Stage.HEAT)
	assert_str(game.port.stage.overlay).is_equal(String(Stage.HEAT))
	DevTools.force_automated = false
	Save.data = SaveMigrations.defaults()


func test_a_new_hint_lets_go_of_what_the_last_one_pointed_at() -> void:
	var tile: Control = _shell.button_of("diverter")
	_shell.hint.show_hint("HINT_TAKE", tile)
	await await_millis(200)
	assert_that(tile.self_modulate).is_not_equal(Color.WHITE)
	_shell.hint.show_hint("HINT_PLACE")
	assert_that(tile.self_modulate).is_equal(Color.WHITE)


func test_the_note_makes_room_for_what_is_opened_over_it() -> void:
	_airport.order({"do": "open_day"})
	_shell.refresh()
	await _settle()
	var note: TroubleNoteCard = _shell.note
	assert_bool(note.visible).is_true()
	note.set_aside(true)
	_port.read.changed.emit(AirportReader.WORRIES)
	assert_bool(note.visible).is_false()
	note.set_aside(false)
	assert_bool(note.visible).is_true()


func test_the_note_at_the_pointer_keeps_off_the_panels() -> void:
	var view: Vector2 = Vector2(1280.0, 800.0)
	var needed: Vector2 = Vector2(320.0, 90.0)
	var there: Array[Rect2] = [Rect2(0.0, 0.0, 1280.0, 90.0), Rect2(300.0, 520.0, 700.0, 280.0)]
	for x: int in range(10, 1280, 90):
		for y: int in range(100, 510, 40):
			var at: Vector2 = Vector2(x, y)
			for is_above: bool in [false, true]:
				var place: Rect2 = Rect2(
					CursorNote.place_beside(at, needed, view, there, is_above), needed
				)
				assert_bool(Rect2(Vector2.ZERO, view).encloses(place)).is_true()
				assert_bool(place.has_point(at)).is_false()
				assert_bool(there.any(place.intersects)).is_false()


func test_no_text_is_smaller_than_the_smallest() -> void:
	_airport.order({"do": "open_day"})
	_shell.refresh()
	_shell.toggle_board()
	_shell.case.drawer.open(
		_port.read.shop.group_of("belt"), PackedStringArray(["1", "2", "3", "4"]), ""
	)
	await _settle()
	var least: int = int(SettingsData.SMALLEST_TEXT)
	for node: Node in _shell.find_children("*", "Control", true, false):
		if node is Label or node is Button:
			var control: Control = node
			(
				assert_int(control.get_theme_font_size(&"font_size"))
				. override_failure_message("%s" % control.get_path())
				. is_greater_equal(least)
			)
	for size: int in [
		FlightTag.CODE_SIZE, FlightTag.FOOT_SIZE, ToolTile.KEY_SIZE, ToolTile.NAME_SIZE
	]:
		assert_int(size).is_greater_equal(least)
