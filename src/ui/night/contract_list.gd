class_name ContractList
extends NightScreen
## The contracts that were signed so far and how the last day went.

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
		row.custom_minimum_size.x = 860.0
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
	_way_on("COMMON_BACK")
