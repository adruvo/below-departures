class_name SoloPlayer
extends AudioStreamPlayer
## Plays something of the band once: a phrase of the night, or the ending. It can be asked to leave.

const LEAVE_SECONDS: float = 1.5
const SILENT: float = -60.0

var _leaving: Tween


func _init() -> void:
	bus = SoundBuses.MUSIC


func perform(what: AudioStream) -> void:
	if _leaving != null:
		_leaving.kill()
		_leaving = null
	var alone: AudioStreamOggVorbis = what as AudioStreamOggVorbis
	if alone != null:
		alone.loop = false
	stream = what
	volume_db = 0.0
	play()


func leave() -> void:
	if not playing or _leaving != null:
		return
	_leaving = create_tween()
	_leaving.tween_property(self, "volume_db", SILENT, LEAVE_SECONDS)
	_leaving.tween_callback(stop)
