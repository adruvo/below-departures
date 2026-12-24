class_name VoicePool
extends Node
## The players of all short sounds. Every rank has its own, so a hundred bags never take the voice
## of an alarm. When a rank is full, the airport keeps quiet, because a gong that is cut short is
## worse than none; the machine lets its softest sound go; the others let their oldest one go.

const VOICES: Dictionary[SoundRule.Rank, int] = {
	SoundRule.Rank.TROUBLE: 4,
	SoundRule.Rank.HAND: 4,
	SoundRule.Rank.INTERFACE: 4,
	SoundRule.Rank.AIRPORT: 9,
	SoundRule.Rank.MACHINE: 11,
}
## Players of the machine that are kept free, so that the one which gives way can fade.
const SPARE: int = 2
const SILENT: float = -80.0


class Voice:
	extends RefCounted
	var player: AudioStreamPlayer
	## Counts up with every sound: the lowest is the oldest.
	var number: int = 0
	var volume: float = 0.0
	var is_leaving: bool = false


var _voices: Dictionary[SoundRule.Rank, Array] = {}
var _count: int = 0
var _leaving: Array[Voice] = []


func _init() -> void:
	for rank: SoundRule.Rank in VOICES:
		var group: Array[Voice] = []
		for index: int in VOICES[rank]:
			var voice: Voice = Voice.new()
			voice.player = AudioStreamPlayer.new()
			add_child(voice.player)
			group.append(voice)
		_voices[rank] = group


## False when it is not heard, because nothing is unpacked yet or the airport has said enough.
func play(cue: SoundCue, stroke: SoundBank.Stroke) -> bool:
	if stroke.stream == null:
		return false
	var voice: Voice = _voice_for(cue.rank)
	if voice == null:
		return false
	_count += 1
	voice.number = _count
	voice.volume = cue.volume + stroke.gain
	voice.is_leaving = false
	voice.player.stream = stroke.stream
	voice.player.volume_db = voice.volume
	voice.player.pitch_scale = stroke.pitch
	voice.player.bus = SoundBuses.bus_for(cue.rank, cue.pan)
	voice.player.play()
	return true


## Who gives way was turned down a frame ago; the mixer has faded it by now.
func advance() -> void:
	for voice: Voice in _leaving:
		if voice.is_leaving:
			voice.player.stop()
	_leaving.clear()


func stop_all() -> void:
	for rank: SoundRule.Rank in _voices:
		for voice: Voice in _voices[rank]:
			voice.player.stop()


func busy_count() -> int:
	var count: int = 0
	for rank: SoundRule.Rank in _voices:
		count += _busy(rank).size()
	return count


func most() -> int:
	var count: int = 0
	for rank: SoundRule.Rank in VOICES:
		count += VOICES[rank]
	return count


func _busy(rank: SoundRule.Rank) -> Array[Voice]:
	var busy: Array[Voice] = []
	for voice: Voice in _voices[rank]:
		if voice.player.playing:
			busy.append(voice)
	return busy


func _voice_for(rank: SoundRule.Rank) -> Voice:
	var busy: Array[Voice] = _busy(rank)
	if rank == SoundRule.Rank.MACHINE and busy.size() >= VOICES[rank] - SPARE:
		_let_go(busy)
	if busy.size() < VOICES[rank]:
		for voice: Voice in _voices[rank]:
			if not voice.player.playing:
				return voice
	return null if rank == SoundRule.Rank.AIRPORT else _oldest(busy)


func _let_go(busy: Array[Voice]) -> void:
	var softest: Voice = null
	for voice: Voice in busy:
		if voice.is_leaving:
			continue
		if softest == null or voice.volume < softest.volume:
			softest = voice
	if softest == null:
		return
	softest.is_leaving = true
	softest.player.volume_db = SILENT
	_leaving.append(softest)


static func _oldest(busy: Array[Voice]) -> Voice:
	var oldest: Voice = busy[0]
	for voice: Voice in busy:
		if voice.number < oldest.number:
			oldest = voice
	return oldest
