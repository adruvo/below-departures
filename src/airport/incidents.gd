class_name Incidents
extends RefCounted
## What happens on the day on the board, by what it does to the airport. The picture never asks
## which incident that is: a strike and a choir in front of the desks both close them. For the
## fields see sim::incident::Effect.


## Everything of one kind, the times in ticks of the day.
static func effects(airport: Airport, does: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for incident: Dictionary in airport.sim.incidents():
		for effect: Dictionary in Fields.list(incident, "effects"):
			if effect["do"] == does:
				found.append(effect)
	return found


## Planes stay away: not one that waits for somebody, but all of them.
static func is_foggy(airport: Airport) -> bool:
	return (
		airport.is_day()
		and effects(airport, "later").any(
			func(effect: Dictionary) -> bool: return effect["flight"] == null
		)
	)


## Whether an effect that lasts a while lasts right now.
static func is_now(airport: Airport, effect: Dictionary) -> bool:
	var tick: float = airport.now() * Airport.TICKS_PER_SECOND
	var is_past: bool = tick >= Fields.number(effect, "until")
	return airport.is_day() and tick >= Fields.number(effect, "from") and not is_past


## Everything that is not over yet. What the player asks the people on shift for is no trouble.
static func to_warn_of(airport: Airport) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for incident: Dictionary in airport.sim.incidents():
		if not (Fields.flag(incident, "is_over") or Fields.flag(incident, "is_person")):
			found.append(incident)
	return found


## Names of all that happens today and that anybody knows of, without the people on shift.
static func names(airport: Airport) -> PackedStringArray:
	var found: PackedStringArray = []
	for incident: Dictionary in airport.sim.incidents():
		if not Fields.flag(incident, "is_person"):
			found.append(str(incident["id"]))
	return found


## Whether somebody on shift does it.
static func is_person(airport: Airport, id: String) -> bool:
	return Fields.flag(_find(airport, id), "is_person")


## Whether the player has asked for it, on the telephone or by a call. Then it is no surprise.
static func was_asked_for(airport: Airport, id: String) -> bool:
	return _find(airport, id).get("answer") != null


static func _find(airport: Airport, id: String) -> Dictionary:
	for incident: Dictionary in airport.sim.incidents():
		if incident["id"] == id:
			return incident
	return {"is_person": false}
