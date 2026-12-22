class_name TipText
extends RefCounted
## The one thing to improve tomorrow, in words: see sim::tip::Tip.


static func sentence(tip: Dictionary) -> String:
	if tip["about"] == "loss":
		var key: String = "TIP_LOSS_" + str(tip["reason"]).to_upper()
		return _tr(key).format({"bags": Fields.whole(tip, "bags")})
	if tip["about"] == "kept":
		return _tr("TIP_KEPT").format({"bags": Fields.whole(tip, "bags")})
	var medal: String = str(tip["medal"]).to_upper()
	var words: Dictionary = {
		"medal": _tr("MEDAL_LEVEL_%d" % Fields.whole(tip, "level")),
		"value": Fields.whole(tip, "value"),
		"goal": Fields.whole(tip, "goal"),
		"fields": Fields.whole(tip, "fields"),
	}
	var text: String = _tr("TIP_MEDAL_" + medal).format(words)
	if tip.get("quiet") == null:
		return text
	var bags: int = Fields.whole(Fields.group(tip, "quiet"), "bags")
	var quiet: String = "TIP_QUIET_" + (medal if bags > 0 else "IDLE")
	return text + " " + _tr(quiet).format({"bags": bags})


## Whether there is a place to look at.
static func has_place(tip: Dictionary) -> bool:
	return tip.get("cell") != null or tip.get("quiet") != null


static func place(tip: Dictionary) -> Vector2i:
	return Fields.cell(tip if tip.get("cell") != null else Fields.group(tip, "quiet"))


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
