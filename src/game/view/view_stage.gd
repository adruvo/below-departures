class_name ViewStage
extends RefCounted
## What the layers of a picture share: the airport they show, its look, the ground that is taken.

## A landmark stands now. These are its things, for whoever has to make room.
signal landmark_built(things: Array)
## Something of the player stands on this ground of a hall for people now.
signal ground_taken(area: Rect2)

var airport: Airport
var look: AirportLook
## Through which everything is seen. Null for a layer that is looked at alone.
var rig: CameraRig
## What stands around on the floor of the hall.
var decor: DecorView
## The ground under everything that people walk around, seen from above: in the departures hall and
## in a hall in the south.
var taken_upstairs: Array[Rect2] = []
var taken_south: Array[Rect2] = []
## Where one can sit there.
var seats_upstairs: Array[HallPlace] = []
var seats_south: Array[HallPlace] = []


static func of(shown: Airport, furnished: DecorView = null) -> ViewStage:
	var stage: ViewStage = ViewStage.new()
	stage.airport = shown
	stage.look = AirportLook.of(shown.id)
	stage.decor = furnished
	return stage


## The ground of every single thing of a landmark.
func areas_of(things: Array) -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for thing: Dictionary in things:
		areas.append(SceneryView.area_of(thing, airport.size.x))
	return areas
