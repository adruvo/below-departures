class_name ColleagueNow
extends RefCounted
## Somebody who works in the hall: who it is, what they do once a day, and whether they still can.

## What the player has to point at.
enum About { BELT, GATE, HALL }

var id: String = ""
var title: String = ""
var job: String = ""
var says: String = ""
var face: Texture2D
var about: About = About.BELT
## Chosen for tomorrow, or in the hall today.
var is_on: bool = false
## By day: has not been called yet.
var is_waiting: bool = false
