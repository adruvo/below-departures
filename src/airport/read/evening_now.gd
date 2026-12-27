class_name EveningNow
extends RefCounted
## What tonight is about, by the calendar of the airport.

var title: String = ""
var story: String = ""
## The same planes again. The player may ask for news all the same.
var is_quiet: bool = false
## Contracts that ended with the last day, because too many bad ones came one after the other.
var gave_up: PackedStringArray = []
## Contracts whose airlines took their planes home tonight, content.
var left: PackedStringArray = []
## Parts that somebody brings along.
var parts: PackedStringArray = []
## Planes that fly tomorrow whatever the player signs, and those that come for this one day only.
var flying: Array[FlightNow] = []
var guests: PackedStringArray = []
## What somebody has heard of a thing that could be found here, empty on most evenings.
var rumour: String = ""
