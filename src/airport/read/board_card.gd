class_name BoardCard
extends RefCounted
## A board as it lies in its drawer.

var id: String = ""
## Its number in the room, from 1 on.
var number: int = 0
var title: String = ""
## What is asked, in one sentence.
var request: String = ""
## The best price, room and time in ticks of the player, -1 each before it was solved.
var best: PackedInt32Array = [-1, -1, -1]
var is_solved: bool = false
## The player has asked what is wrong: a small question mark.
var was_told: bool = false
