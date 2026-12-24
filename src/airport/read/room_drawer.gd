class_name RoomDrawer
extends RefCounted
## A drawer of the Model Room with its boards.

var boards: Array[BoardCard] = []
var is_open: bool = false
## Boards of it that are solved.
var solved: int = 0
## Boards of the drawer before that are still to be solved, 0 when that is enough.
var missing: int = 0
## The airport a career has to come to, "" when one has.
var airport: String = ""
