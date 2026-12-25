extends GdUnitTestSuite

## Every setting of a part can be reached on its label, and the simulation keeps what is chosen.

const PLACE: Vector2i = Vector2i(60, 24)

var _canvas: SubViewport
var _airport: Airport
var _port: Port
var _tool: BuildTool
var _shell: Shell


func before_test() -> void:
	TranslationServer.set_locale("en")
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	_canvas = auto_free(SubViewport.new())
	_canvas.size = Vector2i(1920, 1080)
	add_child(_canvas)
	_airport = Airport.open("meridian", 24)
	_tool = BuildTool.new(_airport)
	_port = Port.new(_airport)
	_shell = Shell.new()
	_shell.set_up(_port)
	ShellLink.set_up_panels(_shell, _tool)
	_canvas.add_child(_shell)
	await _settle()


func _settle() -> void:
	for frame: int in 4:
		_shell.advance(0.0)
		await await_idle_frame()


## Stands a part on the first free field and opens its label.
func _open(kind: String) -> Vector2i:
	for y: int in range(1, 40):
		for x: int in range(1, 100):
			var cell: Vector2i = Vector2i(x, y)
			var part: Dictionary = {"kind": kind, "cell": [x, y], "dir": "north"}
			if kind == "hold_bar":
				part["config"] = {"hold": HoldNow.new().to_fields()}
			if _airport.order({"do": "edit", "remove": [], "place": [part]}).is_empty():
				_shell.part.show_part(cell, true)
				await _settle()
				return cell
	fail("no room for " + kind)
	return Vector2i.ZERO


func _press(text: String) -> void:
	for node: Node in _shell.part.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.text == text:
			button.pressed.emit()
			await _settle()
			return
	fail("no button " + text)


func test_a_hold_bar_waits_for_what_is_chosen() -> void:
	var cell: Vector2i = await _open("hold_bar")
	await _press(HoldNow.TITLES[HoldNow.BAGS])
	await _press(str(HoldNow.COUNTS[2]))
	assert_int(_port.read.parts.at(cell).hold.number).is_equal(HoldNow.COUNTS[2])
	await _press(HoldNow.TITLES[HoldNow.HOUR])
	var hour: int = _port.read.parts.at(cell).hold.number
	await _press("HOLD_LATER")
	assert_int(_port.read.parts.at(cell).hold.number).is_equal(hour + HoldNow.HOUR_STEP)
	await _press(HoldNow.TITLES[HoldNow.GATE])
	await _press("3")
	assert_int(_port.read.parts.at(cell).hold.number).is_equal(2)
	assert_str(String(_port.read.parts.at(cell).hold.by)).is_equal(String(HoldNow.GATE))


func test_a_hold_bar_is_tied_to_the_next_field_that_is_pressed() -> void:
	var cell: Vector2i = await _open("hold_bar")
	assert_bool(_shell.part.take_field(PLACE)).is_false()
	await _press(HoldNow.TITLES[HoldNow.FIELD])
	assert_bool(_shell.part.is_picking).is_true()
	_tool.point_at(PLACE)
	_tool.press()
	await _settle()
	assert_vector(_port.read.parts.at(cell).hold.cell).is_equal(PLACE)
	assert_bool(_shell.part.is_picking).is_false()


func test_a_tower_hands_out_one_kind_last_and_keeps_its_seconds() -> void:
	var cell: Vector2i = await _open("tower")
	await _press(PartSettings.lead_text(Lead.SECONDS[2]))
	await _press(TowerOrder.TITLES[TowerOrder.LAST])
	var now: PartNow = _port.read.parts.at(cell)
	assert_str(String(now.order.by)).is_equal(String(TowerOrder.LAST))
	assert_str(now.order.kind).is_not_empty()
	assert_int(now.lead).is_equal(Lead.SECONDS[2])


## Nobody chosen and only when full: everybody goes when the way ahead is full.
func test_a_sign_can_wait_for_a_full_way() -> void:
	var cell: Vector2i = await _open("diverter")
	_shell.part.sheet.full_switch().toggled.emit(true)
	await _settle()
	var rule: SortRule = _port.read.parts.at(cell).rule
	assert_bool(rule.full).is_true()
	assert_str(String(rule.by)).is_equal(String(SortRule.NONE))
