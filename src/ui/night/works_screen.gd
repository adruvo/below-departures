class_name WorksScreen
extends NightScreen
## What money builds for good: extensions, one-off machines, landmarks and the colours of the
## house. Opened by the player, not by the end of a day.

## Something new stands, or the house has other colours.
signal built

const CARD: Vector2 = Vector2(344.0, 500.0)
const PICTURE_HEIGHT: float = 170.0
## The others lie in a list beside works that exclude each other.
const LINE: Vector2 = Vector2(700.0, 108.0)
const LINE_PADDING: int = 14
const LINE_PICTURE: Vector2 = Vector2(112.0, 84.0)
const TITLE_SIZE: int = 28
const LINE_TITLE_SIZE: int = 24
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


func _build() -> void:
	var money: Dictionary = {"money": Amounts.money(_money())}
	_title("WORKS_TITLE", tr("WORKS_SMALL").format(money))
	var rivals: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for work: Dictionary in WorkCatalog.of(_airport):
		if WorkCatalog.is_livery(work) or not WorkCatalog.is_next_stage(_airport, work):
			continue
		# The first question gets the big cards, any other one stands in the list.
		var is_first: bool = rivals.is_empty() or work.get("choice") == rivals[0]["choice"]
		(rivals if work.has("choice") and is_first else others).append(work)
	if _airport.is_day():
		Ui.label(_page, "WORKS_DAY", &"DimLabel")
	else:
		Ui.label(_page, _choice_text(rivals), &"BodyLabel")
	var places: HBoxContainer = Ui.row(_page, 18)
	var focus: Control = _add_cards(places, rivals)
	var other: Control = (
		_add_cards(places, others) if rivals.is_empty() else _add_lines(places, others)
	)
	if focus == null or (other != null and other.get_meta(&"work") == _last):
		focus = other
	var foot: HBoxContainer = Ui.row(_page, 14)
	_add_colors(foot)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	Ui.button(foot, "COMMON_BACK", &"SmallButton", finish)
	if focus != null:
		UiOverlay.focus(focus)


## Why money buys only one of them, or how to get another. What money can do where nothing competes.
func _choice_text(rivals: Array[Dictionary]) -> String:
	if rivals.is_empty():
		return "WORKS_TEXT"
	for work: Dictionary in rivals:
		var stamps: int = _airport.sim.stamps_for(str(work["id"]))
		if stamps > 0:
			return tr("WORKS_CHOSEN").format({"stamps": stamps})
	return "WORKS_CHOICE_" + str(rivals[0]["choice"]).to_upper()


## Cards side by side. Returns the one that was used last, or the first.
func _add_cards(parent: Control, works: Array[Dictionary]) -> ChoiceCard:
	var focus: ChoiceCard = null
	for work: Dictionary in works:
		var card: ChoiceCard = _add_card(parent, work)
		if focus == null or work["id"] == _last:
			focus = card
	return focus


## The same as a list, for works that are not a question today.
func _add_lines(parent: Control, works: Array[Dictionary]) -> ChoiceCard:
	var list: VBoxContainer = Ui.column(parent, 10)
	var focus: ChoiceCard = null
	for work: Dictionary in works:
		var line: ChoiceCard = _add_line(list, work)
		if focus == null or work["id"] == _last:
			focus = line
	return focus


func _add_line(parent: Control, work: Dictionary) -> ChoiceCard:
	var id: String = work["id"]
	var line: ChoiceCard = _new_card(parent, work, LINE, LINE_PADDING)
	var row: HBoxContainer = Ui.row(line.body, 16)
	var picture: TextureRect = Ui.picture(row, WorkCatalog.picture(work), LINE_PICTURE.y)
	picture.custom_minimum_size.x = LINE_PICTURE.x
	var words: VBoxContainer = Ui.column(row, 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = Ui.label(words, WorkCatalog.title(id), &"PanelTitle")
	title.add_theme_font_size_override("font_size", LINE_TITLE_SIZE)
	var width: float = LINE.x - LINE_PICTURE.x - 190.0
	var text: String = tr(WorkCatalog.explanation(id)) + _rivals_of(work)
	Ui.paragraph(words, text, &"DimLabel", width)
	_add_airline(words, id, width)
	_add_state(row, work)
	return line


## What is given away with this one.
func _rivals_of(work: Dictionary) -> String:
	var names: PackedStringArray = WorkCatalog.rivals(_airport, work)
	var id: String = work["id"]
	if names.is_empty() or _airport.sim.has_work(id) or _airport.sim.stamps_for(id) > 0:
		return ""
	return " " + tr("WORKS_OR").format({"others": ", ".join(names)})


func _new_card(
	parent: Control, work: Dictionary, box: Vector2, padding: int = ChoiceCard.PADDING
) -> ChoiceCard:
	var card: ChoiceCard = ChoiceCard.create(parent, box, padding)
	card.set_meta(&"work", work["id"])
	card.pressed.connect(_ask.bind(work))
	return card


func _add_card(parent: Control, work: Dictionary) -> ChoiceCard:
	var id: String = work["id"]
	var card: ChoiceCard = _new_card(parent, work, CARD)
	var picture: TextureRect = Ui.picture(card.body, WorkCatalog.picture(work), PICTURE_HEIGHT)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var title: Label = Ui.label(card.body, WorkCatalog.title(id), &"PanelTitle")
	title.add_theme_font_size_override("font_size", TITLE_SIZE)
	var text: Label = Ui.paragraph(
		card.body, WorkCatalog.explanation(id), &"DimLabel", CARD.x - 52.0
	)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_add_airline(card.body, id, CARD.x - 52.0)
	_add_state(Ui.row(card.body, 10), work)
	return card


## Who will ask for a contract once it stands.
func _add_airline(parent: Control, id: String, width: float) -> void:
	var airline: String = WorkCatalog.waiting_airline(_airport, id)
	if airline.is_empty() or _airport.sim.has_work(id):
		return
	var words: String = tr("WORKS_AIRLINE").format({"airline": airline})
	var note: Label = Ui.paragraph(parent, words, &"BodyLabel", width)
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


## The price, or that it stands.
func _add_state(parent: HBoxContainer, work: Dictionary) -> void:
	if _airport.sim.has_work(str(work["id"])):
		Ui.picture(parent, Ui.icon("check"), 28.0).modulate = Palette.positive()
		Ui.label(parent, "WORKS_BUILT", &"BodyLabel")
		return
	parent.alignment = BoxContainer.ALIGNMENT_END
	var cost: int = Fields.whole(work, "cost")
	var stamps: int = _airport.sim.stamps_for(str(work["id"]))
	if stamps > 0:
		Ui.label(parent, tr("WORKS_STAMPS").format({"stamps": stamps}), &"DimLabel")
	var price: Label = Ui.label(parent, Amounts.money(cost), &"PlateLabel", false)
	if cost > _money():
		price.add_theme_color_override("font_color", Palette.TEXT_DIM)


## The colours of the house: the bare ones and those that can be painted.
func _add_colors(row: HBoxContainer) -> void:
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
			text += "  " + Amounts.money(Fields.whole(work, "cost"))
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
		Audio.play(&"ui_error")
		if not _airport.sim.has_work(id):
			Events.toast_requested.emit("ERROR_" + problem.to_upper())
		_draw_again()
		return
	var cost: Dictionary = {"cost": Amounts.money(Fields.whole(work, "cost"))}
	var question: String = tr("WORKS_ASK").format(cost)
	var stamps: int = _airport.sim.stamps_for(id)
	var rivals: PackedStringArray = WorkCatalog.rivals(_airport, work)
	if stamps > 0:
		question += " " + tr("WORKS_ASK_STAMPS").format({"stamps": stamps})
	elif not rivals.is_empty():
		question += " " + tr("WORKS_ASK_CHOICE").format({"others": ", ".join(rivals)})
	var dialog: ConfirmDialog = ConfirmDialog.create(WorkCatalog.title(id), question, "WORKS_BUILD")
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
		Audio.play(&"stamp")
		built.emit()
		if not WorkCatalog.waiting_airline(_airport, str(command.get("work", ""))).is_empty():
			Events.toast_requested.emit("WORKS_CALLED")
	else:
		Events.toast_requested.emit("ERROR_" + problem.to_upper())
	_draw_again()


func _draw_again() -> void:
	Ui.clear(_page)
	_build()
