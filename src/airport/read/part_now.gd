class_name PartNow
extends RefCounted
## One part that stands, as its label knows it.

var cell: Vector2i
var kind: String = ""
## Keys of the string table.
var title: String = ""
var explanation: String = ""
## What it is sold as, for its picture. Empty for what belongs to the house.
var sold_as: String = ""
## What it takes, what is in it, what came by today.
var numbers: PackedStringArray = PackedStringArray()
## Null for a part that sorts nothing.
var rule: SortRule
## The side that goes first, by name and key of its text. Empty where there is none to choose.
var sides: Dictionary[String, String] = {}
var sides_title: String = ""
var first: String = ""
## Seconds it lets bags go early, -1 where it keeps none.
var lead: int = -1
## Null for a part that holds nothing.
var hold: HoldNow
## Null for a part that hands out nothing by kind.
var order: TowerOrder
var can_flip: bool = false
## It has no other side, but it can be turned where it stands.
var can_turn: bool = false


func can_be_removed() -> bool:
	return not sold_as.is_empty()
