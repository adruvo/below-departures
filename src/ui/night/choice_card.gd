class_name ChoiceCard
extends Button
## One of three things to choose from: a big button with its own content.

const BOX: Vector2 = Vector2(420.0, 470.0)

var body: VBoxContainer


static func create(parent: Control) -> ChoiceCard:
	var card: ChoiceCard = ChoiceCard.new()
	card.custom_minimum_size = BOX
	parent.add_child(card)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	card.body = Ui.column(margin, 12)
	card.pivot_offset = BOX * 0.5
	card.mouse_entered.connect(card._lift.bind(true))
	card.mouse_exited.connect(card._lift.bind(false))
	card.focus_entered.connect(card._lift.bind(true))
	card.focus_exited.connect(card._lift.bind(false))
	return card


func _lift(up: bool) -> void:
	if Juice.reduced_motion:
		return
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * (1.03 if up else 1.0), 0.12)
