class_name AirportSelect
extends Control
## All airports of the career with their medals. Finished ones stay playable.

const CARD: Vector2 = Vector2(424.0, 432.0)
const PICTURE_HEIGHT: float = 150.0
## A locked airport is a promise, not a secret: its picture is there, in the dark.
const LOCKED: Color = Color(0.42, 0.45, 0.55)
const TITLE_SIZE: int = 30
const COLUMNS: int = 4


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
	_add_picture(card.body, id).modulate = Color.WHITE if is_open else LOCKED
	var title: Label = Ui.label(card.body, "AIRPORT_" + id.to_upper(), &"PanelTitle")
	title.add_theme_font_size_override("font_size", TITLE_SIZE)
	Ui.paragraph(card.body, "AIRPORT_%s_TEXT" % id.to_upper(), &"DimLabel", CARD.x - 60.0)
	if not is_open:
		var is_here: bool = Edition.airports().has(id)
		Ui.label(card.body, "SELECT_LOCKED" if is_here else "SELECT_FULL_GAME", &"DimLabel")
		return
	var day: Dictionary = {"day": SaveProfile.day(Save.data, id)}
	var foot: HBoxContainer = Ui.row(card.body)
	var past: Label = Ui.label(foot, tr("SELECT_DAY").format(day), &"DimLabel", false)
	past.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if SaveProfile.has_star(Save.data, id):
		Ui.picture(foot, Ui.icon("star"), 40.0).modulate = Palette.ACCENT
	MedalRows.add_earned(foot, SaveProfile.medals(Save.data, id))


func _add_picture(parent: Control, id: String) -> TextureRect:
	var texture: Texture2D = load("res://assets/textures/airports/%s.png" % id)
	var picture: TextureRect = Ui.picture(parent, texture, PICTURE_HEIGHT)
	picture.size_flags_horizontal = Control.SIZE_FILL
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return picture


func _play(id: String) -> void:
	Session.play_career()
	SaveProfile.open_airport(Save.data, id)
	SceneRouter.go_to_game()


func _close() -> void:
	UiOverlay.close(self)
