class_name ToolWheel
extends Control
## The tool case for the pad. Hold the trigger, push a stick towards a group, and let go to take
## the part in the middle. The shoulders change the part, the cross goes straight to one of them:
## up is the first, then clockwise. A short press of the trigger keeps the wheel open until
## something is taken. A group has its place for the whole career; the last place holds the
## tools.

## Name of a tool, as an icon.
signal tool_chosen(tool: String)

const OUTER: float = 312.0
const INNER: float = 170.0
const MIDDLE: float = 150.0
const PLACES: int = 8
const TOOLS_PLACE: int = 7
## Between two places, in units.
const SPLIT: float = 9.0
const PICTURE: float = 96.0
const ICON: float = 46.0
const STICK_MIN: float = 0.5
## So far beside a place the stick may point and still mean it.
const REACH: float = 1.1
## A trigger that was held shorter than this leaves the wheel open.
const TAP_SECONDS: float = 0.25
const ARC_STEPS: int = 14
const CROSS: Array[JoyButton] = [
	JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT
]
const TOOLS: PackedStringArray = [
	"erase",
	"copy",
	"blueprint",
	"redo",
	"late",
	"floors",
	"contract",
	"works",
	"shelf",
	"shift",
	"show_me",
]

var _port: Port
var _place: int = 0
## The tool in the last place.
var _tool: int = 0
var _parts: Dictionary[StringName, PartForSale] = {}
var _open_for: float = 0.0
## How far each axis of the sticks is pushed.
var _axes: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
var _title: Label
var _name: Label
var _others: Label
var _keys: HBoxContainer


func set_up(port: Port) -> void:
	_port = port
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var words: VBoxContainer = Ui.column(self, 4)
	words.custom_minimum_size.x = MIDDLE * 1.72
	words.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	words.grow_horizontal = Control.GROW_DIRECTION_BOTH
	words.grow_vertical = Control.GROW_DIRECTION_BOTH
	_title = _line(words, &"CaseTitle")
	_name = _line(words, &"CaseStrong")
	_keys = Ui.row(words, 8)
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	_keys.add_child(KeyMark.create(&"wheel_left", false, 28.0))
	_keys.add_child(KeyMark.create(&"wheel_right", false, 28.0))
	_others = _line(words, &"CaseTiny")


func open() -> void:
	if visible:
		close()
		return
	_open_for = 0.0
	_axes.fill(0.0)
	for group: PartGroup in _port.read.shop.groups:
		_parts[group.id] = _port.hand.part_of(group)
	if _group() == null and _place != TOOLS_PLACE:
		_place = 0
	visible = true
	_show_place()
	if not Juice.reduced_motion:
		Juice.fade_in(self, Tokens.CALM_TIME)


func close() -> void:
	visible = false


## Takes what is in the middle.
func take() -> void:
	close()
	if _place == TOOLS_PLACE:
		tool_chosen.emit(_tools()[_tool])
	else:
		_port.hand.take(_parts[_group().id], _group())


## Points at one of the eight places. Nothing happens on one that is still empty.
func choose(place: int) -> void:
	if (
		place == _place
		or (place != TOOLS_PLACE and _port.read.shop.group_number(place + 1) == null)
	):
		return
	_place = place
	Audio.play(&"ui_hover")
	_show_place()


## Another part of the group, or another tool.
func change(by: int) -> void:
	if _place == TOOLS_PLACE:
		_tool = posmod(_tool + by, _tools().size())
	else:
		var group: PartGroup = _group()
		var now: int = group.parts.find(_parts[group.id])
		_parts[group.id] = group.parts[posmod(now + by, group.parts.size())]
	Audio.play(&"ui_hover")
	_show_place()


## The part of the group with this number, from 0.
func pick(number: int) -> void:
	if _place == TOOLS_PLACE:
		change(1 if number < 2 else -1)
	elif number < _group().parts.size():
		change(number - _group().parts.find(_parts[_group().id]))


func title_text() -> String:
	return _name.text


func _process(delta: float) -> void:
	if visible:
		_open_for += delta


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		_aim((motion.position - size * 0.5) / INNER, 0.6)
	elif event is InputEventMouseButton and event.is_pressed():
		take()
	elif (
		event is InputEventJoypadButton
		and CROSS.has((event as InputEventJoypadButton).button_index)
	):
		if event.is_pressed():
			pick(CROSS.find((event as InputEventJoypadButton).button_index))
	elif event is InputEventJoypadMotion and not event.is_action(&"build_menu"):
		_aim(_stick(event as InputEventJoypadMotion), STICK_MIN)
	elif event.is_action_released(&"build_menu") and _open_for >= TAP_SECONDS:
		take()
	elif event.is_action_pressed(&"build") or event.is_action_pressed(&"ui_accept"):
		take()
	elif event.is_action_pressed(&"wheel_left") or event.is_action_pressed(&"ui_left"):
		change(-1)
	elif event.is_action_pressed(&"wheel_right") or event.is_action_pressed(&"ui_right"):
		change(1)
	elif (
		event.is_action_pressed(&"cancel_tool")
		or event.is_action_pressed(&"build_menu")
		or event.is_action_pressed(&"ui_cancel")
	):
		close()
	get_viewport().set_input_as_handled()


## Whichever stick is pushed further.
func _stick(motion: InputEventJoypadMotion) -> Vector2:
	if motion.axis <= JOY_AXIS_RIGHT_Y:
		_axes[motion.axis] = motion.axis_value
	var left: Vector2 = Vector2(_axes[0], _axes[1])
	var right: Vector2 = Vector2(_axes[2], _axes[3])
	return left if left.length() >= right.length() else right


func _aim(way: Vector2, least: float) -> void:
	if way.length() >= least:
		choose(_nearest(way.angle() + PI * 0.5))


## The place with something in it that lies closest to this way, from the top clockwise.
func _nearest(angle: float) -> int:
	var best: int = _place
	var least: float = REACH
	for place: int in PLACES:
		var is_there: bool = place == TOOLS_PLACE or _port.read.shop.group_number(place + 1) != null
		var off: float = absf(angle_difference(angle, place * TAU / PLACES))
		# Between two that are as near, the one that is chosen already stays.
		if is_there and off < least - (0.01 if place == _place else 0.02):
			least = off
			best = place
	return best


func _group() -> PartGroup:
	return _port.read.shop.group_number(_place + 1)


func _tools() -> PackedStringArray:
	var open: PackedStringArray = PackedStringArray()
	for tool: String in TOOLS:
		var is_there: bool = true
		match tool:
			"floors":
				is_there = _port.stage.floors > 1
			"works":
				is_there = _port.read.till.has_works
			"shelf":
				is_there = _port.read.shelf.is_there()
			"shift":
				is_there = _port.read.shift.is_there()
			"show_me":
				is_there = _port.read.reports.has_advice()
		if is_there:
			open.append(tool)
	return open


func _show_place() -> void:
	var others: PackedStringArray = PackedStringArray()
	if _place == TOOLS_PLACE:
		var tools: PackedStringArray = _tools()
		_title.text = tr("GROUP_TOOLS")
		_name.text = tr("TOOL_" + _text_key(tools[_tool]))
		_keys.visible = true
	else:
		var group: PartGroup = _group()
		var part: PartForSale = _parts[group.id]
		_title.text = tr(group.title())
		var price: String = tr("PART_PAID") if part.price == 0 else Amounts.money(part.price)
		_name.text = tr(part.title()) + "  " + price
		_name.modulate = Color.WHITE if part.is_to_be_had() else Tokens.bad_light()
		_keys.visible = group.parts.size() > 1
		for other: PartForSale in group.parts:
			if other != part:
				others.append(tr(other.title()))
	_others.text = ", ".join(others)
	_others.visible = not others.is_empty()
	queue_redraw()


func _draw() -> void:
	draw_circle(size * 0.5, MIDDLE, Color(Tokens.CASE, 0.96), true, -1.0, true)
	for place: int in PLACES:
		_draw_place(place)
	# The chosen one again, so that its edge lies over its neighbours.
	_draw_place(_place)


func _draw_place(place: int) -> void:
	var group: PartGroup = _port.read.shop.group_number(place + 1)
	var is_tools: bool = place == TOOLS_PLACE
	var is_chosen: bool = place == _place
	var shape: PackedVector2Array = _shape(place)
	if group == null and not is_tools:
		draw_colored_polygon(shape, Color(Tokens.CASE, 0.35))
		return
	var face: Color = Tokens.CARD_HIGH.lerp(Tokens.CARD_LOW, 0.5)
	if is_tools:
		face = Tokens.CASE_RAISED
	draw_colored_polygon(shape, Tokens.GO if is_chosen else Color(face, 0.96))
	shape.append(shape[0])
	draw_polyline(shape, Color.WHITE if is_chosen else Tokens.CASE, 5.0 if is_chosen else 2.0, true)
	var angle: float = place * TAU / PLACES - PI * 0.5
	var middle: Vector2 = size * 0.5 + Vector2.from_angle(angle) * (OUTER + INNER) * 0.5
	if is_tools:
		var ink: Color = Tokens.GO_INK if is_chosen else Tokens.CREAM
		var box: Rect2 = Rect2(middle - Vector2.ONE * ICON * 0.5, Vector2.ONE * ICON)
		draw_texture_rect(Ui.icon(_tools()[_tool]), box, false, ink)
		return
	var picture: Texture2D = PartCatalog.thumbnail(_parts[group.id].kind)
	var drawn: Vector2 = picture.get_size() * (PICTURE / picture.get_width())
	draw_texture_rect(picture, Rect2(middle - drawn * 0.5, drawn), false)


## A piece of the ring. The gaps to its neighbours are as wide inside as outside.
func _shape(place: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var angle: float = place * TAU / PLACES - PI * 0.5
	for radius: float in [OUTER, INNER]:
		var half: float = PI / PLACES - SPLIT * 0.5 / radius
		for step: int in ARC_STEPS + 1:
			var share: float = float(step) / ARC_STEPS * 2.0 - 1.0
			var way: float = share if radius == OUTER else -share
			points.append(size * 0.5 + Vector2.from_angle(angle + half * way) * radius)
	return points


static func _text_key(tool: String) -> String:
	match tool:
		"blueprint":
			return "BLUEPRINTS"
		"contract":
			return "CONTRACTS"
		"show_me":
			return "ADVICE"
	return tool.to_upper()


static func _line(parent: Node, look: StringName) -> Label:
	var label: Label = Ui.label(parent, "", look, false)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
