class_name RadialMenu
extends Control
## All tools in a ring, for the pad: push the stick towards one, press to take it.

signal chosen(id: String)
signal closed

const RADIUS: float = 285.0
const HOLE: float = 150.0
const PICTURE: float = 84.0
const STICK_MIN: float = 0.45

## Each one {id, picture, title}.
var _items: Array[Dictionary] = []
var _current: int = 0
var _title: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_title = Ui.label(self, "", &"PanelTitle")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.grow_vertical = Control.GROW_DIRECTION_BOTH
	_title.custom_minimum_size = Vector2(HOLE * 1.75, 0.0)


func open(items: Array[Dictionary]) -> void:
	_items = items
	_current = mini(_current, items.size() - 1)
	visible = true
	_highlight(_current)
	Juice.fade_in(self, 0.1)


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		_aim(motion.position - size * 0.5, HOLE * 0.4)
	elif event is InputEventJoypadMotion:
		var pad: int = event.device
		var stick: Vector2 = Vector2(
			Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y)
		)
		_aim(stick, STICK_MIN)
	elif event.is_action_pressed(&"build") or event.is_action_pressed(&"ui_accept"):
		var id: String = _items[_current]["id"]
		close()
		chosen.emit(id)
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
		var step: int = 1 if event.is_action_pressed(&"ui_right") else -1
		_highlight(posmod(_current + step, _items.size()))
	elif (
		event.is_action_pressed(&"cancel_tool")
		or event.is_action_pressed(&"build_menu")
		or event.is_action_pressed(&"ui_cancel")
	):
		close()
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.BACKGROUND_DEEP, 0.45))
	draw_circle(middle, RADIUS + 88.0, Color(Palette.BACKGROUND_DEEP, 0.92), true, -1.0, true)
	draw_circle(middle, HOLE, Palette.SURFACE, true, -1.0, true)
	var share: float = TAU / _items.size()
	for index: int in _items.size():
		var angle: float = -PI * 0.5 + index * share
		var at: Vector2 = middle + Vector2.from_angle(angle) * RADIUS
		if index == _current:
			draw_arc(
				middle,
				RADIUS,
				angle - share * 0.47,
				angle + share * 0.47,
				24,
				Palette.ACCENT,
				130.0,
				true
			)
		var picture: Texture2D = _items[index]["picture"]
		var box: Vector2 = Vector2(PICTURE, PICTURE) * (1.16 if index == _current else 1.0)
		var tint: Color = Color.WHITE
		if index == _current and Fields.flag(_items[index], "line"):
			tint = Palette.ACCENT_TEXT
		draw_texture_rect(picture, Rect2(at - box * 0.5, box), false, tint)


func _aim(way: Vector2, least: float) -> void:
	if way.length() < least:
		return
	var share: float = TAU / _items.size()
	_highlight(posmod(roundi((way.angle() + PI * 0.5) / share), _items.size()))


func _highlight(index: int) -> void:
	if index != _current:
		Audio.play_ui(&"ui_hover")
	_current = index
	_title.text = str(_items[index]["title"])
	queue_redraw()
