class_name Port
extends RefCounted
## All that a screen gets: what is, what can be ordered, what the hand holds and what the picture
## shows. Nothing in here knows the simulation or the game around it.

## A page is to be opened: "pause", "contracts", "works", "shelf", "shift",
## "advice" or "blueprints".
signal page_wanted(page: StringName)

var read: AirportReader
var orders: Orders
var hand: Hand = Hand.new()
var stage: Stage = Stage.new()


func _init(airport: Airport) -> void:
	read = AirportReader.new(airport)
	orders = Orders.new(airport)


func open(page: StringName) -> void:
	page_wanted.emit(page)
