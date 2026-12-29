class_name OpeningCheck
extends RefCounted
## Asks once before the airport opens with a mistake that will cost bags of tomorrow. Whoever has
## answered is not asked again before something about the mistakes changes.

const MOST_LINES: int = 5

var _answered: Array = []


## Mistakes that tomorrow's flights run into, none when all of them were waved through. What is new
## comes first, in each half the one that costs the most bags.
func worries(airport: Airport) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for fault: Dictionary in airport.faults():
		if not Fields.list(fault, "flights").is_empty():
			found.append(fault)
	return [] as Array[Dictionary] if _marks_of(found) == _answered else _news_first(found)


func wave_through(found: Array[Dictionary]) -> void:
	_answered = _marks_of(found)


func is_news(fault: Dictionary) -> bool:
	return not _answered.has(_mark_of(fault))


## `found` as `worries` has it.
func dialog(airport: Airport, found: Array[Dictionary]) -> ConfirmDialog:
	var news: Array[Dictionary] = []
	var known: Array[Dictionary] = []
	for fault: Dictionary in found:
		(news if is_news(fault) else known).append(fault)
	var lines: PackedStringArray = _lines(airport, news, "OPENING_NEW" if known else "")
	lines.append_array(_lines(airport, known, ""))
	if lines.size() > MOST_LINES:
		var more: int = lines.size() - MOST_LINES
		lines.resize(MOST_LINES)
		lines.append(TranslationServer.translate("OPENING_MORE").format({"count": more}))
	return ConfirmDialog.warn("OPENING_TITLE", "\n".join(lines), "OPENING_ANYWAY", "OPENING_SHOW")


func _news_first(found: Array[Dictionary]) -> Array[Dictionary]:
	var sorted: Array[Dictionary] = found.filter(is_news)
	sorted.append_array(found.filter(func(fault: Dictionary) -> bool: return not is_news(fault)))
	return sorted


## Mistakes that read the same are one, with the bags of both.
static func _lines(airport: Airport, faults: Array[Dictionary], mark: String) -> PackedStringArray:
	var bags: Dictionary[String, int] = {}
	for fault: Dictionary in faults:
		var title: String = CauseText.title(airport, fault)
		bags[title] = bags.get(title, 0) + Fields.whole(fault, "bags")
	var titles: Array[String] = bags.keys()
	titles.sort_custom(func(one: String, other: String) -> bool: return bags[one] > bags[other])
	var lines: PackedStringArray = PackedStringArray()
	for title: String in titles:
		var line: String = title
		if bags[title] > 0:
			line = Counted.text("OPENING_BAGS", bags[title]).format(
				{"bags": bags[title], "cause": title}
			)
		if not mark.is_empty():
			line = TranslationServer.translate(mark).format({"line": line})
		lines.append("\u2022 " + line)
	return lines


static func _mark_of(fault: Dictionary) -> Array:
	return [fault["cause"], Fields.cell(fault)]


static func _marks_of(found: Array[Dictionary]) -> Array:
	var marks: Array = found.map(_mark_of)
	marks.sort()
	return marks
