class_name FinaleGuests
extends RefCounted
## Who stands on the glass on the last evening: somebody from every airport of the career. What they
## say, and how many of them came, tells whether they got what they had asked for.

const FILE: String = "finale.json"


## One group, from one airport.
class Guest:
	extends RefCounted
	var airport: String
	## What they brought along.
	var model: String
	## Whether they got what they had asked for.
	var is_pleased: bool
	## Models of those everybody knows. The first one speaks.
	var people: PackedStringArray
	## What came along on four legs, only when they are pleased.
	var animals: PackedStringArray
	var are_children: bool

	## The text key of what they say.
	func says() -> String:
		return "FINALE_%s_%s" % [airport.to_upper(), "KEPT" if is_pleased else "MISSED"]

	## The text key of who came along.
	func came() -> String:
		return "FINALE_%s_%s" % [airport.to_upper(), "CAME" if is_pleased else "FEW"]


## In the order of the career. `flags` is what everybody remembers.
static func of(flags: Array) -> Array[Guest]:
	var guests: Array[Guest] = []
	for entry: Dictionary in Fields.list(ContentFiles.parsed(FILE), "guests"):
		var guest: Guest = Guest.new()
		guest.airport = entry["airport"]
		guest.model = entry["model"]
		guest.is_pleased = flags.has(entry["kept"])
		guest.people = PackedStringArray(Fields.list(entry, "people"))
		if not guest.is_pleased and entry.has("people_missed"):
			guest.people = PackedStringArray(Fields.list(entry, "people_missed"))
		if entry.has("animals"):
			guest.animals = PackedStringArray(Fields.list(entry, "animals"))
		guest.are_children = Fields.flag(entry, "are_children")
		guests.append(guest)
	return guests


static func remembered(airport: Airport) -> Array:
	return Fields.list(airport.sim.books(), "flags")
