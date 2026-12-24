class_name PackingScreen
extends NightScreen
## Before the first morning at a new airport: money left at the last one buys up to two things
## that come along.

const KINDS: PackedStringArray = ["stamp", "land", "work"]
const PICTURE_SIZE: float = 150.0

var _airport: Airport
var _last: Airport


## `last` is the airport before this one. It pays.
static func create(airport: Airport, last: Airport) -> PackingScreen:
	var screen: PackingScreen = PackingScreen.new()
	screen.name = "PackingScreen"
	screen._airport = airport
	screen._last = last
	return screen


## Whether there is anything to choose: the airport is fresh and the last one can pay for a thing.
static func has_choice(airport: Airport, last: Airport) -> bool:
	for kind: String in KINDS:
		if _is_offered(airport, last, kind):
			return true
	return false


static func _is_offered(airport: Airport, last: Airport, kind: String) -> bool:
	return (
		airport.sim.check({"do": "take", "gift": kind}).is_empty()
		and last.sim.check({"do": "pack", "gift": kind}).is_empty()
	)


func _build() -> void:
	var books: Dictionary = _last.sim.books()
	var left: Dictionary = {
		"money": Amounts.money(Fields.whole(books, "money")),
		"airport": tr("AIRPORT_" + _last.id.to_upper()),
	}
	_title("PACKING_TITLE", tr("PACKING_SMALL").format(left))
	Ui.label(_page, "PACKING_TEXT", &"DimLabel")
	var row: HBoxContainer = Ui.row(_page, 24)
	var first: ChoiceCard = null
	for kind: String in KINDS:
		if kind == "work" and not _airport.map.has("head_start"):
			continue
		var card: ChoiceCard = _add_card(row, kind)
		if first == null and not card.disabled:
			first = card
	var way_on: Button = _way_on("PACKING_GO")
	if first != null:
		UiOverlay.focus(first)
	else:
		UiOverlay.focus(way_on)


func _add_card(parent: Control, kind: String) -> ChoiceCard:
	var card: ChoiceCard = ChoiceCard.create(parent)
	card.set_meta(&"gift", kind)
	card.pressed.connect(_take.bind(kind))
	var title: String = "PACKING_" + kind.to_upper()
	var texture: Texture2D = Ui.icon("stamp" if kind == "stamp" else "land")
	if kind == "work":
		var work: Dictionary = WorkCatalog.find(_airport, str(_airport.map["head_start"]))
		texture = WorkCatalog.picture(work)
		title = WorkCatalog.title(str(work["id"]))
	var picture: TextureRect = Ui.picture(card.body, texture, PICTURE_SIZE)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Ui.paragraph(card.body, title, &"PanelTitle", 360.0)
	var text: Label = Ui.paragraph(
		card.body, "PACKING_%s_TEXT" % kind.to_upper(), &"DimLabel", 360.0
	)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if kind == "work":
		_add_loss(card.body)
	var foot: HBoxContainer = Ui.row(card.body, 10)
	if Fields.list(_airport.sim.books(), "gifts").has(kind):
		card.disabled = true
		Ui.picture(foot, Ui.icon("check"), 30.0).modulate = Palette.positive()
		Ui.label(foot, "PACKING_TAKEN", &"BodyLabel")
		return card
	card.disabled = not _is_offered(_airport, _last, kind)
	var cost: int = Fields.whole(Fields.group(_last.map, "farewell"), kind)
	var price: Label = Ui.label(foot, Amounts.money(cost), &"PlateLabel", false)
	if card.disabled:
		price.add_theme_color_override("font_color", Palette.TEXT_DIM)
	return card


## What can never be built there once this one stands.
func _add_loss(parent: Control) -> void:
	var work: Dictionary = WorkCatalog.find(_airport, str(_airport.map["head_start"]))
	var rivals: PackedStringArray = WorkCatalog.rivals(_airport, work)
	if rivals.is_empty():
		return
	var words: String = tr("WORKS_ASK_CHOICE").format({"others": ", ".join(rivals)})
	var note: Label = Ui.paragraph(parent, words, &"BodyLabel", 360.0)
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _take(kind: String) -> void:
	if not _is_offered(_airport, _last, kind):
		return
	var problem: String = _last.order({"do": "pack", "gift": kind})
	problem += _airport.order({"do": "take", "gift": kind})
	assert(problem.is_empty(), problem)
	Audio.play(&"stamp")
	Ui.clear(_page)
	_build()
