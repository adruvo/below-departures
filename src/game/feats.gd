class_name Feats
extends RefCounted
## Notices what deserves an achievement. It only reads what the simulation says happened. All of
## it can still be done later: an airport stays open after its goal, and so does the way back to
## it. Only the career counts, except for the two feats that lie outside of it.

## Each achievement comes once while an airport is played.
signal earned(achievement: String)

const SILVER: int = 2
const GOLD: int = 3
## In the order of the medals: on time, compact, energy.
const GOLDS: PackedStringArray = [
	Achievement.GOLD_ON_TIME, Achievement.GOLD_COMPACT, Achievement.GOLD_ENERGY
]
## Kinds that need care, for the first of them that boards.
const KINDS: Dictionary[String, String] = {
	"pet_crate": Achievement.GOOSE,
	"instrument": Achievement.CELLO,
	"pouch": Achievement.POUCH,
}
## Machines that carried a day.
const MACHINES: Dictionary[String, String] = {
	"tower": Achievement.TOWER,
	"cart_start": Achievement.CART,
	"sorter_exit": Achievement.LOOP,
}
const TROUBLES: Dictionary[String, String] = {
	"gate_change": Achievement.GATE_CHANGE,
	"strike": Achievement.STRIKE,
}
## What a building work gives that no bag will ever use.
const BEAUTIES: PackedStringArray = ["look", "livery"]
const EXPRESS_SECONDS: float = 7.0
## So many bags lost on one day and none on the next: the cause was found.
const MANY_LOST: int = 10
const THOUSAND: int = 1000
const TEN_THOUSAND: int = 10000
const CARRIED: int = 100000

var _airport: Airport
var _given: Dictionary[String, bool] = {}
## Bags that were lost on the day before this one.
var _lost_before: int = 0
var _trouble_today: String = ""


func set_up(airport: Airport) -> void:
	_airport = airport
	_lost_before = _lost(_report())
	airport.happened.connect(_on_event)
	if Session.kind == Session.Kind.GUEST:
		_give(Achievement.VISIT)


func _on_event(event: Dictionary) -> void:
	if Session.kind == Session.Kind.DAILY and str(event["type"]) == "day_ended":
		_give(Achievement.DAILY)
	if not Session.is_career():
		return
	match str(event["type"]):
		"day_started":
			_trouble_today = str(_airport.sim.trouble().get("what", ""))
		"delivered":
			_on_delivered(event)
		"power_back":
			_give(Achievement.FUSE)
		"day_ended":
			_on_day_ended()
		"goal_reached":
			_give(Achievement.AIRPORTS[_airport.id])


func _on_delivered(event: Dictionary) -> void:
	var kind: String = str(event["bag"])
	if KINDS.has(kind):
		_give(KINDS[kind])
	if Fields.whole(event, "ticks") <= EXPRESS_SECONDS * Airport.TICKS_PER_SECOND:
		_give(Achievement.EXPRESS)


func _on_day_ended() -> void:
	var report: Dictionary = _report()
	var lost: int = _lost(report)
	var delivered: int = Fields.whole(report, "delivered")
	_give(Achievement.FIRST_DAY)
	if lost == 0:
		_on_clean_day()
	_lost_before = lost
	if delivered >= THOUSAND:
		_give(Achievement.THOUSAND)
	if delivered >= TEN_THOUSAND:
		_give(Achievement.TEN_THOUSAND)
	if delivered * 2 >= Fields.whole(report, "planned"):
		for kind: String in MACHINES:
			if not _airport.sim.parts_of(PartCatalog.index_of(kind)).is_empty():
				_give(MACHINES[kind])
	if _airport.sim.has_star():
		var is_last: bool = _airport.id == GameConfig.AIRPORTS[-1]
		_give(Achievement.HOMECOMING if is_last else Achievement.STAR)
	if _has_beauty():
		_give(Achievement.BEAUTY)
	_look_at_medals()
	_count_career()


func _on_clean_day() -> void:
	_give(Achievement.CLEAN_DAY)
	if _lost_before >= MANY_LOST:
		_give(Achievement.FOUND_IT)
	if not _trouble_today.is_empty():
		_give(Achievement.TROUBLE)
	if TROUBLES.has(_trouble_today):
		_give(TROUBLES[_trouble_today])


func _look_at_medals() -> void:
	var medals: Array = Fields.list(_airport.sim.books(), "medals")
	for index: int in GOLDS.size():
		if medals[index] >= GOLD:
			_give(GOLDS[index])
	if medals.min() >= SILVER:
		_give(Achievement.SILVER_SET)


## What takes the whole career together. The save knows the other airports.
func _count_career() -> void:
	var books: Dictionary = _airport.sim.books()
	var carried: int = 0
	var golds: int = 0
	for id: String in GameConfig.AIRPORTS:
		var is_here: bool = id == _airport.id
		var medals: Array = Array(SaveProfile.medals(Save.data, id))
		if is_here:
			medals = Fields.list(books, "medals")
			carried += Fields.whole(books, "carried")
		else:
			carried += SaveProfile.carried(Save.data, id)
		golds += 1 if medals.max() >= GOLD else 0
	if carried >= CARRIED:
		_give(Achievement.CARRIED)
	if golds == GameConfig.AIRPORTS.size():
		_give(Achievement.EIGHT_GOLD)


## Something that stands there only to be looked at, or a coat of paint.
func _has_beauty() -> bool:
	var built: Array = Fields.list(_airport.sim.books(), "works")
	return Fields.list(_airport.map, "works").any(
		func(work: Dictionary) -> bool:
			var gives: Dictionary = work["gives"]
			return built.has(work["id"]) and BEAUTIES.has(str(gives["what"]))
	)


func _give(achievement: String) -> void:
	if not _given.has(achievement):
		_given[achievement] = true
		earned.emit(achievement)


## Empty before the first evening.
func _report() -> Dictionary:
	var report: Variant = _airport.sim.books().get("report")
	if report is Dictionary:
		return report
	return {}


static func _lost(report: Dictionary) -> int:
	var lost: int = 0
	if report.is_empty():
		return lost
	for count: int in Fields.group(report, "losses").values():
		lost += count
	return lost
