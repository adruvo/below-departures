class_name HallPlace
extends RefCounted
## Somewhere to be in a hall: a seat, or a spot where somebody stands, alone or with others.

## So far in front of a seat nobody touches those who sit beside it.
const TO_SEAT: float = 0.6

var at: Vector2 = Vector2.ZERO
## Where whoever is there looks.
var angle: float = 0.0
## The free field from which people come here.
var approach: Vector2i = Vector2i.ZERO
var is_seat: bool = false
## How much higher than a hip the seat is.
var lift: float = 0.0
## How many stand here together.
var company: int = 1
var guest: Figure


static func seat(where: Vector2, looks: float, height: float) -> HallPlace:
	var place: HallPlace = HallPlace.new()
	place.at = where
	place.angle = looks
	place.lift = maxf(height - Seats.HIP, 0.0)
	place.is_seat = true
	return place


static func spot(where: Vector2, looks: float, together: int = 1) -> HallPlace:
	var place: HallPlace = HallPlace.new()
	place.at = where
	place.angle = looks
	place.company = together
	return place


## Where one stands before sitting down, or turns to a group.
func before() -> Vector2:
	return at + ahead() * TO_SEAT if is_seat else Vector2(approach) + Vector2.ONE * 0.5


## The way somebody looks here.
func ahead() -> Vector2:
	return Vector2.from_angle(-angle)
