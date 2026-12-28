class_name RuleText
extends RefCounted
## Rules of diverters in words.

const KIND_KEYS: Dictionary[String, String] = {
	"cabin": "BAG_CABIN",
	"trolley": "BAG_TROLLEY",
	"duffel": "BAG_DUFFEL",
	"box": "BAG_BOX",
	"instrument": "BAG_INSTRUMENT",
	"pram": "BAG_PRAM",
	"skis": "BAG_SKIS",
	"pet_crate": "BAG_PET_CRATE",
	"pouch": "BAG_POUCH",
	"wet_box": "BAG_WET_BOX",
}
## Flights in a line of the label at the pointer.
const A_LINE: int = 6
## Why a bag did not make it, from sim::event::Loss.
const LOSS_KEYS: Dictionary[String, String] = {
	"wrong_plane": "LOSS_WRONG_PLANE",
	"late": "LOSS_LATE",
	"wrong_chute": "LOSS_WRONG_CHUTE",
	"unscreened": "LOSS_UNSCREENED",
	"given_up": "LOSS_GIVEN_UP",
	"left_behind": "LOSS_LEFT_BEHIND",
	"too_wide": "LOSS_TOO_WIDE",
	"broken": "LOSS_BROKEN",
	"upset": "LOSS_UPSET",
	"incident": "LOSS_INCIDENT",
	"burst": "LOSS_BURST",
	"rebooked": "LOSS_REBOOKED",
}
const STATUS_KEYS: Dictionary[String, String] = {
	"unread": "STATUS_UNREAD",
	"unscreened": "STATUS_UNSCREENED",
	"cleared": "STATUS_CLEARED",
	"suspicious": "STATUS_SUSPICIOUS",
	"early": "STATUS_EARLY",
	"late": "STATUS_LATE",
}


## The rule of a part as the simulation describes it, {} when it has none.
static func rule_of(spec: Dictionary) -> Dictionary:
	var config: Variant = spec.get("config")
	if config is Dictionary:
		var fields: Dictionary = config
		if fields.has("rule"):
			var rule: Dictionary = fields["rule"]
			return rule
	return {}


## Whether bags leave there only while the way ahead is full.
static func is_when_full(rule: Dictionary) -> bool:
	return rule.get("full", false)


## A few letters for the sign above the part.
static func short(airport: Airport, rule: Dictionary) -> String:
	match str(rule.get("by", "none")):
		"none" when is_when_full(rule):
			return _tr("RULE_EVERYBODY")
		"flight":
			return _codes(airport, rule)
		"gate":
			var gates: PackedStringArray = PackedStringArray()
			for stand: int in Fields.list(rule, "gates"):
				gates.append(Doors.short(airport, stand))
			return _tr("RULE_GATES").format({"gates": ", ".join(gates)})
		"airline":
			return str(airport.airlines[rule["airline"]]["name"])
		"class":
			return _tr("RULE_PRIORITY" if rule["class"] == "priority" else "RULE_STANDARD")
		"kind":
			return _tr(KIND_KEYS[str(rule["kind"])])
		"status":
			return _tr(STATUS_KEYS[str(rule["status"])])
		"marked":
			return _tr("RULE_MARKED")
		"time_left":
			return "< %d s" % Fields.whole(rule, "seconds")
	return "?"


## A whole sentence for the panel.
static func sentence(airport: Airport, rule: Dictionary) -> String:
	var is_blank: bool = rule.get("by", "none") == "none" and not is_when_full(rule)
	if is_blank or _is_empty(rule):
		return _tr("RULE_SENTENCE_NONE")
	var except: bool = rule.get("except", false)
	if is_when_full(rule):
		var when_full: String = _tr("RULE_SENTENCE_FULL_EXCEPT" if except else "RULE_SENTENCE_FULL")
		return when_full.format({"what": short(airport, rule)})
	var pattern: String = _tr("RULE_SENTENCE_EXCEPT" if except else "RULE_SENTENCE")
	return pattern.format({"what": short(airport, rule)})


## The same for the pointer: a long list of flights in lines that the eye can follow.
static func in_lines(airport: Airport, rule: Dictionary) -> String:
	var words: PackedStringArray = sentence(airport, rule).split(", ")
	var lines: PackedStringArray = PackedStringArray()
	for first: int in range(0, words.size(), A_LINE):
		lines.append(", ".join(words.slice(first, first + A_LINE)))
	return ",\n".join(lines)


## Whether a rule that lists things lists none.
static func _is_empty(rule: Dictionary) -> bool:
	match str(rule.get("by", "none")):
		"flight":
			return Fields.list(rule, "flights").is_empty()
		"gate":
			return Fields.list(rule, "gates").is_empty()
	return false


static func _codes(airport: Airport, rule: Dictionary) -> String:
	var codes: PackedStringArray = PackedStringArray()
	for flight: int in Fields.list(rule, "flights"):
		codes.append(str(airport.flight_defs[flight]["code"]))
	return ", ".join(codes)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
