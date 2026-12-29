class_name PartShop
extends RefCounted
## What the tool case holds: the parts for sale, in groups that keep their number for the whole
## career. A group nothing of which is unlocked yet is not there.

const GROUPS: Dictionary[StringName, Array] = {
	&"belts": ["belt", "fast_belt", "express_belt", "crossing"],
	&"sorting": ["reader", "diverter", "splitter"],
	&"security": ["scanner", "second_look", "big_scanner"],
	&"waiting": ["store", "tower", "hold_bar", "box_machine"],
	&"loop": ["sorter_track", "sorter_exit", "foil_wrapper"],
	&"ways": ["lift", "spiral", "goods_lift", "cart_start"],
	&"lost": ["lost_found"],
}

var groups: Array[PartGroup] = []

var _airport: Airport
var _open: Array = []


func _init(airport: Airport) -> void:
	_airport = airport


## Looks what is unlocked and what it costs now. Says whether the groups are others than before.
func look(is_all: bool, money: int) -> bool:
	var is_new: bool = false
	if is_all:
		var open: Array = Fields.list(_airport.sim.books(), "parts")
		is_new = open != _open
		if is_new:
			offer(open)
	for group: PartGroup in groups:
		for part: PartForSale in group.parts:
			if is_all:
				part.price = PartCatalog.price(_airport, part.kind)
				part.left = _airport.sim.left_of(PartCatalog.index_of(part.kind))
			part.is_affordable = part.price <= money
	return is_new


func has_part(kind: String) -> bool:
	return part_of(kind) != null


func part_of(kind: String) -> PartForSale:
	for group: PartGroup in groups:
		var part: PartForSale = group.part_of(kind)
		if part != null:
			return part
	return null


func group_of(kind: String) -> PartGroup:
	for group: PartGroup in groups:
		if group.part_of(kind) != null:
			return group
	return null


## The group with this key, null while there is none.
func group_number(number: int) -> PartGroup:
	for group: PartGroup in groups:
		if group.number == number:
			return group
	return null


## Puts these parts into their groups.
func offer(open: Array) -> void:
	_open = open
	groups.clear()
	var number: int = 0
	for id: StringName in GROUPS:
		number += 1
		var group: PartGroup = PartGroup.new()
		group.id = id
		group.number = number
		for kind: String in GROUPS[id]:
			if _open.has(kind):
				var part: PartForSale = PartForSale.new()
				part.kind = kind
				part.rate = RateText.of_kind(_airport, kind)
				group.parts.append(part)
		if not group.parts.is_empty():
			groups.append(group)
