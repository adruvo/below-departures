class_name WorksScreen
extends NightScreen
## What money builds for good: extensions, one-off machines, landmarks and the colours of the
## house. Opened by the player, not by the end of a day.

## Something new stands, or the house has other colours.
signal built

const COLUMNS: int = 4
const CARD: Vector2 = Vector2(404.0, 348.0)
const PICTURE_HEIGHT: float = 124.0
const TITLE_SIZE: int = 28
const SWATCH: int = 32

var _airport: Airport
var _look: AirportLook
## Where the focus goes after the page was drawn again.
var _last: String = ""


static func create(airport: Airport) -> WorksScreen:
	var screen: WorksScreen = WorksScreen.new()
	screen.name = "WorksScreen"
	screen._airport = airport
	screen._look = AirportLook.of(airport.id)
	return screen


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		finish()


func _build() -> void:
	var money: Dictionary = {"money": Ui.money(_money())}
	_title("WORKS_TITLE", tr("WORKS_SMALL").format(money))
	Ui.label(_page, "WORKS_TEXT" if not _airport.is_day() else "WORKS_DAY", &"DimLabel")
	var cards: GridContainer = GridContainer.new()
	cards.columns = COLUMNS
	for gap: StringName in [&"h_separation", &"v_separation"]:
		cards.add_theme_constant_override(gap, 18)
	_page.add_child(cards)
	var focus: Control = null
	for work: Dictionary in WorkCatalog.of(_airport):
		if WorkCatalog.is_livery(work):
			continue
		var card: ChoiceCard = _add_card(cards, work)
		if focus == null or work["id"] == _last:
			focus = card
	_add_colors()
	var foot: HBoxContainer = Ui.row(_page)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(foot, "COMMON_BACK", &"SmallButton", finish)
	if focus != null:
		UiOverlay.focus(focus)


func _add_card(parent: Control, work: Dictionary) -> ChoiceCard:
	var id: String = work["id"]
	var card: ChoiceCard = ChoiceCard.create(parent)
	card.custom_minimum_size = CARD
	card.pivot_offset = CARD * 0.5
	card.set_meta(&"work", id)
	card.pressed.connect(_ask.bind(work))
	var picture: TextureRect = Ui.picture(card.body, WorkCatalog.picture(work), PICTURE_HEIGHT)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var title: Label = Ui.label(card.body, WorkCatalog.title(id), &"PanelTitle")
	title.add_theme_font_size_override("font_size", TITLE_SIZE)
	var text: Label = Ui.paragraph(
		card.body, WorkCatalog.explanation(id), &"DimLabel", CARD.x - 52.0
	)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var foot: HBoxContainer = Ui.row(card.body, 10)
	if _airport.sim.has_work(id):
		Ui.picture(foot, Ui.icon("check"), 28.0).modulate = Palette.positive()
		Ui.label(foot, "WORKS_BUILT", &"BodyLabel")
		return card
	var airline: String = WorkCatalog.waiting_airline(_airport, id)
	var note: Label = Ui.label(foot, "", &"TinyLabel", false)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if work.has("after") and not _airport.sim.has_work(str(work["after"])):
		note.text = tr("WORKS_AFTER").format({"work": tr(WorkCatalog.title(str(work["after"])))})
	elif not airline.is_empty():
		note.text = tr("WORKS_AIRLINE").format({"airline": airline})
	_add_price(foot, Fields.whole(work, "cost"))
	return card


func _add_price(parent: Control, cost: int) -> void:
	var price: Label = Ui.label(parent, Ui.money(cost), &"PlateLabel", false)
	if cost > _money():
		price.add_theme_color_override("font_color", Palette.TEXT_DIM)


## The colours of the house: the bare ones and those that can be painted.
func _add_colors() -> void:
	var row: HBoxContainer = Ui.row(_page, 14)
	Ui.label(row, "WORKS_COLORS", &"BodyLabel")
	var now: int = Fields.whole(_airport.sim.books(), "livery")
	var bare: Button = _color_button(row, tr("WORKS_BARE"), AirportLook.BARE)
	bare.set_pressed_no_signal(now == 0)
	bare.pressed.connect(_paint.bind(0))
	for work: Dictionary in WorkCatalog.of(_airport):
		if not WorkCatalog.is_livery(work):
			continue
		var id: String = work["id"]
		var livery: int = Fields.whole(Fields.group(work, "gives"), "livery")
		var is_paid: bool = _airport.sim.has_work(id)
		var text: String = tr(WorkCatalog.title(id))
		if not is_paid:
			text += "  " + Ui.money(Fields.whole(work, "cost"))
		var button: Button = _color_button(row, text, _look.livery(livery))
		button.set_meta(&"work", id)
		button.set_pressed_no_signal(now == livery + 1)
		button.pressed.connect(_paint.bind(livery + 1) if is_paid else _ask.bind(work))


func _color_button(parent: Control, text: String, color: Color) -> Button:
	var button: Button = Ui.button(parent, text, &"ChipButton")
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.toggle_mode = true
	var patch: Image = Image.create_empty(SWATCH, SWATCH, false, Image.FORMAT_RGB8)
	patch.fill(color)
	button.icon = ImageTexture.create_from_image(patch)
	return button


func _money() -> int:
	return Fields.whole(_airport.sim.books(), "money")


func _ask(work: Dictionary) -> void:
	var id: String = work["id"]
	_last = id
	var problem: String = _airport.sim.check({"do": "build", "work": id})
	if _airport.sim.has_work(id) or not problem.is_empty():
		Audio.play_ui(&"ui_error")
		if not _airport.sim.has_work(id):
			Events.toast_requested.emit("ERROR_" + problem.to_upper())
		_draw_again()
		return
	var cost: Dictionary = {"cost": Ui.money(Fields.whole(work, "cost"))}
	var dialog: ConfirmDialog = ConfirmDialog.create(
		WorkCatalog.title(id), tr("WORKS_ASK").format(cost), "WORKS_BUILD"
	)
	UiOverlay.open(self, dialog, get_parent())
	dialog.finished.connect(
		func(confirmed: bool) -> void:
			if confirmed:
				_order({"do": "build", "work": id})
			else:
				_draw_again()
	)


func _paint(livery: int) -> void:
	_order({"do": "paint", "livery": livery})


func _order(command: Dictionary) -> void:
	var problem: String = _airport.order(command)
	if problem.is_empty():
		Audio.play_sfx(&"stamp")
		built.emit()
		if not WorkCatalog.waiting_airline(_airport, str(command.get("work", ""))).is_empty():
			Events.toast_requested.emit("WORKS_CALLED")
	else:
		Events.toast_requested.emit("ERROR_" + problem.to_upper())
	_draw_again()


func _draw_again() -> void:
	Ui.clear(_page)
	_build()
