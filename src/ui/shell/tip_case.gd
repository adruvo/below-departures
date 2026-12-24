class_name TipCase
extends PanelContainer
## Says what a tile or a chip is for while the pointer rests on it: name, key, how many bags a
## minute it takes, what it does. It stands over what it speaks about and never on it.

const WIDTH: float = 420.0
const GAP: float = 14.0
## The pointer has to rest this long, so that nothing flickers on the way along the bar.
const REST_SECONDS: float = 0.25

var _title: Label
var _rate: Label
var _text: Label
var _head: HBoxContainer
var _key: KeyMark
var _about: Control
var _rested: float = 0.0


func _init() -> void:
	theme_type_variation = &"CaseTip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words: VBoxContainer = Ui.column(self, 2)
	_head = Ui.row(words, 12)
	_title = Ui.label(_head, "", &"CaseStrong")
	_rate = Ui.label(words, "", &"CaseMoney", false)
	_text = Ui.paragraph(words, "", &"CaseSmall", WIDTH)
	visible = false
	set_process(false)


func show_part(tile: ToolTile) -> void:
	if tile == null:
		_begin(null)
		return
	_title.text = tile.part.title()
	_show_rate(tile.part.rate)
	_show_text(tile.part.explanation())
	_show_key(&"")
	_begin(tile)


func show_chip(chip: Button, title: String, action: StringName) -> void:
	_title.text = title
	_show_rate("")
	_show_text("")
	_show_key(action)
	_begin(chip)


func _show_rate(rate: String) -> void:
	_rate.text = rate
	_rate.visible = not rate.is_empty()


func _show_text(text: String) -> void:
	_text.text = text
	_text.visible = not text.is_empty()


func _show_key(action: StringName) -> void:
	if _key != null:
		_key.queue_free()
		_key = null
	if not action.is_empty() and InputGlyphs.action_event(action, InputHints.device) != null:
		_key = KeyMark.create(action, false, 26.0)
		_head.add_child(_key)


func _begin(about: Control) -> void:
	_about = about
	_rested = 0.0
	visible = false
	set_process(about != null)


func _process(delta: float) -> void:
	if not is_instance_valid(_about) or not _about.is_visible_in_tree():
		_begin(null)
		return
	_rested += delta
	if visible or _rested < REST_SECONDS:
		return
	reset_size()
	var from: Rect2 = _about.get_global_rect()
	var view: Vector2 = get_viewport_rect().size
	var left: float = from.get_center().x - size.x * 0.5
	left = clampf(left, Tokens.EDGE, maxf(view.x - size.x - Tokens.EDGE, Tokens.EDGE))
	global_position = Vector2(left, maxf(from.position.y - size.y - GAP, Tokens.EDGE))
	visible = true
