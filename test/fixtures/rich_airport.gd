class_name RichAirport
extends RefCounted
## An airport with money for everything, whose evening of the building works lies behind.

const NOTHING: String = '{"card":"","signed":[],"refused":[]}'


static func open(id: String) -> Airport:
	var saved: String = Airport.open(id, 1).sim.save_text()
	saved = RegEx.create_from_string('"money":\\d+').sub(saved, '"money":90000')
	# The evening of the building works lies behind.
	var played: PackedStringArray = []
	played.resize(6)
	played.fill(NOTHING)
	saved = saved.replace('"played":[]', '"played":[%s]' % ",".join(played))
	return Airport.open(id, 1, saved.replace('"finished":false', '"finished":true'))
