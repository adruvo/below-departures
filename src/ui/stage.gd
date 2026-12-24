class_name Stage
extends RefCounted
## What the picture of the airport shows and how fast it runs. The game writes it, the interface
## reads it and asks for something else.

signal changed

signal pause_wanted
signal speed_wanted(level: int)
signal ahead_wanted
## The day is to begin.
signal open_wanted
signal overlay_wanted(overlay: StringName)
signal floor_wanted
signal place_wanted(cell: Vector2i)
## The pointer rests on a flight, -1 when it left. Its hall and its gate light up.
signal flight_pointed(flight: int)
signal flight_wanted(flight: int)
## A flight hangs at the pointer, which is here. Whoever listens writes [member gate_there].
signal carried_to(flight: int, at: Vector2)
signal put_down

const MIDDLE: Vector2 = Vector2(0.5, 0.5)
const HEAT: StringName = &"heat"
const LATE: StringName = &"late"
const SPEEDS: PackedInt32Array = [1, 2, 4, 8, 16]
## As fast as the highest speed runs while bags stand still.
const WHEN_STUCK: int = 8

var is_paused: bool = false
## Place in SPEEDS.
var level: int = 0
var is_running_ahead: bool = false
var is_stuck: bool = false
var overlay: StringName = &""
var floor: int = 0
var floors: int = 1
## The gate in the hall below a carried flight, -1 when there is none near.
var gate_there: int = -1
## Where on the screen the part stands whose label is open.
var part_at: Vector2 = Vector2.ZERO
## A place that a page speaks about, and where on the screen it is.
var marked: Vector2i = Floors.NOWHERE
var marked_at: Vector2 = Vector2.ZERO
## Where in the picture a place comes that somebody wants to see, as a share of it. A page that
## covers one side asks for the other.
var eye: Vector2 = MIDDLE
## The same for the field a note speaks about.
var hint_at: Vector2 = Vector2.ZERO
## The points of the screen where parts of the machine stand near this one.
var parts_near: Callable = func(_at: Vector2) -> PackedVector2Array: return []


## Written in every frame, but only a new thing is told.
func show_pace(paused: bool, new_level: int, is_ahead: bool, stuck: bool = false) -> void:
	var is_same_way: bool = is_ahead == is_running_ahead and stuck == is_stuck
	if paused == is_paused and new_level == level and is_same_way:
		return
	is_stuck = stuck
	is_paused = paused
	level = new_level
	is_running_ahead = is_ahead
	changed.emit()


func show_overlay(name: StringName) -> void:
	overlay = name
	changed.emit()


func show_floor(new_floor: int) -> void:
	floor = new_floor
	changed.emit()
