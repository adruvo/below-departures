class_name CardMeter
extends Label
## How long the graphics card needs for a picture of the game, now and before the last change.

## The card is busy with other things as well. The shortest times are ours.
const FRAMES: int = 40
const SHARE: float = 0.2
## A new picture needs some frames before its times count.
const SETTLE: int = 12
## Differences below this are chance.
const SAME: float = 0.08

var _times: PackedFloat32Array = PackedFloat32Array()
var _skip: int = SETTLE
## Milliseconds, 0 as long as nothing was measured.
var _now: float = 0.0
var _before: float = 0.0


func _init() -> void:
	theme_type_variation = &"PaperStrong"
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _enter_tree() -> void:
	_measure(true)


func _exit_tree() -> void:
	_measure(false)


## Something changed: what was measured is now the old time.
func begin_again() -> void:
	if _now > 0.0:
		_before = _now
	_now = 0.0
	_times.clear()
	_skip = SETTLE


## "4.1 ms for a picture, before 5.6 ms".
static func words(now: float, before: float) -> String:
	if now <= 0.0:
		return TranslationServer.translate("SETTINGS_CARD_WAIT")
	var is_other: bool = before > 0.0 and absf(now - before) > before * SAME
	var key: String = "SETTINGS_CARD_CHANGED" if is_other else "SETTINGS_CARD"
	return TranslationServer.translate(key).format({"now": "%.1f" % now, "before": "%.1f" % before})


func _process(_delta: float) -> void:
	if _skip > 0:
		_skip -= 1
		return
	_times.append(
		RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
	)
	if _times.size() < FRAMES:
		return
	_times.sort()
	_now = _times[int(FRAMES * SHARE)]
	_times.clear()
	# Dummy cards and some drivers tell no time.
	visible = _now > 0.0
	var line: String = words(_now, _before)
	if line != text:
		text = line


func _measure(is_on: bool) -> void:
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), is_on)
