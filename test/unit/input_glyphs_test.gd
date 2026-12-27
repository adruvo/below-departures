extends GdUnitTestSuite

## A pad has too few buttons for these: the name of the tool in the last place of the wheel.
const IN_WHEEL: Dictionary[StringName, String] = {
	&"redo": "redo",
	&"show_blueprints": "blueprint",
	&"show_shelf": "shelf",
	&"show_shift": "shift",
	&"show_advice": "show_me",
}
## With a pad the button that builds opens the label of the part below it.
const WITH_BUILD: StringName = &"open_label"


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	return event


func _button(index: JoyButton) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = index
	return event


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func test_device_for_event() -> void:
	assert_int(InputGlyphs.device_for_event(_key(KEY_A))).is_equal(InputGlyphs.Device.KEYBOARD)
	assert_int(InputGlyphs.device_for_event(_button(JOY_BUTTON_A))).is_equal(
		InputGlyphs.Device.GAMEPAD
	)
	assert_int(InputGlyphs.device_for_event(_axis(JOY_AXIS_LEFT_X, 0.9))).is_equal(
		InputGlyphs.Device.GAMEPAD
	)
	assert_int(InputGlyphs.device_for_event(InputEventMouseButton.new())).is_equal(
		InputGlyphs.Device.KEYBOARD
	)


func test_noise_does_not_switch_device() -> void:
	assert_int(InputGlyphs.device_for_event(_axis(JOY_AXIS_LEFT_X, 0.1))).is_equal(-1)
	assert_int(InputGlyphs.device_for_event(InputEventMouseMotion.new())).is_equal(-1)


func test_event_text() -> void:
	Settings.set_language("en")
	assert_str(InputGlyphs.event_text(_key(KEY_SPACE))).is_equal("Space")
	assert_str(InputGlyphs.event_text(_key(KEY_W))).is_equal("W")
	assert_str(InputGlyphs.event_text(_button(JOY_BUTTON_A))).is_equal("A")
	assert_str(InputGlyphs.event_text(_button(JOY_BUTTON_START))).is_equal("Start")
	assert_str(InputGlyphs.event_text(_button(JOY_BUTTON_PADDLE1))).is_equal("R4")
	assert_str(InputGlyphs.event_text(_button(JOY_BUTTON_TOUCHPAD))).is_equal(
		"Btn %d" % JOY_BUTTON_TOUCHPAD
	)
	assert_str(InputGlyphs.event_text(_axis(JOY_AXIS_LEFT_X, -1.0))).is_equal("LS Left")
	assert_str(InputGlyphs.event_text(_axis(JOY_AXIS_RIGHT_Y, 1.0))).is_equal("RS Down")
	assert_str(InputGlyphs.event_text(_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0))).is_equal("RT")
	assert_str(InputGlyphs.event_text(InputEventMouseMotion.new())).is_equal("")


func test_keycode_fallback_when_no_physical_key() -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_ENTER
	assert_str(InputGlyphs.event_text(event)).is_equal("Enter")


func test_action_text_by_device() -> void:
	assert_str(InputGlyphs.action_text(&"ui_accept", InputGlyphs.Device.KEYBOARD)).is_equal("Enter")
	assert_str(InputGlyphs.action_text(&"ui_accept", InputGlyphs.Device.GAMEPAD)).is_equal("A")
	assert_str(InputGlyphs.action_text(&"ui_cancel", InputGlyphs.Device.GAMEPAD)).is_equal("B")
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.GAMEPAD)).is_equal("Start")
	assert_str(InputGlyphs.action_text(&"no_such_action", InputGlyphs.Device.KEYBOARD)).is_equal("")


func test_every_gameplay_action_has_keyboard_and_gamepad_binding() -> void:
	for action: StringName in Settings.REMAPPABLE_ACTIONS:
		if String(action).begins_with("part_"):
			# The player gives these their keys, see ToolCase.later_parts.
			continue
		assert_str(InputGlyphs.action_text(action, InputGlyphs.Device.KEYBOARD)).is_not_empty()
		if not IN_WHEEL.has(action) and action != WITH_BUILD:
			assert_str(InputGlyphs.action_text(action, InputGlyphs.Device.GAMEPAD)).is_not_empty()


func test_what_has_no_button_of_a_pad_is_in_the_wheel() -> void:
	for action: StringName in IN_WHEEL:
		assert_array(ToolWheel.TOOLS).contains([IN_WHEEL[action]])


func test_pads_are_told_apart_by_their_names() -> void:
	var names: Dictionary[String, InputGlyphs.Family] = {
		"XInput Controller": InputGlyphs.Family.XBOX,
		"Xbox Series X Controller": InputGlyphs.Family.XBOX,
		"DualSense Wireless Controller": InputGlyphs.Family.PLAYSTATION,
		"Sony PS4 Controller": InputGlyphs.Family.PLAYSTATION,
		"Steam Deck Controller": InputGlyphs.Family.DECK,
		"Wooden Joystick 3000": InputGlyphs.Family.GENERIC,
	}
	for name: String in names:
		assert_int(InputGlyphs.family_of(name)).is_equal(names[name])


func test_shoulders_have_the_name_of_their_pad() -> void:
	var bumper: InputEventJoypadButton = _button(JOY_BUTTON_RIGHT_SHOULDER)
	var trigger: InputEventJoypadMotion = _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	assert_str(InputGlyphs.shoulder_name(bumper, InputGlyphs.Family.XBOX)).is_equal("RB")
	assert_str(InputGlyphs.shoulder_name(bumper, InputGlyphs.Family.DECK)).is_equal("R1")
	assert_str(InputGlyphs.shoulder_name(trigger, InputGlyphs.Family.PLAYSTATION)).is_equal("L2")
	assert_bool(InputGlyphs.is_shoulder(_button(JOY_BUTTON_A))).is_false()


func test_every_button_of_a_pad_that_the_game_uses_has_a_picture_or_a_name() -> void:
	for action: StringName in Settings.REMAPPABLE_ACTIONS:
		var event: InputEvent = InputGlyphs.action_event(action, InputGlyphs.Device.GAMEPAD)
		if event != null and not InputGlyphs.has_picture(event):
			assert_str(InputGlyphs.event_text(event)).is_not_empty()
	assert_bool(InputGlyphs.has_picture(_button(JOY_BUTTON_PADDLE1))).is_false()
	assert_bool(InputGlyphs.has_picture(_key(KEY_A))).is_false()


func test_hints_follow_the_pad() -> void:
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	var mark: KeyMark = auto_free(KeyMark.create(&"build", false))
	add_child(mark)
	InputHints.set_device(InputGlyphs.Device.GAMEPAD, InputGlyphs.Family.PLAYSTATION)
	assert_object(mark.get_child(0)).is_instanceof(PadGlyph)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	var cap: KeyMark = auto_free(KeyMark.create(&"undo", false))
	add_child(cap)
	assert_object(cap.get_child(0)).is_instanceof(PanelContainer)
	var none: KeyMark = auto_free(KeyMark.create(&"no_such_action", false))
	add_child(none)
	assert_bool(none.visible).is_false()


func test_long_names_of_keys_are_in_the_language_of_the_player() -> void:
	Settings.set_language("sk")
	assert_str(InputGlyphs.event_text(_key(KEY_SPACE))).is_equal("Medzerník")
	assert_str(InputGlyphs.event_text(_key(KEY_W))).is_equal("W")
	Settings.set_language("en")
	assert_str(InputGlyphs.event_text(_key(KEY_SPACE))).is_equal("Space")


func test_thousands_are_parted_the_way_of_the_language() -> void:
	Settings.set_language("en")
	assert_str(Amounts.money(1046)).is_equal("$1,046")
	assert_str(Amounts.number(999)).is_equal("999")
	Settings.set_language("sk")
	assert_str(Amounts.number(1234567)).is_equal("1\u00a0234\u00a0567")
	Settings.set_language("en")
