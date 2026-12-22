class_name HintCard
extends PanelContainer
## One sentence for a new player, on a yellow sign. An arrow of light leads to the control or
## the field it is about.

signal dismissed

const WIDTH: float = 620.0
## A hint that waits for nothing leaves on its own after this.
const LIFETIME: float = 14.0

var _text: Label
var _keys: HintBar
var _done: Button
var _pointing_at: Control
var _age: float = 0.0
var _waits: bool = false


func _init() -> void:
	theme_type_variation = &"SignPanel"
	var row: HBoxContainer = Ui.row(self, 18)
	_text = Ui.paragraph(row, "", &"SignLabel", WIDTH)
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_keys = HintBar.new()
	row.add_child(_keys)
	_done = Ui.button(row, "HINT_GOT_IT", &"ChipButton", func() -> void: dismissed.emit())
	_done.focus_mode = Control.FOCUS_NONE
	visible = false


## `text` is a translation key. A hint that waits for something to happen has no button.
func show_hint(text: String, target: Control = null, waits: bool = true) -> void:
	_text.text = text
	_waits = waits
	_done.visible = not waits
	_pointing_at = target
	_age = 0.0
	visible = true
	Juice.fade_in(self, 0.2)
	Audio.play_ui(&"hint")


func hide_hint() -> void:
	visible = false
	_let_go()


func point_at(target: Control) -> void:
	if target != _pointing_at:
		_let_go()
		_pointing_at = target


func done_button() -> Button:
	return _done


func current() -> String:
	return _text.text if visible else ""


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if not _waits and _age > LIFETIME:
		dismissed.emit()
		return
	if not is_instance_valid(_pointing_at):
		return
	var beat: float = 0.5 + 0.5 * sin(_age * 6.0)
	if Juice.reduced_motion:
		beat = 1.0
	_pointing_at.self_modulate = Color.WHITE.lerp(Color(2.4, 1.9, 0.7), beat)


func _let_go() -> void:
	if is_instance_valid(_pointing_at):
		_pointing_at.self_modulate = Color.WHITE
	_pointing_at = null
