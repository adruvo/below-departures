class_name TillHelp
extends RefCounted
## Nobody has to give up an airport because the till is empty.


static func offer(airport: Airport, blocked: Control, layer: Node, on_taken: Callable) -> void:
	var help: int = airport.sim.help_offered()
	var report: Dictionary = Fields.group(airport.sim.books(), "report")
	var is_working: bool = Fields.whole(report, "delivered") * 2 >= Fields.whole(report, "planned")
	if help == 0 or is_working:
		return
	var money: Dictionary = {"money": Ui.money(help)}
	var text: String = TranslationServer.translate("HELP_TEXT").format(money)
	var dialog: ConfirmDialog = ConfirmDialog.create("HELP_TITLE", text, "HELP_TAKE", "HELP_LATER")
	UiOverlay.open(blocked, dialog, layer)
	dialog.finished.connect(
		func(is_taken: bool) -> void:
			if is_taken and airport.order({"do": "ask_for_help"}).is_empty():
				Audio.play_sfx(&"stamp")
				on_taken.call()
	)
