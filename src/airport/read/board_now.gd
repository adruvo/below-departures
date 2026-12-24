class_name BoardNow
extends RefCounted
## What is on the table of the Model Room at this moment.

## What the parts cost together, and the fields under them. Known all the time.
var price: int = 0
var room: int = 0
## Ticks until the last bag was in its plane, -1 before the board has run and when it is not solved.
var time: int = -1
var is_running: bool = false
## The board has run. It is opened again for the next try, see `ModelTable.again`.
var is_over: bool = false
var is_solved: bool = false
## Bags in their planes, of all.
var delivered: int = 0
var planned: int = 0
## What came of the wish of this board after the run, as in the report of a contract: `outcome`, `kept`,
## `of` and `first`, the first bag that missed it. Empty where nobody wishes anything.
var wish: Dictionary = {}
## Changes that are left at a repair, -1 where nobody counts them.
var changes_left: int = -1
## Nobody says what is wrong with this machine before the player asks.
var is_silent: bool = false
