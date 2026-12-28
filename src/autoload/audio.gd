extends Node
## The door to everything that is heard. The game says what happened, `desk` decides what is played,
## `music` is the band. Buttons get hover and click sounds automatically. No game rules here.

## Something was said that matters: a translated line, and where it comes from. The picture reaches
## from -1 to 1 in both directions, so anything beyond is out of sight.
signal captioned(line: String, where: Vector2)

const HUSH_SECONDS: float = 0.12
## The band and the machine step back while trouble speaks, and a little longer.
const STEP_BACK_AFTER: float = 0.15
const STEP_BACK_SECONDS: float = 0.06

var music: MusicBox = MusicBox.new()
var desk: SoundDesk = SoundDesk.new()
var bank: SoundBank = SoundBank.new()
var announcer: Announcer = Announcer.new()

var _pool: VoicePool = VoicePool.new()
var _ui_quiet_until_msec: int = 0
var _trouble_left: float = 0.0
var _step_back: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pool)
	# The clock of the music is right before anybody asks for it.
	music.process_priority = -1
	add_child(music)
	music.set_up(desk.book.menu)
	music.enter(desk.stage)
	add_child(announcer)
	bank.prepare()
	get_tree().node_added.connect(_on_node_added)
	Events.setting_changed.connect(_on_setting_changed)
	_on_setting_changed(&"machine_sound")


func _process(delta: float) -> void:
	if not bank.is_ready():
		return
	announcer.advance(delta)
	desk.keep_time(music.chart, music.clock.seconds)
	_pool.advance()
	for cue: SoundCue in desk.advance(delta):
		_pool.play(cue, bank.pick(cue.sound, cue.note))
	_trouble_left -= delta
	var goal: float = 1.0 if _trouble_left > 0.0 else 0.0
	if not is_equal_approx(_step_back, goal):
		_step_back = lerpf(_step_back, goal, 1.0 - exp(-delta / STEP_BACK_SECONDS))
		SoundBuses.step_back(_step_back)


func _exit_tree() -> void:
	bank.finish()


## From now on it sounds like this airport.
func enter(airport_id: String) -> void:
	desk.stage = desk.book.stage(airport_id)
	desk.forget()
	SoundBuses.build_room(desk.stage.room)
	music.enter(desk.stage)
	announcer.enter(airport_id)


## A voice in the hall, one of the kinds of [Announcer], with its words on the screen.
func announce(kind: String, words: Dictionary = {}) -> void:
	var seconds: float = announcer.announce(kind)
	if seconds <= 0.0:
		return
	_trouble_left = maxf(_trouble_left, seconds)
	var line: String = tr(announcer.line(kind)).format(words)
	if kind != Announcer.TROUBLE:
		play(&"attention", Vector2.ZERO, {"line": line})
	else:
		captioned.emit(tr("CAPTION_ATTENTION").format({"line": line}), Vector2.ZERO)
	# Nobody understands this language, so its words are shown even to those who want no captions.
	if not Settings.data.captions:
		Events.toast_requested.emit(line)


## How long a sound of this airport lasts.
func seconds_of(sound: StringName) -> float:
	return bank.seconds(desk.stage.recording(sound))


## `where` in the picture as in `captioned`; `words` fill the caption, and an `ending` among them
## picks another one.
func play(
	sound: StringName, where: Vector2 = Vector2.ZERO, words: Dictionary = {}, louder: float = 0.0
) -> void:
	var rule: SoundRule = desk.book.rules[sound]
	if rule.rank == SoundRule.Rank.INTERFACE and Time.get_ticks_msec() < _ui_quiet_until_msec:
		return
	if not desk.say(sound, clampf(where.x, -1.0, 1.0), louder):
		return
	if rule.rank == SoundRule.Rank.TROUBLE:
		var seconds: float = STEP_BACK_AFTER
		seconds += bank.seconds(sound) if not rule.is_phrase() else 1.0
		_trouble_left = maxf(_trouble_left, seconds)
	if not rule.caption.is_empty():
		captioned.emit(tr(rule.caption + str(words.get("ending", ""))).format(words), where)


## Ends every sound, and waits until the mixer has let go of it. What still plays when the engine
## goes down is never freed.
func hush() -> void:
	bank.finish()
	desk.forget()
	music.stop()
	announcer.enter("")
	for player: Node in get_tree().root.find_children("*", "", true, false):
		if player is AudioStreamPlayer or player is AudioStreamPlayer3D:
			player.call(&"stop")
	await get_tree().create_timer(HUSH_SECONDS, true, false, true).timeout


## Silences the interface briefly, used when a screen moves focus by itself.
func quiet_ui(seconds: float = 0.15) -> void:
	_ui_quiet_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


## Short sounds that play in this moment.
func voices() -> int:
	return _pool.busy_count()


func _on_setting_changed(_key: StringName) -> void:
	desk.has_tones = Settings.data.machine_sound == SettingsData.MachineSound.TONES


func _on_node_added(node: Node) -> void:
	# A button that only moves to another parent has its sounds already.
	if node is BaseButton and not (node as BaseButton).pressed.is_connected(play):
		var button: BaseButton = node
		button.focus_entered.connect(play.bind(&"ui_hover"))
		button.mouse_entered.connect(play.bind(&"ui_hover"))
		button.pressed.connect(play.bind(&"ui_click"))
