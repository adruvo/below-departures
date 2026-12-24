class_name LandSale
extends RefCounted
## Asks before a piece of land is bought.


static func ask(
	parcel: int, airport: Airport, blocked: Control, layer: Node, on_bought: Callable
) -> void:
	var definition: Dictionary = Fields.list(airport.map, "parcels")[parcel]
	var cost: Dictionary = {"cost": Ui.money(Fields.whole(definition, "cost"))}
	var text: String = TranslationServer.translate("LAND_TEXT").format(cost)
	var dialog: ConfirmDialog = ConfirmDialog.create("LAND_TITLE", text, "LAND_BUY")
	UiOverlay.open(blocked, dialog, layer)
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure and _buy(airport, parcel):
				on_bought.call()
	)


static func _buy(airport: Airport, parcel: int) -> bool:
	var problem: String = airport.order({"do": "buy_parcel", "parcel": parcel})
	if problem.is_empty():
		Audio.play_sfx(&"stamp")
	else:
		Audio.play_ui(&"ui_error")
		Events.toast_requested.emit("ERROR_" + problem.to_upper())
	return problem.is_empty()
