class_name KeepsakeNow
extends RefCounted
## A thing on the shelf of the lost and found, or the empty place where it would lie.

enum State { UNHEARD, HEARD, FOUND, RETURNED }

var id: String = ""
var title: String = ""
## What stands on its label, who has it now, or what somebody has heard of it.
var words: String = ""
var picture: Texture2D
var state: State = State.UNHEARD
## Its owner is here and asks for it.
var can_go: bool = false
