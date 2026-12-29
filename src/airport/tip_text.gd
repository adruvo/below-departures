class_name TipText
extends RefCounted
## The one thing to improve tomorrow, in words: see sim::tip::Tip.

## Percent of the bags after which nobody is told to begin anew.
const GOOD_DAY: int = 95
const LATE: PackedStringArray = [
	"circle",
	"ring_full",
	"exit_full",
	"too_slow",
	"held_too_long",
	"rack_full",
	"rack_mixed",
	"too_early",
	"shut_gate",
	"long_way",
]


static func sentence(airport: Airport, tip: Dictionary) -> String:
	if tip["about"] == "loss":
		return _loss(airport, tip)
	var medal: String = str(tip["medal"]).to_upper()
	var fields: int = Fields.whole(tip, "fields")
	var words: Dictionary = {
		"medal": _tr("MEDAL_LEVEL_%d" % Fields.whole(tip, "level")),
		"value": Fields.whole(tip, "value"),
		"goal": Fields.whole(tip, "goal"),
		"fields": fields,
	}
	var text: String = Counted.text("TIP_MEDAL_" + medal, fields).format(words)
	if tip.get("quiet") == null:
		return text
	var bags: int = Fields.whole(Fields.group(tip, "quiet"), "bags")
	var quiet: String = "TIP_QUIET_" + (medal if bags > 0 else "IDLE")
	return text + " " + _tr(quiet).format({"bags": bags})


## The tip of a report with all bags that the page counts under the same words, and the advice.
static func whole(airport: Airport, tip: Dictionary, report: Dictionary) -> Dictionary:
	if tip["about"] != "loss":
		return tip
	var damages: Array = Fields.list(report, "damages")
	var found: Dictionary = tip.duplicate()
	if report.has("advice"):
		found["advice"] = report["advice"]
	var damage: Dictionary = Fields.group(tip, "damage").duplicate()
	var title: String = CauseText.title(airport, damage)
	for group: Dictionary in CauseText.grouped(airport, damages):
		if CauseText.title(airport, group) == title:
			damage["bags"] = group["bags"]
	found["damage"] = damage
	found["is_good_day"] = (
		Fields.whole(report, "delivered") * 100 >= Fields.whole(report, "planned") * GOOD_DAY
	)
	return found


## What happened and how much of it, then what helps. What was not in time only gets an advice
## that was tried on the same day, see `AdviceText`. The repair of a mistake needs no trial.
static func _loss(airport: Airport, tip: Dictionary) -> String:
	var damage: Dictionary = Fields.group(tip, "damage")
	var texts: PackedStringArray = []
	if tip.has("again") and Fields.whole(tip, "again") > 0:
		texts.append(_tr("TIP_AGAIN"))
	if not is_about_time(damage):
		# A motor runs again by now.
		var ending: String = "_OVER" if damage["cause"] == "motor" else ""
		texts.append(CauseText.advice(airport, damage, ending))
		return " ".join(texts)
	texts.append(CauseText.what_happened(airport, damage))
	# Saves from before there was a proof.
	var proof: Dictionary = Fields.group(tip, "proof") if tip.has("proof") else {}
	var traffic: Dictionary = Fields.group(proof, "traffic") if proof.has("traffic") else {}
	var takes: int = Fields.whole(proof, "takes") if proof.has("takes") else 0
	if takes > 0 and Fields.whole(traffic, "peak") > takes:
		texts.append(_tr("TIP_COMING").format(proof.merged(traffic)))
	elif proof.get("idle") != null:
		texts.append(_tr("TIP_IDLE"))
	elif not traffic.is_empty() and Fields.whole(traffic, "waits") > Fields.whole(traffic, "room"):
		if Fields.whole(traffic, "room") > 0:
			texts.append(_tr("TIP_WAITS").format(traffic))
	if tip.has("advice"):
		var advice: Dictionary = Fields.group(tip, "advice")
		texts.append(
			AdviceText.sentence(
				airport, damage, advice, tip.has("is_good_day") and Fields.flag(tip, "is_good_day")
			)
		)
		if proof.get("work") != null and advice["idea"] in ["room", "scanner"]:
			texts.append(_work(airport, str(proof["work"])))
	return " ".join(texts)


## Whether bags were on their way and too late: see sim::cause::Cause::is_about_time.
static func is_about_time(damage: Dictionary) -> bool:
	return LATE.has(str(damage["cause"]))


static func _work(airport: Airport, id: String) -> String:
	var cost: int = Fields.whole(WorkCatalog.find(airport, id), "cost")
	var words: Dictionary = {"work": _tr(WorkCatalog.title(id)), "cost": Amounts.number(cost)}
	return _tr("TIP_WORK").format(words)


## The part that mends it, "" when none does or it is not sold here.
static func part(airport: Airport, tip: Dictionary) -> String:
	if tip["about"] != "loss":
		return ""
	if is_about_time(Fields.group(tip, "damage")):
		return AdviceText.part(Fields.group(tip, "advice")) if tip.has("advice") else ""
	return CauseText.helper(airport, Fields.group(tip, "damage"))


## Whether there is a place to look at.
static func has_place(tip: Dictionary) -> bool:
	return tip["about"] == "loss" or tip.get("quiet") != null


static func place(tip: Dictionary) -> Vector2i:
	if tip.has("advice"):
		return Fields.cell(Fields.group(tip, "advice"), "place")
	if tip["about"] == "loss":
		return CauseText.place(Fields.group(tip, "damage"))
	return Fields.cell(Fields.group(tip, "quiet"))


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
