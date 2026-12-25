extends RefCounted
## Compares what the scripted player built with the plan of the solver bot, and says what differs.


static func lead_of(part: Dictionary) -> int:
	var config: Variant = part.get("config")
	return Fields.group(part, "config").get("lead", 0) if config is Dictionary else 0


## How many flights did not get the gate of the plan.
static func astray(sim: SimWorld, stands: Array) -> int:
	var gates: Dictionary[int, int] = {}
	for state: Dictionary in sim.flights():
		gates[Fields.whole(state, "id")] = Fields.whole(state, "stand")
	var count: int = 0
	for pair: Array in stands:
		var flight: int = pair[0]
		var stand: int = pair[1]
		if gates.get(flight) != stand:
			count += 1
			printerr("flight %d is not at gate %d" % [flight, stand + 1])
	return count


## Whether a part asks what the plan wants. A flight that stays away tomorrow may be in either rule:
## no label offers it, and no bag has it.
static func has_rule(sim: SimWorld, there: Dictionary, part: Dictionary) -> bool:
	return str(_flying(sim, there)) == str(_flying(sim, part))


static func _flying(sim: SimWorld, part: Dictionary) -> Dictionary:
	var rule: Dictionary = RuleText.rule_of(part).duplicate(true)
	if rule.get("by") == "flight":
		var flying: Array = sim.flights().map(
			func(state: Dictionary) -> int: return Fields.whole(state, "id")
		)
		rule["flights"] = Fields.list(rule, "flights").filter(
			func(flight: int) -> bool: return flight in flying
		)
	return rule


## Compares the floor with the plan.
static func missing(sim: SimWorld, parts: Array) -> int:
	var count: int = 0
	for part: Dictionary in parts:
		var there: Dictionary = sim.part_at(Fields.cell(part))
		var is_same: bool = there.get("mirror", false) == part.get("mirror", false)
		for field: String in ["kind", "dir"]:
			is_same = is_same and there.get(field) == part[field]
		if not is_same:
			count += 1
			printerr("not as planned at %s: %s, not %s" % [Fields.cell(part), there, part])
		elif not has_rule(sim, there, part):
			count += 1
			printerr("rule at %s: %s" % [Fields.cell(part), RuleText.rule_of(there)])
		elif lead_of(there) != lead_of(part):
			count += 1
			printerr(
				"%s lets go %d s early, not %d" % [part["cell"], lead_of(there), lead_of(part)]
			)
	return count
