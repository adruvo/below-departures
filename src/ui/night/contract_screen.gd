class_name ContractScreen
extends NightScreen
## One new contract a night, out of three.

signal signed(contract: String)

var _airport: Airport


static func create(airport: Airport) -> ContractScreen:
	var screen: ContractScreen = ContractScreen.new()
	screen.name = "ContractScreen"
	screen._airport = airport
	return screen


func _build() -> void:
	_title("CONTRACTS_TITLE", "CONTRACTS_SMALL")
	var offers: Array = Fields.list(_airport.sim.books(), "offers")
	if offers.size() > 1:
		Ui.label(_page, "CONTRACTS_TEXT", &"DimLabel")
	var row: HBoxContainer = Ui.row(_page, 24)
	var first: ChoiceCard = null
	for id: String in offers:
		var card: ChoiceCard = _add_card(row, id)
		if first == null:
			first = card
	var foot: HBoxContainer = Ui.row(_page)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(foot, "CONTRACTS_SKIP", &"SmallButton", finish)
	if first != null:
		UiOverlay.focus(first)


func _add_card(parent: Control, id: String) -> ChoiceCard:
	var contract: Dictionary = _airport.contract(id)
	var card: ChoiceCard = ChoiceCard.create(parent)
	card.set_meta(&"contract", id)
	card.pressed.connect(_sign.bind(id))
	var airline: Dictionary = _airport.airlines[contract["airline"]]
	var name_label: Label = Ui.label(card.body, str(airline["name"]), &"SectionLabel", false)
	name_label.add_theme_color_override("font_color", Color(str(airline["color"])).lightened(0.2))
	Ui.paragraph(card.body, ContractText.title(id), &"PanelTitle", 360.0)
	Ui.paragraph(card.body, ContractText.story(id), &"DimLabel", 360.0).size_flags_vertical = (
		Control.SIZE_EXPAND_FILL
	)
	for code: String in Fields.list(contract, "flights"):
		_add_flight(card.body, _airport.flight_index(code))
	for need: String in ContractText.needs(_airport, contract):
		var line: HBoxContainer = Ui.row(card.body, 8)
		Ui.picture(line, Ui.icon("warning"), 26.0)
		Ui.paragraph(line, need, &"TinyLabel", 320.0)
	card.body.add_child(HSeparator.new())
	var terms: HBoxContainer = Ui.row(card.body, 10)
	var target: String = tr("CONTRACTS_TARGET").format(
		{"percent": Fields.whole(contract, "target")}
	)
	Ui.label(terms, target, &"BodyLabel", false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for stamp: int in Fields.whole(contract, "stamps"):
		Ui.picture(terms, Ui.icon("stamp"), 34.0)
	Ui.label(terms, "+" + Ui.money(Fields.whole(contract, "reward")), &"PlateLabel", false)
	return card


func _add_flight(parent: Control, flight: int) -> void:
	var definition: Dictionary = _airport.flight_defs[flight]
	var row: HBoxContainer = Ui.row(parent, 10)
	row.add_child(FlightPlate.create(_airport, flight))
	var texts: VBoxContainer = Ui.column(row, -4)
	Ui.label(texts, str(definition["to"]), &"BodyLabel", false)
	var times: String = (
		tr("CONTRACTS_FLIGHT")
		. format(
			{
				"bags": Fields.whole(definition, "bags"),
				"hall": _airport.hall_name(Fields.whole(definition, "source")),
				"open": _airport.clock_text(Fields.number(definition, "open")),
				"close": _airport.clock_text(Fields.number(definition, "close")),
			}
		)
	)
	Ui.label(texts, times, &"TinyLabel", false)


func _sign(id: String) -> void:
	if _airport.order({"do": "sign_contract", "contract": id}).is_empty():
		Audio.play_sfx(&"stamp")
		signed.emit(id)
		finish()
