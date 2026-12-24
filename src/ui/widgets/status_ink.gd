class_name StatusInk
extends RefCounted
## The colour of what a board says about a flight, on something dark.


static func of(tone: FlightStatus.Tone) -> Color:
	match tone:
		FlightStatus.Tone.HURRY:
			return Palette.ALARM
		FlightStatus.Tone.GOOD:
			return Palette.positive()
		FlightStatus.Tone.QUIET:
			return Palette.TEXT_DIM
	return Palette.TEXT
