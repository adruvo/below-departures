class_name RuleOption
extends RefCounted
## One answer to the question of a rule: a flight, a gate, a state, a shape.

var by: StringName = SortRule.FLIGHT
var number: int = 0
## Its name in the simulation, empty for those that are numbers.
var name: String = ""
var text: String = ""
## Only for flights: they are shown by their plate.
var flight: FlightNow
