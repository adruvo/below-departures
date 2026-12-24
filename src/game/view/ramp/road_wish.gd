class_name RoadWish
extends RefCounted
## What somebody wants of the road, see RoadBook.find.

var owner: int
var start: float
var far: float
var half: float
## It sets off between these two, and the road was free for it that long before.
var earliest: float
var latest: float
var before: float = 0.0
## Room behind it that it needs in that time too.
var behind: float = 0.0
## It arrives no sooner than this and needs its place for so long then.
var not_before: float = 0.0
var after: float = 0.0
## Beats that it may wait on the way at most.
var patience: int = 80
## The way that was found, see RoadBook.find, and when it begins.
var steps: PackedInt32Array
var begins: float
