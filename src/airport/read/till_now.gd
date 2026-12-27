class_name TillNow
extends RefCounted
## What is in the till, and how far the airport is on the way to its goal.

var money: int = 0
var stamps: int = 0
## Contracts on target, and how many of them the airport needs.
var met: int = 0
var goal: int = 0
var is_endless: bool = false
## Whether there is anything to build besides parts yet.
var has_works: bool = false
## The building work the money is meant for, "" for none, and what it costs.
var saving: String = ""
var saving_id: String = ""
var saving_cost: int = 0


func has_saved_up() -> bool:
	return not saving.is_empty() and money >= saving_cost
