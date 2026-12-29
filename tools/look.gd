extends "res://tools/playtest.gd"
## Shows the whole game with its panels in any state, for judging the interface.
## Run: godot --path . --resolution 1280x800 -- --look=C:/shots/a airport=puddleton day=3 \
##   scale=1.5 steps="cut:12,5;part:11,5;shot:panel;open;run:80;late;shot:late;end;shot:report"
## The solver bot plays up to the night before `day` and builds for it. "sandbox" as a day starts on
## the first morning with an empty hall. save=FILE opens a night kept by the example `career` of the
## prover instead, see docs/testing.md. `longer` makes every text a
## good third longer, `pad` shows the buttons of a pad, `safe` the colour-safe palette.
## Every shot goes to the path of --look and its own name.
##
##   click:x,y    presses a tile
##   cut:x,y      takes the part away          open         opens the airport
##   part:x,y     selects the part             run:seconds  lets the day run, end to its last second
##   hover:x,y    points at a tile             late, heat   shows the overlay
##   sign:n       rests on the rule sign that is number n on the screen, from the left
##   floor:n      shows a floor                gates:n      opens the gates of flight n
##   take:kind    takes a part in hand         near:x,y,d   looks at a tile from a distance
##   drag:x,y,a,b draws with it from x,y to a,b
##   pull:x,y,a,b the same without letting go   wheel:n   opens the wheel at place n, from 0
##   stalls:a,b=XX puts pieces up in front of the first hall, for flight XX
##   say:NAME     plays a sound left of the picture, for its caption (with captions=1)
##   key:NAME     presses a key                press:TEXT   presses the button with this text or key
##   wait:s       waits                        shot:name    takes a picture
##   cost:frames  prints what the new interface costs a frame, with time running
##   prepare      lets the bot build again     list         prints all parts and mistakes
##   menu         leaves to the main menu      dark         runs until the fuse blows
##   page:NAME    opens a page, see look_pages  tab:name   turns to a tab of the settings
##   close        closes every page
##   room         opens the Model Room          board:ID opens a board of it, with the machine of a
##                bot when ",1" stands behind the name
##   call         somebody rings and waits for an answer (ring: runs until it is a real call)
##   set:a=b      size=1280x800, scale=1.5, language=sk, longer=1 (or 0) from now on

const LookPages := preload("res://tools/look_pages.gd")
const LookRoom := preload("res://tools/look_room.gd")
const SAVE_PATH: String = "user://look_save.json"
const SEED: int = 7
const TICKS_A_FRAME: int = 40

## Path and first part of the name of all pictures, from --look=PATH.
var argument: String = ""

var _page: Page
var _options: Dictionary[String, String] = {
	"airport": "puddleton",
	"day": "1",
	"steps": "shot:look",
	"language": "en",
	"scale": "1.0",
}


func _ready() -> void:
	add_child(_driver)
	for word: String in OS.get_cmdline_user_args():
		_options[word.get_slice("=", 0)] = word.trim_prefix(word.get_slice("=", 0) + "=")
	_run()


func _run() -> void:
	Settings.use_path("user://look_settings.cfg")
	Settings.reset_to_defaults()
	Settings.set_language(_options["language"])
	Settings.set_captions(_options.has("captions"))
	Settings.set_ui_scale(_options["scale"].to_float())
	Settings.set_color_safe_palette(_options.has("safe"))
	_make_words_longer(_options.has("longer"))
	Save.use_path(SAVE_PATH)
	Save.data = SaveMigrations.defaults()
	_play_until(_options["airport"], _options["day"])
	SceneRouter.go_to_game()
	await _driver.until(func() -> bool: return _game() != null, LOADING_SECONDS)
	await _driver.wait(1.5)
	if _options.has("pad"):
		InputHints.set_device(InputGlyphs.Device.GAMEPAD, InputGlyphs.Family.XBOX)
	for step: String in _options["steps"].split(";", false):
		await _do(step.get_slice(":", 0), step.get_slice(":", 1))
	Save.finish()
	Save.store.delete_all()
	get_tree().quit(1 if _failed else 0)


## Words of a language that needs more room than any of today.
static func _make_words_longer(are_longer: bool) -> void:
	var key: String = "internationalization/pseudolocalization/"
	for setting: String in ["replace_with_accents", "double_vowels", "fake_bidi", "override"]:
		ProjectSettings.set_setting(key + setting, false)
	ProjectSettings.set_setting(key + "expansion_ratio", 0.38)
	ProjectSettings.set_setting(key + "prefix", "")
	ProjectSettings.set_setting(key + "suffix", "")
	TranslationServer.pseudolocalization_enabled = are_longer
	TranslationServer.reload_pseudolocalization()


func _play_until(id: String, day: String) -> void:
	var kept: String = ""
	if _options.has("save"):
		kept = FileAccess.get_file_as_string(_options["save"])
	var airport: Airport = Airport.open(id, SEED, kept)
	if day != "sandbox" and kept.is_empty():
		for past: int in day.to_int() - 1:
			BotPlayer.prepare(airport)
			airport.order({"do": "open_day"})
			while airport.is_day():
				airport.run(TICKS_A_FRAME)
		# With evening=yes the letters still lie there.
		if not _options.has("evening"):
			BotPlayer.prepare(airport)
	Career.keep(airport)


func _do(verb: String, object: String) -> void:
	var game: Game = _game()
	match verb:
		"cut":
			game.airport.order({"do": "edit", "remove": [_numbers(object)], "place": []})
		"part":
			game.tool.selected.emit(game.airport.sim.part_at(_cell(object)))
		"hover":
			await _driver.move(_screen(game, _cell(object)))
		"click":
			await _driver.click(_screen(game, _cell(object)))
		"sign":
			await _driver.move(_sign_place(game, object.to_int()))
		"near":
			var place: Array = _numbers(object)
			game.view.rig.look_at_cell(Vector2(_cell(object)), float(str(place[2])), 34.0)
			game.view.rig.cut()
		"floor":
			game.view.show_floor(object.to_int())
		"take":
			game.tool.take_part(object)
		"drag", "pull":
			InputHints.pointer = _screen(game, _cell(",".join(object.split(",").slice(2))))
			game.tool.point_at(_cell(object))
			game.tool.press()
			game.tool.point_at(_cell(",".join(object.split(",").slice(2))))
			if verb == "drag":
				game.tool.release()
		"wheel":
			var shell: Shell = game.ui()
			if not shell.wheel.visible:
				shell.wheel.open()
			shell.wheel.choose(object.to_int())
		"gates":
			game.ui().plan.line_of(object.to_int()).pressed.emit()
		"open":
			game.day.open_day()
		"menu":
			game.keeper.store()
			SceneRouter.go_to_menu()
			await _driver.wait(2.5)
		"room", "board":
			LookRoom.fill(Save.data)
			if verb == "room":
				SceneRouter.go_to_room()
			else:
				LookRoom.open_board(object)
			await _driver.wait(2.5)
		"page":
			_page = await LookPages.open(game, object)
			if _page == null:
				_fail("no such page: %s" % object)
			else:
				_page.show_all()
		"tab":
			(_page as SettingsPage).show_tab(StringName(object))
		"close":
			if is_instance_valid(_page):
				_page.finish()
		"set":
			await _change(object.get_slice("=", 0), object.get_slice("=", 1))
		"run":
			_run_day(object.to_float())
		"dark":
			_run_until_dark()
		"ring":
			_run_until_call(game)
		"end":
			_run_day(INF)
			await _driver.wait(3.0)
		"late":
			game.view.overlay.show_mode(FlowOverlay.Mode.LATE)
		"heat":
			game.view.overlay.show_mode(FlowOverlay.Mode.HEAT)
		"prepare":
			BotPlayer.prepare(game.airport)
			game.ui().refresh()
		"cost":
			await _measure(game.ui(), object.to_int())
		"list":
			_list(game.airport)
		"stalls":
			# Paid with what the machine is worth: only the hall is to be looked at.
			var ground: Rect2i = Rect2i(Vector2i(34, 0), game.airport.size)
			var sold: Array = []
			for part: Dictionary in game.airport.sim.parts_in(ground):
				sold.append(part["cell"])
			game.airport.order({"do": "edit", "remove": sold, "place": []})
			var stalls: Array = []
			for piece: String in object.split(","):
				var words: PackedStringArray = piece.split("=")
				stalls.append({"hall": 0, "piece": words[0]})
				if words.size() > 1:
					stalls[-1]["flight"] = words[1]
			print("stalls: ", game.orders.set_upstairs(stalls))
		"say":
			Audio.play(StringName(object), Vector2(-2.0, 0.0), {"gate": 3, "flight": "BB"})
		"key":
			await _driver.key(OS.find_keycode_from_string(object))
		"press":
			await _press(object)
		"call":
			_ring(game)
		"wait":
			await _driver.wait(object.to_float())
		"shot":
			await _driver.wait(0.8)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%s.png" % [argument, object])
		_:
			_fail("no such step: %s" % verb)


func _change(name: String, value: String) -> void:
	match name:
		"size":
			var numbers: PackedStringArray = value.split("x")
			get_window().size = Vector2i(numbers[0].to_int(), numbers[1].to_int())
		"scale":
			Settings.set_ui_scale(value.to_float())
		"language":
			Settings.set_language(value)
		"longer":
			_make_words_longer(value == "1")
	await _driver.wait(0.4)


## The interface is advanced twice a frame meanwhile, once by the game and once here, where the
## time is taken. Both together look twice as often, so this half does the work of one.
func _measure(shell: Shell, frames: int) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var costs: PackedFloat64Array = PackedFloat64Array()
	for frame: int in frames:
		await get_tree().process_frame
		var start: int = Time.get_ticks_usec()
		shell.advance(get_process_delta_time())
		costs.append((Time.get_ticks_usec() - start) / 1000.0)
	costs.sort()
	var sum: float = 0.0
	for cost: float in costs:
		sum += cost
	print(
		(
			"interface: %.3f ms a frame, 99 of 100 under %.3f, longest %.3f"
			% [sum / frames, costs[int(frames * 0.99)], costs[-1]]
		)
	)
	for is_shown: bool in [true, false, true, false]:
		shell.visible = is_shown
		var start: int = Time.get_ticks_usec()
		for frame: int in frames:
			await get_tree().process_frame
		var average: float = (Time.get_ticks_usec() - start) / 1000.0 / frames
		print("whole frame %s: %.2f ms" % ["with it" if is_shown else "without", average])
	shell.visible = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


func _list(airport: Airport) -> void:
	for y: int in airport.size.y:
		for x: int in airport.size.x:
			var part: Dictionary = airport.sim.part_at(Vector2i(x, y))
			if not part.is_empty() and Fields.cell(part) == Vector2i(x, y):
				print("%s %s %s %s" % [part["kind"], part["cell"], part["dir"], part["config"]])
	print(airport.faults())


func _sign_place(game: Game, number: int) -> Vector2:
	var camera: Camera3D = game.view.rig.camera
	var distance: float = game.view.rig.current_distance()
	var boxes: Array[Rect2] = []
	for node: Node in game.view.find_children("*", "RuleSign", true, false):
		var sign: FloatingSign = node
		if sign.visible:
			boxes.append(sign.shown_box(camera, distance))
	boxes.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	return boxes[mini(number, boxes.size() - 1)].get_center()


func _run_day(seconds: float) -> void:
	var airport: Airport = _game().airport
	var end: float = airport.now() + seconds
	while airport.is_day() and airport.now() < end:
		airport.run(TICKS_A_FRAME)


func _run_until_dark() -> void:
	var airport: Airport = _game().airport
	while airport.is_day() and Fields.number(airport.sim.fuse(), "dark") <= 0.0:
		airport.run(1)


## Somebody rings by themselves, not before the first second they may.
func _run_until_call(game: Game) -> void:
	while game.airport.is_day() and game.reader.calls.now == null:
		game.airport.run(5)
		game.reader.look_at_all()


func _press(text: String) -> void:
	for node: Node in get_tree().root.find_children("*", "Button", true, false):
		var button: Button = node
		if button.is_visible_in_tree() and (button.text == text or tr(button.text) == text):
			await _driver.press(button)
			return
	_fail("no button says %s" % text)


func _cell(text: String) -> Vector2i:
	var numbers: Array = _numbers(text)
	return Vector2i(int(str(numbers[0])), int(str(numbers[1])))


func _numbers(text: String) -> Array:
	return Array(text.split(",")).map(func(number: String) -> int: return number.to_int())


## Nobody rings on their own in a picture, so the reader is told about somebody.
func _ring(game: Game) -> void:
	var call: CallNow = CallNow.new()
	call.words = "The captain of PH: six skiers are still at the bar. Will you hold the door?"
	call.until = game.airport.now() + 9.0
	call.patience = 15.0
	for words: String in ["Hold it for 20 seconds", "Let it go"]:
		var answer: AnswerNow = AnswerNow.new()
		answer.words = words
		answer.price = 0 if call.answers.is_empty() else -50
		call.answers.append(answer)
	game.reader._looks[AirportReader.CALLS] = func() -> void: pass
	game.reader.calls.now = call
	game.reader.changed.emit(AirportReader.CALLS)
