class_name Letter
extends RefCounted
## A contract that an airline offers.

var id: String = ""
var title: String = ""
var story: String = ""
## Who speaks for it. "" and null where nobody has a name.
var person: String = ""
var says: String = ""
var picture: Texture2D
## Set where two people want the same slot: who gets it when this one is signed.
var person_id: String = ""
## What it wishes beside the bags, "" for nothing.
var wish: String = ""
var wish_rule: String = ""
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
## What else there is to know: who makes room for it, that it asks once more.
var notes: PackedStringArray = []
## Only so many good days pay in full, 0 for all of them.
var full_days: int = 0
var reward: int = 0
var target: int = 0
var stamps: int = 0
## Whether it was on target on the last day. Only of a signed one.
var is_met: bool = false
## Signed, but no day has tried it yet.
var is_new: bool = false
