extends Node
## The real game in the hand of somebody who sees nothing but its pictures: it reads steps from a
## file, sends them as mouse, keys and pad, takes a picture and stands still until the next steps.
## Run: godot --path . --resolution 1280x800 -- --pilot=E:/play new
## Then write E:/play/steps.txt; it is gone when it was read, and E:/play/answer.txt comes when the
## picture E:/play/NAME.png is there. `new` begins with an empty profile, without it the one of the
## last time goes on. One step per line, places in pixels of the picture:
##
##   m X Y          moves the mouse             c X Y, r X Y     left and right click
##   d X Y X Y ..   drags along these places    w N              turns the wheel, down below 0
##   k NAME [ctrl]  presses a key               h NAME S         holds a key for S seconds
##   p NAME ..      presses pad buttons         ph NAME S        holds one
##   s AXIS V S     holds a stick or a trigger  z S              lets S seconds pass
##   st X Y S       pushes the left stick
##   size WxH, scale N, lang CODE               shot NAME        takes a picture
##   out            the window loses focus      joyoff           the pad is taken away
##   room           a profile whose Model Room is open, and the menu
##   kept FILE ID   opens a kept night          quit

const Driver := preload("res://tools/driver.gd")
const LookRoom := preload("res://tools/look_room.gd")
const PAUSE_FPS: int = 6
const PAD: Dictionary[String, JoyButton] = {
	"a": JOY_BUTTON_A,
	"b": JOY_BUTTON_B,
	"x": JOY_BUTTON_X,
	"y": JOY_BUTTON_Y,
	"back": JOY_BUTTON_BACK,
	"start": JOY_BUTTON_START,
	"l3": JOY_BUTTON_LEFT_STICK,
	"r3": JOY_BUTTON_RIGHT_STICK,
	"lb": JOY_BUTTON_LEFT_SHOULDER,
	"rb": JOY_BUTTON_RIGHT_SHOULDER,
	"up": JOY_BUTTON_DPAD_UP,
	"down": JOY_BUTTON_DPAD_DOWN,
	"left": JOY_BUTTON_DPAD_LEFT,
	"right": JOY_BUTTON_DPAD_RIGHT,
}
const AXES: Dictionary[String, JoyAxis] = {
	"lx": JOY_AXIS_LEFT_X,
	"ly": JOY_AXIS_LEFT_Y,
	"rx": JOY_AXIS_RIGHT_X,
	"ry": JOY_AXIS_RIGHT_Y,
	"lt": JOY_AXIS_TRIGGER_LEFT,
	"rt": JOY_AXIS_TRIGGER_RIGHT,
}

## The folder of steps and pictures.
var argument: String = ""

var _driver: Driver = Driver.new()
var _is_busy: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_driver)
	Settings.use_path("user://pilot.cfg")
	Save.use_path("user://pilot.json")
	if OS.get_cmdline_user_args().has("new"):
		Settings.reset_to_defaults()
		Save.store.delete_all()
		Save.data = SaveMigrations.defaults()
	SceneRouter.go_to_menu()
	await _driver.wait(4.0)
	_rest("ready")


func _process(_delta: float) -> void:
	var file: String = argument.path_join("steps.txt")
	if _is_busy or not FileAccess.file_exists(file):
		return
	_is_busy = true
	var lines: PackedStringArray = FileAccess.get_file_as_string(file).split("\n", false)
	DirAccess.remove_absolute(file)
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	for line: String in lines:
		await _do(line.strip_edges().split(" ", false))
	_rest("done")


## Nothing moves while somebody looks at the picture.
func _rest(answer: String) -> void:
	Engine.time_scale = 0.0
	Engine.max_fps = PAUSE_FPS
	_is_busy = false
	var file: FileAccess = FileAccess.open(argument.path_join("answer.txt"), FileAccess.WRITE)
	file.store_string(answer)


func _do(words: PackedStringArray) -> void:
	if words.is_empty():
		return
	var rest: PackedStringArray = words.slice(1)
	match words[0]:
		"m":
			await _driver.move(_place(rest, 0))
		"c", "r":
			await _driver.move(_place(rest, 0))
			await _driver.wait(Driver.TAP)
			var index: MouseButton = MOUSE_BUTTON_LEFT if words[0] == "c" else MOUSE_BUTTON_RIGHT
			await _driver.button(true, index)
			await _driver.wait(Driver.TAP)
			await _driver.button(false, index)
		"d":
			await _drag(rest)
		"w":
			await _driver.wheel(rest[0].to_int())
		"k":
			await _driver.key(OS.find_keycode_from_string(rest[0]), rest.has("ctrl"))
		"h":
			await _hold(rest[0], rest[1].to_float())
		"p":
			for name: String in rest:
				await _driver.pad(PAD[name])
				await _driver.wait(0.1)
		"ph":
			await _driver.pad(PAD[rest[0]], rest[1].to_float())
		"s":
			await _driver.stick(AXES[rest[0]], rest[1].to_float())
			await _driver.wait(rest[2].to_float())
			await _driver.stick(AXES[rest[0]], 0.0)
		"st":
			await _driver.stick(AXES["lx"], rest[0].to_float())
			await _driver.stick(AXES["ly"], rest[1].to_float())
			await _driver.wait(rest[2].to_float())
			await _driver.stick(AXES["lx"], 0.0)
			await _driver.stick(AXES["ly"], 0.0)
		"z":
			await _driver.wait(rest[0].to_float())
		_:
			await _change(words[0], rest)


func _change(what: String, rest: PackedStringArray) -> void:
	match what:
		"size":
			get_window().size = Vector2i(rest[0].to_int(), rest[0].get_slice("x", 1).to_int())
		"scale":
			Settings.set_ui_scale(rest[0].to_float())
		"lang":
			Settings.set_language(rest[0])
		"out":
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		"joyoff":
			Input.joy_connection_changed.emit(0, false)
		"kept":
			Career.keep(Airport.open(rest[1], 7, FileAccess.get_file_as_string(rest[0])))
			SceneRouter.go_to_game()
			await _driver.wait(2.0)
		"room":
			LookRoom.fill(Save.data)
			SceneRouter.go_to_menu()
			await _driver.wait(1.5)
		"shot":
			await _driver.wait(0.3)
			await RenderingServer.frame_post_draw
			var picture: Image = get_viewport().get_texture().get_image()
			picture.save_png(argument.path_join(rest[0] + ".png"))
		"quit":
			get_tree().quit()
		_:
			print("pilot: no such step: ", what)
	await _driver.wait(0.3)


func _drag(numbers: PackedStringArray) -> void:
	await _driver.move(_place(numbers, 0))
	await _driver.button(true)
	for index: int in range(2, numbers.size(), 2):
		var from: Vector2 = _place(numbers, index - 2)
		var to: Vector2 = _place(numbers, index)
		for step: int in 6:
			await _driver.move(from.lerp(to, (step + 1) / 6.0))
	await _driver.wait(Driver.TAP)
	await _driver.button(false)


func _hold(name: String, seconds: float) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = OS.find_keycode_from_string(name)
		event.keycode = event.physical_keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		if pressed:
			await _driver.wait(seconds)


func _place(numbers: PackedStringArray, from: int) -> Vector2:
	var at: Vector2 = Vector2(numbers[from].to_float(), numbers[from + 1].to_float())
	return get_viewport().get_final_transform().affine_inverse() * at
