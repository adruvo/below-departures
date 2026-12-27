class_name PartOffer
extends RefCounted
## Parts that a stamp buys together.

## Its place in the airport file.
var group: int = 0
var kinds: PackedStringArray = []
## How many bags it takes or holds, "" where nobody has to know.
var rate: String = ""
