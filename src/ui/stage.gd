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
