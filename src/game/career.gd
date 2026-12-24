class_name Career
extends RefCounted
## The airports of a career in the save: which one is played, and how one is written back.


## The airport "Continue" leads to. One that this version cannot read starts again.
static func open_current() -> Airport:
	var id: String = SaveProfile.current(Save.data)
	if not Edition.airports().has(id):
		id = GameConfig.AIRPORTS[0]
	var opened: Airport = Airport.open(id, randi(), SaveProfile.world(Save.data, id))
	if opened == null:
		Events.toast_requested.emit("TOAST_AIRPORT_RESET")
		opened = Airport.open(id, randi())
	return opened


## The last finished airport before `airport`, as it was left, or null when there is none to come
## from.
static func before(airport: Airport) -> Airport:
	for index: int in range(GameConfig.AIRPORTS.find(airport.id) - 1, -1, -1):
		var id: String = GameConfig.AIRPORTS[index]
		if SaveProfile.is_finished(Save.data, id):
			return Airport.open(id, 0, SaveProfile.world(Save.data, id))
	return null


## Puts the state of an airport into the save and makes it the one that is played.
static func keep(airport: Airport) -> void:
	var books: Dictionary = airport.sim.books()
	SaveProfile.store_world(
		Save.data,
		airport.id,
		airport.sim.save_text(),
		Fields.whole(books, "day"),
		Fields.flag(books, "finished"),
		Fields.list(books, "medals"),
		airport.sim.has_star(),
		Fields.whole(books, "carried")
	)
