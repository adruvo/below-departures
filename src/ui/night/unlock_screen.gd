class_name UnlockScreen
extends NightScreen
## A stamp buys one of three groups of parts.

signal unlocked

var _airport: Airport


static func create(airport: Airport) -> UnlockScreen:
	var screen: UnlockScreen = UnlockScreen.new()
	screen.name = "UnlockScreen"
	screen._airport = airport
	return screen


func _build() -> void:
	_title("UNLOCK_TITLE", "UNLOCK_SMALL")
	if _airport.sim.unlock_choices().size() > 1:
		Ui.label(_page, "UNLOCK_TEXT", &"DimLabel")
	var row: HBoxContainer = Ui.row(_page, 24)
	var groups: Array = Fields.list(_airport.map, "unlocks")
	var first: ChoiceCard = null
	for group: int in _airport.sim.unlock_choices():
		var sold: Dictionary = groups[group]
		var parts: Array = Fields.list(sold, "parts")
		var card: ChoiceCard = _add_card(row, group, parts)
		if first == null:
			first = card
	var foot: HBoxContainer = Ui.row(_page)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(foot, "UNLOCK_LATER", &"SmallButton", finish)
	if first != null:
		UiOverlay.focus(first)


func _add_card(parent: Control, group: int, parts: Array) -> ChoiceCard:
	var card: ChoiceCard = ChoiceCard.create(parent)
	card.set_meta(&"group", group)
	card.pressed.connect(_unlock.bind(group))
	var kind: String = parts[0]
	var picture: TextureRect = Ui.picture(card.body, PartCatalog.thumbnail(kind), 200.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Ui.paragraph(card.body, PartCatalog.title(kind), &"PanelTitle", 360.0)
	Ui.paragraph(card.body, PartCatalog.explanation(kind), &"DimLabel", 360.0)
	return card


func _unlock(group: int) -> void:
	if _airport.order({"do": "unlock", "group": group}).is_empty():
		Audio.play(&"stamp")
		unlocked.emit()
		finish()
