class_name Letter
extends RefCounted
## A contract that an airline offers.

var id: String = ""
var title: String = ""
var story: String = ""
var airline: String = ""
var color: Color
var ink: Color
## The symbol of its first flight.
var symbol: int = 1
var flights: Array[FlightNow] = []
var bags: int = 0
## When its planes leave, and the halls its bags come down in.
var leaves: String = ""
var halls: String = ""
## What its bags cannot stand, or what has to be bought first.
var catches: PackedStringArray = []
var reward: int = 0
var target: int = 0
var stamps: int = 0
## Whether it was on target on the last day. Only of a signed one.
var is_met: bool = false
## Signed, but no day has tried it yet.
var is_new: bool = false
