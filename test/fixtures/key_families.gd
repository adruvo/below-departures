class_name KeyFamilies
extends RefCounted
## Every text whose key is put together while the game runs, and out of what. Whoever adds such a
## text to the source has to say here what may stand in the gap; the content and the enums of the
## rules fill it.

const RULES: String = "res://native/sim/src/"
## These end with a word that the script itself writes down, or ask the table before they speak.
const BY_THEMSELVES: PackedStringArray = [
	"ACTION_",
	"AT_",
	"TO_",
	"BAG_",
	"CAUSE_%sGATE",
	"CAUSE_%sTHEIR_GATE",
	"CHANGED_",
	"CODE_HOLDS_",
	"CODE_PROBLEM_",
	"CODE_TITLE_",
	"CODE_USE_",
	"EFFECT_",
	"FLIGHT_",
	"GROUP_",
	"HOLD_SENTENCE_",
	"PACKING_",
	"PACKING_%s_TEXT",
	"SETTINGS_TAB_",
	"TIP_MEDAL_",
	"TIP_QUIET_",
	"TOOL_",
]

## Every airport of the content, never a list by hand.
var airports: PackedStringArray = Catalog.airports()

var _maps: Dictionary[String, Dictionary] = {}
var _calendars: Dictionary[String, Dictionary] = {}


func _init() -> void:
	for id: String in airports:
		_maps[id] = _read("airports/%s.json" % id)
		if has_calendar(id):
			_calendars[id] = _read("evenings/%s.json" % id)


static func has_calendar(id: String) -> bool:
	return FileAccess.file_exists("res://content/evenings/%s.json" % id)


## The airports that are played by evenings.
static func with_calendar() -> PackedStringArray:
	return PackedStringArray(Array(Catalog.airports()).filter(has_calendar))


## The beginning as it stands in the source, and all whole keys.
func all() -> Dictionary[String, PackedStringArray]:
	var ids: PackedStringArray = airports
	var parts: PackedStringArray = PartCatalog.kinds()
	var contracts: PackedStringArray = _of_all("contracts")
	var works: Array[Dictionary] = _things("works")
	var people: PackedStringArray = _staff()
	var finds: Dictionary = _read("keepsakes.json")
	var owned: PackedStringArray = _where(
		finds, func(find: Dictionary) -> bool: return find.has("owner")
	)
	var found: Dictionary[String, PackedStringArray] = {
		"ADVICE_": _keys("ADVICE_%s", _enum("cause/advice.rs", "Idea")),
		"AIRPORT_": _keys("AIRPORT_%s", ids),
		"AIRPORT_%s_TEXT": _keys("AIRPORT_%s_TEXT", ids),
		"ANNOUNCE_%s_%s": _announcements(),
		"CALL_": _calls(),
		"CAUSE_": _keys("CAUSE_%s", _enum("cause/mod.rs", "Cause")),
		"CONTRACT_": _keys("CONTRACT_%s", contracts),
		"CONTRACT_%s_TEXT": _keys("CONTRACT_%s_TEXT", contracts),
		"ERROR_": _keys("ERROR_%s", _enum("command.rs", "CommandError")),
		"EVENING_": _keys("EVENING_%s", _cards()),
		"EVENING_%s_TEXT": _keys("EVENING_%s_TEXT", _cards()),
		"FINALE_%s_%s": _guests(),
		"GOAL_TEXT_": _keys("GOAL_TEXT_%s", ids),
		"KEEPSAKE_": _keys("KEEPSAKE_%s_LABEL", finds.keys()) + _keys("KEEPSAKE_%s_OWNER", owned),
		"KEEPSAKE_%s_HINT": _keys("KEEPSAKE_%s_HINT", finds.keys()),
		"LETTER_AGAIN_": _letters_again(),
		"MEDAL_": _keys("MEDAL_%s", ReportBook.MEDALS),
		"MEDAL_%s_TIP": _keys("MEDAL_%s_TIP", ReportBook.MEDALS),
		"MODEL_": _keys("MODEL_%s", _boards()),
		"NEED_": _keys("NEED_%s", ContractText.DEMANDING),
		"PART_": _keys("PART_%s", parts),
		"PART_%s_TEXT": _keys("PART_%s_TEXT", parts),
		"PERSON_": _keys("PERSON_%s", people + _signers()),
		"PERSON_%s_SAYS": _keys("PERSON_%s_SAYS", people + _signers()),
		"PERSON_%s_DOES": _keys("PERSON_%s_DOES", people),
		"PERSON_%s_JOB": _keys("PERSON_%s_JOB", people),
		"PERSON_%s_POINT": _keys("PERSON_%s_POINT", people),
		"PIECE_": _keys("PIECE_%s", _pieces()),
		"PIECE_%s_JOB": _keys("PIECE_%s_JOB", _pieces()),
		"REPAIR_": _keys("REPAIR_%s", _enum("cause/mod.rs", "Cause")),
		"RIBBON_%s_%s": _ribbons(),
		"SLIP_": _keys("SLIP_%s", _enum("wish/verdict.rs", "Slip")),
		"TIP_": _keys("TIP_FIRST_%s", ids.slice(1)),
		"TROUBLE_": _keys("TROUBLE_%s", _troubles()),
		"TROUBLE_%s_ANSWER": _keys("TROUBLE_%s_ANSWER", _troubles()),
		"WISH_": _wishes(),
		"WORK_": _keys("WORK_%s", _ids(works)),
		"WORK_%s_TEXT": _keys("WORK_%s_TEXT", _ids(works.filter(_is_building))),
		"WORKS_CHOICE_": _keys("WORKS_CHOICE_%s", _choices(works)),
	}
	return found


## Every beginning of a key that the source goes on writing.
static func in_source(text: String) -> PackedStringArray:
	var found: Dictionary[String, bool] = {}
	var plus: RegEx = RegEx.create_from_string('"([A-Z][A-Z0-9_]*_)" ?\\+')
	var gap: RegEx = RegEx.create_from_string('"([A-Z][A-Z0-9_]*_%s[A-Z0-9_%s]*)"')
	for pattern: RegEx in [plus, gap]:
		for hit: RegExMatch in pattern.search_all(text):
			found[hit.get_string(1)] = true
	return PackedStringArray(found.keys())


func _guests() -> PackedStringArray:
	var keys: PackedStringArray = []
	for word: String in ["KEPT", "MISSED", "CAME", "FEW"]:
		keys += _keys("FINALE_%s_" + word, airports)
	return keys


func _ribbons() -> PackedStringArray:
	var ids: PackedStringArray = []
	for incident: Dictionary in _incidents():
		for effect: Dictionary in _list(incident, "effects"):
			if effect["do"] == "bring":
				ids.append(str(incident["id"]))
	var keys: PackedStringArray = []
	for end: String in _enum("incident/effect.rs", "End"):
		keys += _keys("RIBBON_%s_" + end.to_upper(), ids)
	return keys


## What stands on the board: it was not asked and nobody on shift does it.
func _troubles() -> PackedStringArray:
	var ids: PackedStringArray = []
	for incident: Dictionary in _incidents():
		if not incident.has("asks"):
			ids.append(str(incident["id"]))
	return ids


func _calls() -> PackedStringArray:
	var keys: PackedStringArray = []
	for incident: Dictionary in _incidents():
		var asks: Dictionary = _group(incident, "asks")
		if asks.is_empty() or asks.has("all_day"):
			continue
		var key: String = "CALL_" + str(incident["id"]).to_upper()
		keys.append(key)
		for choice: Dictionary in _list(asks, "choices"):
			keys.append(key + "_" + str(choice["id"]).to_upper())
	return keys


## People on shift: whoever can be asked all day.
func _staff() -> PackedStringArray:
	var ids: PackedStringArray = []
	for incident: Dictionary in _incidents():
		if _group(incident, "asks").has("all_day"):
			ids.append(str(incident["id"]))
	return ids


## Whoever signs a letter: the airline of its first flight, or the guest.
func _signers() -> PackedStringArray:
	var ids: Dictionary[String, bool] = {}
	var airlines: Dictionary = _read("airlines.json")
	for id: String in _calendars:
		for flight: Dictionary in _list(_maps[id], "flights"):
			if _group(airlines, str(flight["airline"])).has("person"):
				ids[str(flight["airline"])] = true
		for card: Dictionary in _all_cards(id):
			for person: Dictionary in _list(_group(card, "letter"), "people"):
				ids[str(person["id"])] = true
	return PackedStringArray(ids.keys())


## Every incident there is, with its ID: those of all airports, of single ones and of the stories.
func _incidents() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var sources: Array[Dictionary] = [_read("incidents.json")]
	for id: String in _maps:
		sources.append(_group(_maps[id], "incidents"))
	for source: Dictionary in sources:
		for id: String in source:
			found.append(_group(source, id).merged({"id": id}))
	var stories: Dictionary = _read("stories.json")
	for story: String in stories:
		for part: String in _group(stories, story):
			var id: String = "%s_%s" % [story, part]
			found.append(_group(_group(stories, story), part).merged({"id": id}))
	return found


func _cards() -> PackedStringArray:
	var ids: PackedStringArray = ["quiet", "last_letters"]
	for id: String in _calendars:
		ids += _ids(_all_cards(id))
	return ids


func _all_cards(id: String) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	cards.assign(_list(_calendars[id], "evenings") + _list(_calendars[id], "reserve"))
	return cards


func _wishes() -> PackedStringArray:
	var kinds: Dictionary[String, bool] = {}
	for id: String in _calendars:
		_find_wishes(_calendars[id], kinds)
	return PackedStringArray(kinds.keys())


## The title and the whole sentence, see [method WishText.rule].
func _find_wishes(from: Variant, kinds: Dictionary[String, bool]) -> void:
	if from is Array:
		var items: Array = from
		for item: Variant in items:
			_find_wishes(item, kinds)
	elif from is Dictionary:
		var fields: Dictionary = from
		for key: String in fields:
			if key in ["wish", "or"] and fields[key] is Dictionary:
				var wish: Dictionary = fields[key]
				var title: String = "WISH_" + str(wish["kind"]).to_upper()
				kinds[title] = true
				if wish.has("pushes"):
					kinds[title + ("_RULE_ONCE" if Fields.whole(wish, "pushes") > 0 else "_RULE_NEVER")] = true
				elif not wish.has("contract"):
					kinds[title + "_RULE"] = true
			else:
				_find_wishes(fields[key], kinds)


## Whoever may write again, with both wishes, but not at a crossroads.
func _letters_again() -> PackedStringArray:
	var keys: PackedStringArray = ["LETTER_AGAIN_PLAIN"]
	for id: String in _calendars:
		var forks: PackedStringArray = []
		for card: Dictionary in _all_cards(id):
			var letter: Dictionary = _group(card, "letter")
			if letter.has("people"):
				forks.append(str(_list(letter, "contracts")[0]))
		for contract: Dictionary in _list(_maps[id], "contracts"):
			if str(contract["id"]) in forks:
				continue
			var again: Dictionary = _group(_group(_calendars[id], "again"), str(contract["id"]))
			for turn: Variant in [null, "other"] if again.has("or") else [null]:
				keys.append(ContractBook.again_key(str(contract["id"]), turn))
	return keys


func _announcements() -> PackedStringArray:
	var keys: PackedStringArray = []
	var spoken: Dictionary = _read("announcements.json")
	for id: String in spoken:
		keys += _keys("ANNOUNCE_%s_%%s" % id.to_upper(), _group(spoken, id).keys())
	return keys


func _pieces() -> PackedStringArray:
	var ids: Dictionary[String, bool] = {}
	for id: String in _maps:
		for piece: String in _group(_maps[id], "upstairs"):
			ids[piece] = true
	return PackedStringArray(ids.keys())


func _boards() -> PackedStringArray:
	var ids: PackedStringArray = []
	for drawer: Dictionary in _list(_read("boards.json"), "drawers"):
		ids += PackedStringArray(_list(drawer, "boards"))
	return ids


func _things(list: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: String in _maps:
		found.append_array(_list(_maps[id], list))
	return found


func _of_all(list: String) -> PackedStringArray:
	return _ids(_things(list))


## A colour for the house is only shown.
static func _is_building(work: Dictionary) -> bool:
	return not _group(work, "gives").has("livery")


static func _choices(works: Array[Dictionary]) -> PackedStringArray:
	var ids: PackedStringArray = []
	for work: Dictionary in works:
		if work.has("choice"):
			ids.append(str(work["choice"]))
	return ids


static func _ids(things: Array[Dictionary]) -> PackedStringArray:
	return PackedStringArray(things.map(func(thing: Dictionary) -> String: return thing["id"]))


static func _where(from: Dictionary, is_meant: Callable) -> PackedStringArray:
	return PackedStringArray(
		from.keys().filter(func(id: String) -> bool: return is_meant.call(from[id]))
	)


## The variants of an enum of the rules as they are written to the outside.
static func _enum(file: String, title: String) -> PackedStringArray:
	var text: String = FileAccess.get_file_as_string(RULES + file)
	var from: int = text.find("pub enum %s {" % title)
	assert(from >= 0, title)
	var body: String = text.substr(from, text.find("\n}", from) - from)
	var names: PackedStringArray = []
	for hit: RegExMatch in RegEx.create_from_string("\\n    ([A-Z]\\w*)").search_all(body):
		names.append(hit.get_string(1).to_snake_case())
	return names


static func _group(from: Dictionary, key: String) -> Dictionary:
	return from.get(key, {})


static func _list(from: Dictionary, key: String) -> Array:
	return from.get(key, [])


static func _keys(pattern: String, ids: PackedStringArray) -> PackedStringArray:
	var keys: PackedStringArray = []
	for id: String in ids:
		keys.append(pattern % id.to_upper())
	return keys


static func _read(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://content/" + file))
