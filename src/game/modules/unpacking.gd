class_name Unpacking
extends RefCounted
## A new airport starts with what the engineer brings along from the last one.


static func offer(airport: Airport, blocked: Control, layer: Node, on_done: Callable) -> void:
	if not Session.is_career():
		return
	var last: Airport = Career.before(airport)
	if last == null or not PackingScreen.has_choice(airport, last):
		return
	var packing: PackingScreen = PackingScreen.create(airport, last)
	packing.done.connect(
		func() -> void:
			Career.keep(last)
			on_done.call()
	)
	UiOverlay.open(blocked, packing, layer)
