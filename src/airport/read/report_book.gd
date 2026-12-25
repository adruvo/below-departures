class_name ReportBook
extends RefCounted
## Writes the report of the last day. Asked for once an evening.

## Causes of lost bags that are named.
const MOST_CAUSES: int = 4
## Contracts that are listed one by one, unless more of them failed.
const MOST_CONTRACTS: int = 5
const MEDALS: PackedStringArray = ["on_time", "compact", "energy"]
const GOLD: int = 3

var _airport: Airport
var _board: FlightBoard
var _evening: EveningBook
var _shelf: ShelfBook


func _init(airport: Airport, board: FlightBoard, evening: EveningBook, shelf: ShelfBook) -> void:
	_airport = airport
	_board = board
	_evening = evening
	_shelf = shelf


func last_day() -> DayReport:
	var books: Dictionary = _airport.sim.books()
	var fields: Dictionary = Fields.group(books, "report")
	var report: DayReport = DayReport.new()
	report.day = Fields.whole(fields, "day")
	report.planned = Fields.whole(fields, "planned")
	report.delivered = Fields.whole(fields, "delivered")
	report.fees = Fields.whole(fields, "income")
	report.rewards = Fields.whole(fields, "rewards")
	report.fines = Fields.whole(fields, "fines")
	report.is_goal_new = Fields.flag(fields, "goal_is_new")
	report.is_goal_reached = Fields.flag(fields, "goal_reached")
	if Fields.flag(books, "endless"):
		report.growth = Fields.whole(books, "growth")
		report.record = Fields.whole(books, "record")
	_add_losses(report, Fields.list(fields, "damages"))
	_add_contracts(report, Fields.list(fields, "contracts"), Fields.list(books, "signed"))
	_add_medals(report, fields)
	if fields.has("ribbons"):
		for ribbon: Dictionary in Fields.list(fields, "ribbons"):
			var key: String = "RIBBON_%s_%s" % [ribbon["by"], ribbon["end"]]
			report.stories.append(_tr(key.to_upper()))
	if fields.has("found"):
		for id: String in Fields.list(fields, "found"):
			report.finds.append(_shelf.thing(id))
	_add_tip(report, fields.get("tip"), Fields.list(fields, "damages"))
	return report


func _add_losses(report: DayReport, damages: Array) -> void:
	var groups: Array[Dictionary] = CauseText.grouped(_airport, damages)
	for damage: Dictionary in groups.slice(0, MOST_CAUSES):
		var loss: LossNow = LossNow.new()
		loss.bags = Fields.whole(damage, "bags")
		loss.title = CauseText.title(_airport, damage)
		var since: float = Fields.number(damage, "since") / Airport.TICKS_PER_SECOND
		loss.since = _tr("REPORT_SINCE").format({"time": _airport.clock_text(since)})
		loss.cell = CauseText.place(damage)
		for index: int in Fields.list(damage, "flights"):
			loss.flights.append(_board.any_flight(index))
		report.losses.append(loss)
	for damage: Dictionary in groups.slice(MOST_CAUSES):
		report.other_bags += Fields.whole(damage, "bags")


## Failed ones first, then those with a wish or a stamp today, then the usual.
func _add_contracts(report: DayReport, contracts: Array, signed: Array) -> void:
	var found: Array[ContractDay] = []
	var failed: int = 0
	for fields: Dictionary in contracts:
		var id: String = fields["contract"]
		var contract: ContractDay = ContractDay.new()
		contract.title = _tr(ContractText.title(id))
		contract.percent = Fields.whole(fields, "percent")
		contract.target = Fields.whole(fields, "target")
		contract.is_met = Fields.flag(fields, "met")
		contract.stamps = Fields.whole(fields, "stamps")
		if fields.get("wish") is Dictionary:
			contract.wish = _evening.verdict_on(id, Fields.group(fields, "wish"))
		var days_left: int = Fields.whole(fields, "days_left")
		if not contract.is_met:
			failed += 1
			if days_left <= 1:
				var is_signed: bool = signed.any(
					func(other: Dictionary) -> bool: return other["contract"] == id
				)
				var is_gone: bool = days_left == 0 and not is_signed
				contract.warning = _tr("REPORT_HAS_LEFT" if is_gone else "REPORT_LEAVES_SOON")
		found.append(contract)
	found.sort_custom(
		func(one: ContractDay, other: ContractDay) -> bool: return _rank(one) < _rank(other)
	)
	report.contracts = found.slice(0, maxi(MOST_CONTRACTS, failed))
	report.more_met = found.size() - report.contracts.size()


static func _rank(contract: ContractDay) -> int:
	if not contract.is_met:
		return 0
	return 1 if contract.stamps > 0 or contract.wish != null else 2


func _add_medals(report: DayReport, fields: Dictionary) -> void:
	var limits: Dictionary = Fields.group(_airport.map, "medals")
	var levels: Array = Fields.list(fields, "levels")
	for index: int in MEDALS.size():
		var name: String = MEDALS[index]
		var medal: MedalDay = MedalDay.new()
		medal.level = levels[index]
		medal.title = _tr("MEDAL_" + name.to_upper())
		medal.explanation = _tr("MEDAL_%s_TIP" % name.to_upper())
		medal.value = _medal_number(name, Fields.number(fields, name))
		var is_enough: bool = Fields.number(fields, name) <= Fields.list(limits, name)[0]
		if name == "energy" and medal.level == 0 and is_enough:
			# A machine that carries little is no saving one.
			medal.next = _tr("MEDAL_IDLE")
		elif medal.level < GOLD:
			var step: float = Fields.list(limits, name)[medal.level]
			var text: String = "MEDAL_NEXT_LESS" if name == "energy" else "MEDAL_NEXT"
			medal.next = _tr(text).format(
				{
					"medal": _tr("MEDAL_LEVEL_%d" % (medal.level + 1)),
					"goal": _medal_number(name, step)
				}
			)
		report.medals.append(medal)


## On time is a share in thousandths, the others are plain numbers.
static func _medal_number(name: String, value: float) -> String:
	return "%.1f%%" % (value / 10.0) if name == "on_time" else str(int(value))


## The list above has one line for all places with the same trouble. The advice counts like it.
func _whole_loss(damage: Dictionary, damages: Array) -> Dictionary:
	var whole: Dictionary = damage.duplicate()
	var title: String = CauseText.title(_airport, damage)
	for group: Dictionary in CauseText.grouped(_airport, damages):
		if CauseText.title(_airport, group) == title:
			whole["bags"] = group["bags"]
	return whole


func _add_tip(report: DayReport, found: Variant, damages: Array) -> void:
	report.tip = _tr("TIP_NOTHING_LEFT")
	if found is not Dictionary:
		return
	var tip: Dictionary = found
	if tip["about"] == "loss":
		tip = tip.duplicate()
		tip["damage"] = _whole_loss(Fields.group(tip, "damage"), damages)
	report.tip = TipText.sentence(_airport, tip)
	if TipText.has_place(tip):
		report.tip_cell = TipText.place(tip)
	report.tip_part = TipText.part(_airport, tip)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
