class_name ViewMoment
extends RefCounted
## What every layer of the picture learns once a frame. There is one of it for a whole visit, so
## that a frame makes nothing new.

## Real seconds of this frame, and seconds that passed in the airport.
var delta: float = 0.0
var seconds: float = 0.0
## How fast the airport runs. 0 while it stands still.
var tempo: float = 1.0
## Fields between the camera and what it looks at.
var distance: float = 0.0
## The floor on show, see Floors.
var floor: int = 0
## 1 at noon and 0 at night, and 1 while the sun is low.
var day: float = 1.0
var dusk: float = 0.0
## How far the light of the sun moves over the ground for every field it falls, towards the sun.
var sun_way: Vector2 = Vector2.ZERO
var is_foggy: bool = false
