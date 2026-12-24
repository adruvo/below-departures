class_name BotPlayer
extends RefCounted
## The solver bot at the desk of an airport, for tools and tests. Its library is not part of an
## export.


## Spends the night here: signs, unlocks and builds for the coming day.
static func prepare(airport: Airport) -> void:
	SolverBot.prepare(airport.sim)
	airport.tell_all()
