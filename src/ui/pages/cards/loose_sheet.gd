class_name LooseSheet
extends PanelContainer
## A sheet that lies loose on the table, a little askew. It straightens under the hand.

const STRAIGHTEN: float = 0.12
const SHARE: float = 0.25

## Degrees.
var tilt: float = 0.0:
	set(value):
		tilt = value
		rotation_degrees = value
var is_lifted: bool = false

## Its sheet, without margins, so that a head reaches the edges.
var page: VBoxContainer


func _init() -> void:
	theme_type_variation = &"LooseSheet"
	page = Ui.column(self, 0)
	mouse_entered.connect(lift.bind(true))
	mouse_exited.connect(lift.bind(false))
	resized.connect(func() -> void: pivot_offset = size * 0.5)


## A part of the sheet with room at its sides.
func block(gap: int = 10, top: int = 14, bottom: int = 0) -> VBoxContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_bottom", bottom)
	page.add_child(margin)
	return Ui.column(margin, gap)


## The control that is pressed lifts the sheet, too.
func lift_with(button: Control) -> void:
	button.focus_entered.connect(lift.bind(true))
	button.focus_exited.connect(lift.bind(false))


func lift(is_up: bool) -> void:
	if is_up == is_lifted or tilt == 0.0:
		return
	is_lifted = is_up
	var wanted: float = tilt * SHARE if is_up else tilt
	if Juice.reduced_motion:
		return
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "rotation_degrees", wanted, STRAIGHTEN)
