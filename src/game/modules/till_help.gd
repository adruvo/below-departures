class_name TillHelp
extends RefCounted
## Nobody has to give up an airport because the till is empty.


static func offer(airport: Airport, blocked: Control, layer: Node, on_taken: Callable) -> void:
	var help: int = airport.sim.help_offered()
	var report: Dictionary = Fields.group(airport.sim.books(), "report")
	var is_working: bool = Fields.whole(report, "delivered") * 2 >= Fields.whole(report, "planned")
	if help == 0 or is_working:
		return
	var money: Dictionary = {"money": Amounts.money(help)}
	var text: String = TranslationServer.translate("HELP_TEXT").format(money)
	text += _worth_selling(airport)
	var dialog: ConfirmDialog = ConfirmDialog.create("HELP_TITLE", text, "HELP_TAKE", "HELP_LATER")
	UiOverlay.open(blocked, dialog, layer)
	dialog.finished.connect(
		func(is_taken: bool) -> void:
			if is_taken and airport.order({"do": "ask_for_help"}).is_empty():
				Audio.play(&"stamp")
				on_taken.call()
	)


## What stands in the hall may be worth more than the town can lend.
static func _worth_selling(airport: Airport) -> String:
	var best: Dictionary = PartCatalog.dearest(airport)
	if best.is_empty():
		return ""
	return "\n\n" + TranslationServer.translate("HELP_SELL").format(best)
