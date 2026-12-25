class_name SortRule
extends RefCounted
## Which bags leave at a part, as a typed thing: one question, and what is chosen for it.

const NONE: StringName = &"none"
const FLIGHT: StringName = &"flight"
const GATE: StringName = &"gate"
const STATUS: StringName = &"status"
const KIND: StringName = &"kind"
const AIRLINE: StringName = &"airline"
const CLASS: StringName = &"class"
const TIME: StringName = &"time_left"
## The bag with the ribbon. There is nothing to choose.
const MARKED: StringName = &"marked"

## Where the simulation keeps the answer to each question.
const FIELDS: Dictionary[StringName, String] = {
	FLIGHT: "flights",
	GATE: "gates",
	STATUS: "status",
	KIND: "kind",
	AIRLINE: "airline",
	CLASS: "class",
	TIME: "seconds",
}
## The switch for `full`, once the player knows it, and its hint.
const FULL_TITLE: String = "SETTING_FULL_AHEAD"
const FULL_HINT: String = "SETTING_FULL_AHEAD_TEXT"
## Questions with more than one answer at a time.
const LISTS: Array[StringName] = [FLIGHT, GATE]

var by: StringName = NONE
## Everything but the chosen ones.
var except: bool = false
## Only while the way ahead is full. Without a question that means everybody.
var full: bool = false
## Flights, gates, or one number of seconds.
var numbers: PackedInt32Array = PackedInt32Array()
## The one answer of a question that has names for answers.
var name: String = ""


static func read(fields: Dictionary) -> SortRule:
	var rule: SortRule = SortRule.new()
	rule.by = StringName(str(fields.get("by", NONE)))
	rule.except = fields.get("except", false)
	rule.full = RuleText.is_when_full(fields)
	if LISTS.has(rule.by):
		for number: int in Fields.list(fields, FIELDS[rule.by]):
			rule.numbers.append(number)
	elif rule.by == TIME:
		rule.numbers = [Fields.whole(fields, FIELDS[TIME])]
	elif rule.by == MARKED:
		rule.numbers = [0]
	elif rule.by != NONE:
		rule.name = str(fields[FIELDS[rule.by]])
	return rule


## As the simulation wants it.
func to_fields() -> Dictionary:
	var fields: Dictionary = {"by": String(by), "except": except}
	if full:
		fields["full"] = true
	if LISTS.has(by):
		fields[FIELDS[by]] = Array(numbers)
	elif by == TIME:
		fields[FIELDS[TIME]] = numbers[0]
	elif FIELDS.has(by):
		fields[FIELDS[by]] = name
	return fields


func is_blank() -> bool:
	return (by == NONE and not full) or (LISTS.has(by) and numbers.is_empty())


func has(option: RuleOption) -> bool:
	if option.by != by:
		return false
	return numbers.has(option.number) if option.name.is_empty() else name == option.name


## The rule after a press on an answer: lists take it in or let it go, other questions have one.
func with(option: RuleOption) -> SortRule:
	var next: SortRule = SortRule.new()
	next.by = option.by
	next.except = except
	next.full = full
	if not option.name.is_empty():
		next.name = option.name
	elif option.by == TIME or option.by == MARKED:
		next.numbers = [option.number]
	else:
		if by == option.by:
			next.numbers = numbers.duplicate()
		var place: int = next.numbers.find(option.number)
		if place >= 0:
			next.numbers.remove_at(place)
		else:
			next.numbers.append(option.number)
			next.numbers.sort()
	return next.when_full(full)


## The same bags, but only while the way ahead is full, or again always.
func when_full(is_full: bool) -> SortRule:
	var next: SortRule = read(to_fields())
	next.full = is_full
	# Nobody chosen means everybody there.
	if is_full and is_blank():
		next.by = NONE
		next.except = false
	return next


func turned_round() -> SortRule:
	var next: SortRule = read(to_fields())
	next.except = not except
	return next
