class_name GoalMoment
extends Control
## The moment after the goal: the world celebrates, the pages wait. Any key goes on.

signal done

const SECONDS: float = 6.0
## Nobody skips it with the key that they were pressing anyway.
const FIRST_KEY: float = 0.8
const BAND: float = 190.0

var _airport: Airport
var _words: String
var _passed: float = 0.0


static func create(airport: Airport, words: String = "GOAL_SMALL") -> GoalMoment:
	var moment: GoalMoment = GoalMoment.new()
	moment.name = "GoalMoment"
	moment._airport = airport
	moment._words = words
	return moment


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var band: ColorRect = ColorRect.new()
	band.color = Color(Palette.BACKGROUND_DEEP, 0.78)
	add_child(band)
	band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_top = -BAND * 1.6
	band.offset_bottom = -BAND * 0.6
	var words: VBoxContainer = Ui.column(band, 0)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	for line: Label in [
		Ui.label(words, "AIRPORT_" + _airport.id.to_upper(), &"TitleLabel"),
		Ui.label(words, _words, &"AccentLabel"),
	]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Juice.fade_in(self, 0.3)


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


func _finish() -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	done.emit()
