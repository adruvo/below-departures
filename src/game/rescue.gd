class_name Rescue
extends RefCounted
## What the player is asked when an airport cannot go on: its save is not readable, or a bug has
## stopped it. In both cases nothing is written before there is an answer. And what they are told
## when an update has changed the building around their machine.


## The save stays as it is until the player has said what is to become of it.
static func ask_about_lost_airport(layer: Node) -> void:
	var id: String = Career.current_id()
	var key: String = "LOST_NEWER" if Airport.is_from_newer_game() else "LOST_TEXT"
	var name: String = TranslationServer.translate("AIRPORT_" + id.to_upper())
	var text: String = TranslationServer.translate(key).format({"airport": name})
	var empty_page: Control = Control.new()
	layer.add_child(empty_page)
	var dialog: ConfirmDialog = ConfirmDialog.create("LOST_TITLE", text, "LOST_AGAIN", "LOST_LEAVE")
	UiOverlay.open(empty_page, dialog, layer)
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure:
				Career.start_again(id)
				SceneRouter.go_to_game()
			else:
				SceneRouter.go_to_menu()
	)


## The last save is from before the bug.
static func tell_about_bug(airport: Airport, blocked: Control, layer: Node) -> void:
	push_error("Airport %s has broken down: %s" % [airport.id, airport.sim.failure()])
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"BROKEN_TITLE", "BROKEN_TEXT", "BROKEN_RELOAD", "BROKEN_LEAVE"
	)
	UiOverlay.open(blocked, dialog, layer)
	dialog.finished.connect(
		func(goes_on: bool) -> void:
			if goes_on:
				SceneRouter.go_to_game()
			else:
				SceneRouter.go_to_menu()
	)


## See `sim.settled`. It is said once: the next save knows the building as it is now.
static func tell_about_changes(airport: Airport, blocked: Control, layer: Node) -> void:
	var settled: Dictionary = airport.sim.settled()
	if settled.is_empty():
		return
	var words: Dictionary = {
		"airport": TranslationServer.translate("AIRPORT_" + airport.id.to_upper()),
		"parts": Fields.whole(settled, "parts"),
		"money": Amounts.money(Fields.whole(settled, "money")),
		"stamps": Fields.whole(settled, "stamps"),
	}
	var lines: PackedStringArray = [TranslationServer.translate("CHANGED_TEXT").format(words)]
	for what: String in ["parts", "money", "stamps"]:
		if Fields.whole(settled, what) > 0:
			var key: String = "CHANGED_" + what.to_upper()
			lines.append(TranslationServer.translate(key).format(words))
	if Fields.flag(settled, "day_again"):
		lines.append(TranslationServer.translate("CHANGED_DAY"))
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"CHANGED_TITLE", "\n".join(lines), "CHANGED_OK", ""
	)
	UiOverlay.open(blocked, dialog, layer)
