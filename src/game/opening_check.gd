class_name OpeningCheck
extends RefCounted
## Asks once before the airport opens with a mistake that will cost bags of tomorrow. Whoever has
## answered is not asked again before something about the mistakes changes.

const MOST_LINES: int = 5

var _answered: Array = []


## Mistakes that tomorrow's flights run into and that nobody has waved through yet.
func worries(airport: Airport) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for fault: Dictionary in airport.faults():
		if not Fields.list(fault, "flights").is_empty():
			found.append(fault)
	return [] as Array[Dictionary] if _marks_of(found) == _answered else found


func wave_through(found: Array[Dictionary]) -> void:
	_answered = _marks_of(found)


static func dialog(airport: Airport, found: Array[Dictionary]) -> ConfirmDialog:
	var lines: PackedStringArray = PackedStringArray()
	for fault: Dictionary in found:
		var line: String = "\u2022 " + CauseText.title(airport, fault)
		if not lines.has(line):
			lines.append(line)
	if lines.size() > MOST_LINES:
		var more: int = lines.size() - MOST_LINES
		lines.resize(MOST_LINES)
		lines.append(TranslationServer.translate("OPENING_MORE").format({"count": more}))
	return ConfirmDialog.create("OPENING_TITLE", "\n".join(lines), "OPENING_ANYWAY", "OPENING_SHOW")


static func _marks_of(found: Array[Dictionary]) -> Array:
	return found.map(func(fault: Dictionary) -> Array: return [fault["cause"], Fields.cell(fault)])
