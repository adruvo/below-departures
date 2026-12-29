class_name Worries
extends RefCounted
## Everything that goes wrong now, the worst first, in the words of [CauseText]. Only the one
## that is shown is put into words, and only when the thing itself is another.

## A queue has to be so much longer than the one on show to take its place.
const CLEARLY: float = 1.6
## Longer lists help nobody.
const MOST: int = 4
## So many bags have to wait before somebody on shift is named.
const WORTH_A_CALL: int = 12
## Whoever makes a queue shorter. Anybody else only moves it.
const CLEARS_A_QUEUE: PackedStringArray = ["bo_larkin", "gustav_rehn"]

var list: Array[WorryNow] = []
## The one to show when there is room for one. It stays while it is true and nothing is far worse.
var worst: WorryNow

var _airport: Airport
var _shift: ShiftBook
var _words: Dictionary[String, WorryNow] = {}


func _init(airport: Airport) -> void:
	_airport = airport
	_shift = ShiftBook.new(airport)


## Says whether [member worst] reads in another way than before.
func look(power: PowerNow, faults: Array[Dictionary]) -> bool:
	list = []
	if _airport.is_day() and not _airport.is_silent:
		if power.dark > 0.0:
			list.append(_dark())
		for damage: Dictionary in _airport.sim.holdups().slice(0, MOST):
			list.append(_queue(damage))
		_add_faults(faults)
	for incident: Dictionary in Incidents.to_warn_of(_airport):
		# Whoever still waits for an answer has a card of their own.
		if not incident.has("choices") and not Fields.list(incident, "effects").is_empty():
			_announce(incident)
	if not _airport.is_day():
		# The night begins with what is announced: that is news, a mistake has its mark.
		_look_ahead()
		_add_faults(faults)
	_forget_words()
	var next: WorryNow = _choose()
	if next != null:
		next.put_into_words()
	var is_news: bool = next != worst and (next == null or not next.reads_like(worst))
	worst = next
	return is_news


## What tomorrow asks for and the hall does not have yet: warm places, and scanners where most is
## missing. The letters say it for every hall.
func _look_ahead() -> void:
	var outlook: Dictionary = _airport.sim.outlook_now()
	var rushes: Array = Fields.list(outlook, "rushes")
	rushes.sort_custom(
		func(one: Dictionary, other: Dictionary) -> bool: return one["peak"] > other["peak"]
	)
	outlook["rushes"] = rushes.slice(0, 1)
	var doors: Array = OutlookText.doors(outlook)
	doors.sort_custom(
		func(one: Dictionary, other: Dictionary) -> bool:
			return one["bags"] - one["plain"] > other["bags"] - other["plain"]
	)
	outlook["doors"] = doors.slice(0, 1)
	var lines: PackedStringArray = OutlookText.lines(_airport, outlook)
	var titles: PackedStringArray = OutlookText.titles(_airport, outlook)
	var places: Array[Vector2i] = OutlookText.places(_airport, outlook)
	for index: int in lines.size():
		var worry: WorryNow = WorryNow.new()
		worry.kind = WorryNow.Kind.AHEAD
		worry.title = titles[index]
		worry.detail = lines[index]
		worry.cell = places[index]
		list.append(worry)


func _add_faults(faults: Array[Dictionary]) -> void:
	for fault: Dictionary in faults:
		if list.size() < MOST and not Fields.list(fault, "flights").is_empty():
			list.append(_fault(fault))


## Everything that made bags miss their plane today, the worst first. Only for the view that shows
## them: it is put into words each time.
func late_reasons() -> Array[LateReason]:
	var reasons: Array[LateReason] = []
	for damage: Dictionary in _airport.sim.damages():
		var reason: LateReason = LateReason.new()
		reason.bags = Fields.whole(damage, "bags")
		reason.title = CauseText.title(_airport, damage)
		reasons.append(reason)
	return reasons


## Another language, other words.
func forget() -> void:
	_words.clear()


func _choose() -> WorryNow:
	if list.is_empty():
		return null
	var first: WorryNow = list[0]
	if worst == null or first.kind != WorryNow.Kind.QUEUE:
		return first
	for worry: WorryNow in list:
		if worry.kind == worst.kind and worry.cell == worst.cell:
			return first if first.bags > worry.bags * CLEARLY else worry
	return first


func _dark() -> WorryNow:
	var worry: WorryNow = _worded(
		"dark", func(made: WorryNow) -> void: made.title = _tr("WORRY_DARK")
	)
	worry.kind = WorryNow.Kind.DARK
	worry.icon = "power"
	return worry


func _queue(damage: Dictionary) -> WorryNow:
	var cell: Vector2i = CauseText.place(damage)
	var bags: int = Fields.whole(damage, "bags")
	var name: String = "queue %s %s %s" % [damage["cause"], cell, damage["flights"]]
	var worry: WorryNow = _worded(
		name, func(made: WorryNow) -> void: made.title = CauseText.title(_airport, damage)
	)
	if worry.bags == bags:
		return worry
	# The words stay, the number runs: a new object, so that nobody misses it.
	var now: WorryNow = WorryNow.new()
	now.kind = WorryNow.Kind.QUEUE
	now.icon = "jam"
	now.title = worry.title
	now.writer = worry.writer
	now.cell = cell
	now.bags = bags
	now.detail = Counted.text("WORRY_BAGS_WAIT", bags).format({"count": bags})
	if bags >= WORTH_A_CALL:
		now.detail += _helper(cell)
	_words[name] = now
	return now


## Who is on shift, has not been called today and could do something about it right there.
func _helper(cell: Vector2i) -> String:
	for id: String in CLEARS_A_QUEUE:
		if not _airport.sim.on_shift().has(id) or not _airport.sim.is_waiting(id):
			continue
		var does: String = _shift.outlook(id, cell)
		if not does.is_empty():
			var words: Dictionary = {"name": PeopleText.title(id), "does": does}
			return "\n" + _tr("WORRY_HELPER").format(words)
	return ""


func _fault(fault: Dictionary) -> WorryNow:
	var name: String = "fault %s" % str(fault)
	var worry: WorryNow = _worded(
		name,
		func(made: WorryNow) -> void:
			made.title = CauseText.title(_airport, fault)
			made.detail = CauseText.touched(_airport, fault)
	)
	worry.kind = WorryNow.Kind.FAULT
	worry.cell = CauseText.place(fault)
	return worry


func _announce(incident: Dictionary) -> void:
	var is_motor: bool = Fields.list(incident, "effects").any(
		func(effect: Dictionary) -> bool: return effect["do"] == "stop_belt"
	)
	var place: Vector2i = TroubleText.place(incident)
	var is_day: bool = _airport.is_day()
	var worry: WorryNow = _worded(
		"announced %s %s %s" % [incident["id"], place, is_day],
		func(made: WorryNow) -> void:
			made.title = TroubleText.sentence(_airport, incident)
			# A motor can still be saved when its belt smokes already.
			if is_motor or not is_day:
				made.detail = _tr(TroubleText.answer_key(_airport, incident))
	)
	worry.kind = WorryNow.Kind.MOTOR if is_motor else WorryNow.Kind.ANNOUNCED
	worry.icon = "tag" if _brings_a_ribbon(incident) else "warning"
	worry.cell = place
	if is_motor and is_day and worry.has_place():
		list.push_front(worry)
	else:
		list.append(worry)


## Somebody's bag is news and no trouble.
static func _brings_a_ribbon(incident: Dictionary) -> bool:
	return Fields.list(incident, "effects").any(
		func(effect: Dictionary) -> bool: return effect["do"] == "bring"
	)


func _worded(name: String, write: Callable) -> WorryNow:
	if not _words.has(name):
		var made: WorryNow = WorryNow.new()
		made.writer = write
		_words[name] = made
	return _words[name]


func _forget_words() -> void:
	if _words.size() > MOST * 8:
		_words.clear()


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
