class_name GoalMoment
extends Control
## The moment after the goal: the world celebrates, the pages wait. The name of the airport falls
## into place on a board of flaps. Any key goes on.

signal done

const SECONDS: float = 6.0
## Nobody skips it with the key that they were pressing anyway.
const FIRST_KEY: float = 0.8
const LETTERS: float = 78.0
const LOW: float = 0.8
const SHARE: float = 0.86

var _title: String
var _words: String
var _passed: float = 0.0
var _plate: PanelContainer


static func create(airport_id: String, words: String = "GOAL_SMALL") -> GoalMoment:
	var moment: GoalMoment = GoalMoment.new()
	moment.name = "GoalMoment"
	moment._title = "AIRPORT_" + airport_id.to_upper()
	moment._words = words
	return moment


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_plate = Ui.panel(self, &"CasePanel")
	var lines: VBoxContainer = Ui.column(_plate, 10)
	var title: String = tr(_title)
	var most: float = size.x * SHARE
	var height: float = LETTERS
	if FlapText.width_of(title.length(), height) > most:
		height = floorf(most / (title.length() * FlapText.SHAPE)) - FlapText.GAP
	var flaps: FlapText = FlapText.create(title.length(), height)
	lines.add_child(flaps)
	flaps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var words: Label = Ui.label(lines, _words, &"CaseTitle")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_color_override("font_color", Tokens.GO)
	_plate.resized.connect(_fit)
	resized.connect(_fit)
	_fit()
	Juice.fade_in(self, 0.3)
	flaps.show_text(title)


func _process(delta: float) -> void:
	_passed += delta
	if _passed >= SECONDS:
		_finish()


func _input(event: InputEvent) -> void:
	var is_press: bool = (
		event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	)
	if is_press and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _passed > FIRST_KEY:
			_finish()


func _fit() -> void:
	_plate.position = ((size - _plate.size) * Vector2(0.5, LOW)).round()


func _finish() -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	done.emit()
