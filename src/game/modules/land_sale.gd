class_name LandSale
extends RefCounted
## Asks before a piece of land is bought.


static func ask(parcel: int, airport: Airport, desk: PageDesk, on_bought: Callable) -> void:
	var definition: Dictionary = Fields.list(airport.map, "parcels")[parcel]
	var cost: Dictionary = {"cost": Amounts.money(Fields.whole(definition, "cost"))}
	var text: String = TranslationServer.translate("LAND_TEXT").format(cost)
	var gains: PackedStringArray = Land.openings(airport, parcel)
	if not gains.is_empty():
		text += "\n" + _tr("LAND_GAINS").format({"places": ", ".join(gains)})
	var dialog: ConfirmDialog = ConfirmDialog.create("LAND_TITLE", text, "LAND_BUY")
	desk.open(dialog)
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure and _buy(airport, parcel):
				on_bought.call()
	)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)


static func _buy(airport: Airport, parcel: int) -> bool:
	var problem: String = airport.order({"do": "buy_parcel", "parcel": parcel})
	if problem.is_empty():
		Audio.play(&"stamp")
	else:
		Audio.play(&"ui_error")
		Events.toast_requested.emit("ERROR_" + problem.to_upper())
	return problem.is_empty()
