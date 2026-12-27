class_name TipText
extends RefCounted
## The one thing to improve tomorrow, in words: see sim::tip::Tip.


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


## The tip with all bags in it that the report counts under the same words.
static func whole(airport: Airport, tip: Dictionary, damages: Array) -> Dictionary:
	if tip["about"] != "loss":
		return tip
	var found: Dictionary = tip.duplicate()
	var damage: Dictionary = Fields.group(tip, "damage").duplicate()
	var title: String = CauseText.title(airport, damage)
	for group: Dictionary in CauseText.grouped(airport, damages):
		if CauseText.title(airport, group) == title:
			damage["bags"] = group["bags"]
	found["damage"] = damage
	return found


## What happened and what to do, then the number that proves it and one thing more that helps. Said
## for the second evening in a row it goes deeper.
static func _loss(airport: Airport, tip: Dictionary) -> String:
	var damage: Dictionary = Fields.group(tip, "damage")
	# Saves from before there was a proof.
	var nothing: Dictionary = {"traffic": {"waits": 0, "room": 0, "peak": 0}, "takes": 0}
	var proof: Dictionary = Fields.group(tip, "proof") if tip.has("proof") else nothing
	var traffic: Dictionary = Fields.group(proof, "traffic")
	var is_slow: bool = damage["cause"] == "too_slow" and Fields.whole(proof, "takes") > 0
	var is_crowded: bool = Fields.whole(traffic, "peak") > Fields.whole(proof, "takes")
	var is_again: bool = tip.has("again") and Fields.whole(tip, "again") > 0
	var ending: String = "_AGAIN" if is_again else ""
	if is_slow and not is_crowded:
		ending = "_QUEUE"
	if damage["cause"] == "motor":
		# It runs again by now.
		ending = "_OVER"
	var texts: PackedStringArray = [CauseText.advice(airport, damage, ending)]
	if is_again:
		texts.insert(0, _tr("TIP_AGAIN"))
	if is_slow and is_crowded:
		texts.append(_tr("TIP_COMING").format(proof.merged(traffic)))
	elif Fields.whole(traffic, "waits") > Fields.whole(traffic, "room"):
		if Fields.whole(traffic, "room") > 0:
			texts.append(_tr("TIP_WAITS").format(traffic))
	if proof.get("idle") != null:
		texts.append(_tr("TIP_IDLE"))
	elif proof.get("work") != null:
		texts.append(_work(airport, str(proof["work"])))
	return " ".join(texts)


static func _work(airport: Airport, id: String) -> String:
	var cost: int = Fields.whole(WorkCatalog.find(airport, id), "cost")
	var words: Dictionary = {"work": _tr(WorkCatalog.title(id)), "cost": Amounts.number(cost)}
	return _tr("TIP_WORK").format(words)


## The part that mends it, "" when none does or it is not sold here.
static func part(airport: Airport, tip: Dictionary) -> String:
	if tip["about"] != "loss":
		return ""
	return CauseText.helper(airport, Fields.group(tip, "damage"))


## Whether there is a place to look at.
static func has_place(tip: Dictionary) -> bool:
	return tip["about"] == "loss" or tip.get("quiet") != null


static func place(tip: Dictionary) -> Vector2i:
	if tip["about"] == "loss":
		return CauseText.place(Fields.group(tip, "damage"))
	return Fields.cell(Fields.group(tip, "quiet"))


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
