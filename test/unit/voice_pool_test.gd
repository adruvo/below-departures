extends GdUnitTestSuite
## Every rank has voices of its own; who gives way depends on the rank.

var _pool: VoicePool
var _bank: SoundBank


func before() -> void:
	_bank = SoundBank.new()
	_bank.prepare()
	_bank.finish()


func before_test() -> void:
	_pool = auto_free(VoicePool.new())
	add_child(_pool)


func after_test() -> void:
	_pool.stop_all()
	await get_tree().create_timer(0.1).timeout


func _play(sound: StringName, rank: SoundRule.Rank, volume: float = 0.0) -> bool:
	return _pool.play(SoundCue.create(sound, rank, 0.0).with(volume), _bank.pick(sound))


func test_a_hundred_bags_leave_the_alarm_its_voice() -> void:
	for bag: int in 100:
		_play(&"lift", SoundRule.Rank.MACHINE)
	assert_bool(_play(&"alarm", SoundRule.Rank.TROUBLE)).is_true()
	assert_int(_pool.busy_count()).is_less_equal(_pool.most())
	assert_int(_pool.most()).is_equal(32)


func test_the_machine_lets_its_softest_sound_go() -> void:
	var most: int = VoicePool.VOICES[SoundRule.Rank.MACHINE] - VoicePool.SPARE
	for index: int in most:
		assert_bool(_play(&"lift", SoundRule.Rank.MACHINE, -float(index))).is_true()
	assert_bool(_play(&"load", SoundRule.Rank.MACHINE)).is_true()
	assert_int(_pool.busy_count()).is_equal(most + 1)
	_pool.advance()
	assert_int(_pool.busy_count()).is_equal(most)


func test_the_airport_keeps_quiet_before_it_cuts_a_plane() -> void:
	for plane: int in VoicePool.VOICES[SoundRule.Rank.AIRPORT]:
		assert_bool(_play(&"takeoff", SoundRule.Rank.AIRPORT)).is_true()
	assert_bool(_play(&"takeoff", SoundRule.Rank.AIRPORT)).is_false()


func test_the_hand_is_never_refused() -> void:
	for turn: int in 30:
		assert_bool(_play(&"stamp", SoundRule.Rank.HAND)).is_true()
	assert_int(_pool.busy_count()).is_equal(VoicePool.VOICES[SoundRule.Rank.HAND])


func test_every_side_has_its_bus() -> void:
	var machine: SoundRule.Rank = SoundRule.Rank.MACHINE
	assert_str(SoundBuses.bus_for(machine, -1.0)).is_equal("MachineFarLeft")
	assert_str(SoundBuses.bus_for(machine, 0.1)).is_equal("MachineRoom")
	assert_str(SoundBuses.bus_for(SoundRule.Rank.TROUBLE, 0.5)).is_equal("SignalsRight")
	assert_str(SoundBuses.bus_for(SoundRule.Rank.HAND, 0.9)).is_equal("Interface")
	for places: Dictionary in [SoundBuses.MACHINE_PLACES, SoundBuses.SIGNAL_PLACES]:
		for bus: StringName in places.values():
			assert_int(AudioServer.get_bus_index(bus)).is_greater(0)


func test_mono_gives_both_ears_the_same() -> void:
	var capture: AudioEffectCapture = AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0, capture)
	assert_float(await _difference(capture)).is_greater(0.001)
	SoundBuses.set_switch(SoundBuses.MONO, true)
	await get_tree().create_timer(0.3).timeout
	assert_float(await _difference(capture)).is_equal_approx(0.0, 0.00001)
	SoundBuses.set_switch(SoundBuses.MONO, false)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)


## How far left and right are apart at most while something heavy moves on the left.
func _difference(capture: AudioEffectCapture) -> float:
	capture.clear_buffer()
	var cue: SoundCue = SoundCue.create(&"load", SoundRule.Rank.MACHINE, 0.0).with(0.0, -0.9)
	assert_bool(_pool.play(cue, _bank.pick(&"load"))).is_true()
	await get_tree().create_timer(0.5).timeout
	var most: float = 0.0
	var loudest: float = 0.0
	for frame: Vector2 in capture.get_buffer(capture.get_frames_available()):
		most = maxf(most, absf(frame.x - frame.y))
		loudest = maxf(loudest, absf(frame.x))
	assert_float(loudest).is_greater(0.001)
	return most
