class_name SoundBuses
extends RefCounted
## The buses of default_bus_layout.tres by name: who goes where, and the switches on them.
##
## Machine: its sounds stand in a room, at five places from left to right; the beds go past it.
## Signals: trouble and the airport, in a hall, at three places. Interface: dry, close to the ear.

const MASTER: StringName = &"Master"
const MUSIC: StringName = &"Music"
const MACHINE: StringName = &"Machine"
const BEDS: StringName = &"Beds"
const SIGNALS: StringName = &"Signals"
const INTERFACE: StringName = &"Interface"
const ANNOUNCEMENTS: StringName = &"Announcements"
const ROOM: StringName = &"MachineRoom"
const HALL: StringName = &"SignalsHall"
## Places from left to right. A sound goes to the nearest one.
const MACHINE_PLACES: Dictionary[float, StringName] = {
	-0.7: &"MachineFarLeft",
	-0.35: &"MachineLeft",
	0.0: ROOM,
	0.35: &"MachineRight",
	0.7: &"MachineFarRight",
}
const SIGNAL_PLACES: Dictionary[float, StringName] = {
	-0.35: &"SignalsLeft",
	0.0: HALL,
	0.35: &"SignalsRight",
}
## Decibels at a slider of 100 percent.
const LEVELS: Dictionary[StringName, float] = {
	MASTER: 0.0,
	MUSIC: -1.0,
	MACHINE: 1.0,
	SIGNALS: 1.5,
	INTERFACE: 0.0,
	ANNOUNCEMENTS: 0.0,
}
## Effects of the master, in their order.
const MONO: int = 0
const QUIET: int = 1
## What the machine and the music give up while trouble speaks.
const STEP_BACK: Dictionary[StringName, float] = {MACHINE: -4.4, MUSIC: -3.1}


static func set_volume(bus: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)) + LEVELS[bus])


static func set_switch(effect: int, enabled: bool) -> void:
	AudioServer.set_bus_effect_enabled(0, effect, enabled)


## How far the others step back, 0 to 1.
static func step_back(share: float) -> void:
	for bus: StringName in STEP_BACK:
		var amplifier: AudioEffectAmplify = _effect(bus)
		amplifier.volume_db = STEP_BACK[bus] * share


static func build_room(room: Dictionary) -> void:
	for bus: StringName in [ROOM, HALL]:
		var reverb: AudioEffectReverb = _effect(bus)
		reverb.room_size = Fields.number(room, "size")
		reverb.damping = Fields.number(room, "damping")
		reverb.wet = Fields.number(room, "wet")


## The bus for a sound of this rank from this side.
static func bus_for(rank: SoundRule.Rank, side: float) -> StringName:
	match rank:
		SoundRule.Rank.MACHINE:
			return _nearest(MACHINE_PLACES, side)
		SoundRule.Rank.TROUBLE, SoundRule.Rank.AIRPORT:
			return _nearest(SIGNAL_PLACES, side)
		_:
			return INTERFACE


static func _nearest(places: Dictionary[float, StringName], side: float) -> StringName:
	var best: float = 0.0
	for place: float in places:
		if absf(place - side) < absf(best - side):
			best = place
	return places[best]


static func _effect(bus: StringName) -> AudioEffect:
	return AudioServer.get_bus_effect(AudioServer.get_bus_index(bus), 0)
