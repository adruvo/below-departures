class_name TipText
extends RefCounted
## The one thing to improve tomorrow, in words: see sim::tip::Tip.


static func sentence(airport: Airport, tip: Dictionary) -> String:
	if tip["about"] == "loss":
		return CauseText.advice(airport, Fields.group(tip, "damage"))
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
