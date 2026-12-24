class_name GiftNow
extends RefCounted
## Something that may come along to a new airport.

var kind: String = ""
var title: String = ""
var story: String = ""
var picture: Texture2D
var cost: int = 0
var is_taken: bool = false
var is_possible: bool = false
## What can never be built there once this one stands, in words.
var loss: String = ""
