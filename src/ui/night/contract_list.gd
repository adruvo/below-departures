class_name ContractList
extends NightScreen
## The contracts that were signed so far and how the last day went.

const WIDTH: float = 860.0

var _airport: Airport


static func create(airport: Airport) -> ContractList:
	var screen: ContractList = ContractList.new()
	screen.name = "ContractList"
	screen._airport = airport
	return screen


func _build() -> void:
	var goal: Dictionary = {"goal": Fields.whole(_airport.map, "goal")}
	_title("SIGNED_TITLE", tr("SIGNED_SMALL").format(goal))
	for signed: Dictionary in Fields.list(_airport.sim.books(), "signed"):
		var id: String = signed["contract"]
		var contract: Dictionary = _airport.contract(id)
		var row: HBoxContainer = Ui.row(_page, 16)
		row.custom_minimum_size.x = WIDTH
		var met: bool = Fields.flag(signed, "met")
		Ui.picture(row, Ui.icon("check" if met else "cross"), 30.0).modulate = (
			Palette.positive() if met else Palette.TEXT_DIM
		)
		var title: Label = Ui.label(row, ContractText.title(id), &"BodyLabel")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for code: String in Fields.list(contract, "flights"):
			row.add_child(FlightPlate.create(_airport, _airport.flight_index(code)))
		var target: Dictionary = {"percent": Fields.whole(contract, "target")}
		Ui.label(row, tr("CONTRACTS_TARGET").format(target), &"DimLabel", false)
	_add_growth()
	_way_on("COMMON_BACK")


## An airport that reached its goal long ago can stay open for good, too.
func _add_growth() -> void:
	var books: Dictionary = _airport.sim.books()
	if _airport.sim.check({"do": "stay_open"}).is_empty():
		Ui.paragraph(_page, "ENDLESS_TEXT", &"DimLabel", WIDTH)
		Ui.button(_page, "ENDLESS_BEGIN", &"SmallButton", _stay_open)
	elif Fields.flag(books, "endless"):
		var growth: Dictionary = {
			"growth": Fields.whole(books, "growth"), "record": Fields.whole(books, "record")
		}
		Ui.label(_page, tr("ENDLESS_NOW").format(growth), &"BodyLabel", false)


func _stay_open() -> void:
	_airport.order({"do": "stay_open"})
	Audio.play_sfx(&"stamp")
	finish()
