class_name PartGroup
extends RefCounted
## Parts that belong together, under one key of the tool case.

var id: StringName
## 1 for the first key. A group keeps it for the whole career.
var number: int = 0
var parts: Array[PartForSale] = []


func title() -> String:
	return "GROUP_" + String(id).to_upper()


func part_of(kind: String) -> PartForSale:
	for part: PartForSale in parts:
		if part.kind == kind:
			return part
	return null
