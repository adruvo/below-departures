class_name EveningNow
extends RefCounted
## What tonight is about, by the calendar of the airport.

## What kind of evening it is, in a word or two.
var headline: String = ""
var title: String = ""
var story: String = ""
## The same planes again. The player may ask for news all the same.
var is_quiet: bool = false
## Contracts whose airlines took their planes home tonight, content.
var left: PackedStringArray = []
## Parts that somebody brings along.
var parts: PackedStringArray = []
## What somebody has heard of a thing that could be found here, empty on most evenings.
var rumour: String = ""
