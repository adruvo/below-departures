class_name LateReason
extends RefCounted
## Why some bags missed their plane, or will.

var bags: int = 0
var title: String = ""


static func read_the_same(some: Array[LateReason], others: Array[LateReason]) -> bool:
	if some.size() != others.size() or some.is_empty():
		return false
	for index: int in some.size():
		if some[index].bags != others[index].bags or some[index].title != others[index].title:
			return false
	return true
