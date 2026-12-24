class_name ContractDay
extends RefCounted
## How a contract went on the last day.

var title: String = ""
var percent: int = 0
var target: int = 0
var is_met: bool = false
## Stamps it gave today.
var stamps: int = 0
## What the airline says after days without luck, "" while it says nothing.
var warning: String = ""
