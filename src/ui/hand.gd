class_name Hand
extends RefCounted
## What the player's hand holds and what it would do where it points. The game writes it, the
## interface reads it and says what the player wants to hold instead.

## What it holds is another thing now.
signal changed
## What it would do is another thing now: price, count, reason.
signal moved
## An answer to a click, for a moment.
signal answered(text: String, is_bad: bool)

signal part_wanted(kind: String)
## One of ERASE, COPY, or NOTHING to put everything away.
signal tool_wanted(tool: StringName)
signal undo_wanted
signal redo_wanted

const NOTHING: StringName = &""
const PART: StringName = &"part"
const ERASE: StringName = &"erase"
const COPY: StringName = &"copy"
const STAMP: StringName = &"stamp"

## What one takes first from a group, where that is not its first part.
const FIRST: Dictionary[StringName, String] = {&"sorting": "diverter"}

var tool: StringName = NOTHING
## Name of the part it holds.
var kind: String = ""
## Money it would take, less than nothing when some comes back.
var cost: int = 0
var count: int = 0
## Why it cannot be done, in words. Empty when it can.
var problem: String = ""
## What else is to be known about it, in words: where a belt ends, what it turns around.
var remark: String = ""
## With empty hands: what is wrong with the thing below, or what leaves there.
var sight: String = ""
var is_sight_bad: bool = false
## The words belong above the pointer, because what they are about lies below it.
var is_above: bool = false

## The part taken last, by group.
var _last: Dictionary[StringName, String] = {}


func hold(new_tool: StringName, new_kind: String) -> void:
	if new_tool == tool and new_kind == kind:
		return
	tool = new_tool
	kind = new_kind
	changed.emit()


func is_empty() -> bool:
	return tool == NOTHING


## The part a press on a group takes.
func part_of(group: PartGroup) -> PartForSale:
	for wanted: String in [_last.get(group.id, ""), FIRST.get(group.id, "")]:
		var part: PartForSale = group.part_of(wanted)
		if part != null:
			return part
	return group.parts[0]


func take(part: PartForSale, group: PartGroup) -> void:
	_last[group.id] = part.kind
	part_wanted.emit(part.kind)


func put_away() -> void:
	tool_wanted.emit(NOTHING)


## Takes a tool, or puts it away when the hand holds it already.
func toggle(wanted: StringName) -> void:
	tool_wanted.emit(NOTHING if tool == wanted else wanted)
