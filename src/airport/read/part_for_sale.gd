class_name PartForSale
extends RefCounted
## A part the player may build now.

var kind: String = ""
var price: int = 0
## How many more of it there may be, -1 for as many as one wants.
var left: int = -1
var is_affordable: bool = true
## "120 bags a minute", empty for what never holds anybody up.
var rate: String = ""


func title() -> String:
	return PartCatalog.title(kind)


func explanation() -> String:
	return PartCatalog.explanation(kind)


func is_to_be_had() -> bool:
	return is_affordable and left != 0
