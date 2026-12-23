class_name ChoiceCard
extends Button
## One of several things to choose from: a big button with its own content, which it grows with.

const BOX: Vector2 = Vector2(420.0, 470.0)
const PADDING: int = 26

var body: VBoxContainer
var _box: Vector2 = BOX
var _margin: MarginContainer


## `box` is the least size of the card, `padding` the room around its content.
static func create(parent: Control, box: Vector2 = BOX, padding: int = PADDING) -> ChoiceCard:
	var card: ChoiceCard = ChoiceCard.new()
	card._box = box
	card.custom_minimum_size = box
	parent.add_child(card)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, padding)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	card.body = Ui.column(margin, 12)
	card._margin = margin
	margin.minimum_size_changed.connect(card._grow)
	card.resized.connect(card._center)
	card.mouse_entered.connect(card._lift.bind(true))
	card.mouse_exited.connect(card._lift.bind(false))
	card.focus_entered.connect(card._lift.bind(true))
	card.focus_exited.connect(card._lift.bind(false))
	return card


func _grow() -> void:
	custom_minimum_size = _box.max(_margin.get_combined_minimum_size())


func _center() -> void:
	pivot_offset = size * 0.5


func _lift(up: bool) -> void:
	if Juice.reduced_motion:
		return
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * (1.03 if up else 1.0), 0.12)
