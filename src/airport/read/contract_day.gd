class_name ContractDay
extends RefCounted
## How a contract went on the last day.

var title: String = ""
var percent: int = 0
var target: int = 0
var is_met: bool = false
## Stamps it gave today.
var stamps: int = 0
## What became of its wish, null when it had none.
var wish: WishNow
## What the airline says after days without luck, "" while it says nothing.
var warning: String = ""
## What most of its bags were lost to, "" when it is met or nobody knows.
var reason: String = ""


## What is to be read below it.
func remarks() -> PackedStringArray:
	return Array([reason, warning]).filter(func(words: String) -> bool: return not words.is_empty())
