class_name TillNow
extends RefCounted
## What is in the till, and how far the airport is on the way to its goal.

var money: int = 0
var stamps: int = 0
## Contracts on target, and how many of them the airport needs.
var met: int = 0
var goal: int = 0
var is_endless: bool = false
## Whether there is anything to build besides parts.
var has_works: bool = false
