class_name AirportSelect
extends Control
## All airports of the career with their medals. Finished ones stay playable.

const CARD: Vector2 = Vector2(560.0, 330.0)
const COLUMNS: int = 2


func _ready() -> void:
	name = "AirportSelect"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page: VBoxContainer = Ui.column(Ui.panel(center, &"PanelContainer"), 20)
	Ui.label(page, "SELECT_TITLE", &"HeaderLabel")
	var cards: GridContainer = GridContainer.new()
	cards.columns = COLUMNS
	for gap: StringName in [&"h_separation", &"v_separation"]:
		cards.add_theme_constant_override(gap, 20)
	page.add_child(cards)
	for id: String in GameConfig.AIRPORTS:
		_add_card(cards, id)
	var foot: HBoxContainer = Ui.row(page)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(foot, "COMMON_BACK", &"SmallButton", _close)
	var first: Button = cards.get_child(0)
	UiOverlay.focus(first)
	Juice.fade_in(self, 0.16)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		_close()


func _add_card(parent: Control, id: String) -> void:
	var card: ChoiceCard = ChoiceCard.create(parent)
	card.custom_minimum_size = CARD
	var is_open: bool = SaveProfile.is_open(Save.data, id)
	card.disabled = not is_open
	card.pressed.connect(_play.bind(id))
	Ui.label(card.body, "AIRPORT_" + id.to_upper(), &"PanelTitle")
	Ui.paragraph(card.body, "AIRPORT_%s_TEXT" % id.to_upper(), &"DimLabel", CARD.x - 60.0)
	if not is_open:
		Ui.paragraph(card.body, "SELECT_LOCKED", &"AccentLabel", CARD.x - 60.0)
		return
	var day: Dictionary = {"day": SaveProfile.day(Save.data, id)}
	Ui.label(card.body, tr("SELECT_DAY").format(day), &"BodyLabel", false)
	var medals: PackedInt32Array = SaveProfile.medals(Save.data, id)
	var row: HBoxContainer = Ui.row(card.body, 8)
	for index: int in medals.size():
		var picture: TextureRect = Ui.picture(row, Ui.icon("medal"), 36.0)
		picture.modulate = Color(ReportScreen.MEDAL_COLORS[medals[index]])
		Ui.label(row, ReportScreen.MEDALS[index], &"DimLabel")


func _play(id: String) -> void:
	SaveProfile.open_airport(Save.data, id)
	SceneRouter.go_to_game()


func _close() -> void:
	UiOverlay.close(self)
