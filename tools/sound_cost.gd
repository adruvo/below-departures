extends "res://tools/film_stage.gd"
## What the sound costs the main thread in the busiest minute of the last day at Meridian. The parts
## of the sound that work on their own are stopped and driven from here, so that nothing but them is
## on the clock. Prints milliseconds a frame:
##   godot --path . --audio-driver Dummy -- --sound-cost=60 saves=FOLDER [speed=2]

const NIGHT: String = "meridian_16"
## The minute with the most movements, in seconds of the day.
const RUSH: float = 184.0
## The band of Costa Mirage has the most layers there are.
const LARGEST_BAND: String = "costa_mirage"
const WARM_UP: int = 120
const BUDGET_MSEC: float = 0.3
const CHANGE_SECONDS: float = 4.0

## Seconds that are measured, from --sound-cost=60.
var argument: String = "60"

var _parts: Array[Node] = []
var _flow: FlowSound
var _told: float = 0.0
## Milliseconds of every part, frame by frame.
var _of_part: Dictionary[String, PackedFloat32Array] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_driver)
	var speed: int = 0
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("saves="):
			saves = word.trim_prefix("saves=")
		if word.begins_with("speed="):
			speed = word.trim_prefix("speed=").to_int()
	_set_the_stage()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(SoundBuses.MUSIC), false)
	await _open(NIGHT)
	Audio.desk.stage.day = Audio.desk.book.stage(LARGEST_BAND).day
	Audio.music.enter(Audio.desk.stage)
	game.day.open_day()
	await _play_to(RUSH)
	if not game.airport.is_day():
		_fail("the airport is not open")
	game.view.pace.level = speed
	_take_over()
	await _measure(argument.to_float())
	await _change_the_piece()
	Save.store.delete_all()
	await Audio.hush()
	get_tree().quit(1 if _failed else 0)


## Every node of the sound that has something to do in a frame, and the ear of the airport.
func _take_over() -> void:
	_flow = _find_flow(game)
	var steps: Callable = Callable(_flow, "_on_stepped")
	game.view.stepped.disconnect(steps)
	game.view.stepped.connect(
		func(motions: PackedInt32Array) -> void:
			var begin: int = Time.get_ticks_usec()
			steps.call(motions)
			_told += _since(begin)
	)
	_parts = [Audio.music, Audio, _flow]
	_parts.append_array(_flow.get_children())
	for part: Node in _parts:
		part.set_process(false)


func _measure(seconds: float) -> void:
	var costs: PackedFloat32Array = PackedFloat32Array()
	var frames: PackedFloat32Array = PackedFloat32Array()
	var voices: int = 0
	var most: int = 0
	for frame: int in roundi(seconds * 60.0) + WARM_UP:
		var start: int = Time.get_ticks_usec()
		await get_tree().process_frame
		var begin: int = Time.get_ticks_usec()
		_remember("steps", _told)
		for part: Node in _parts:
			var before: int = Time.get_ticks_usec()
			part.call(&"_process", get_process_delta_time())
			_remember(_name_of(part), _since(before))
		if frame >= WARM_UP:
			costs.append(_since(begin) + _told)
			frames.append(_since(start))
			voices += Audio.voices()
			most = maxi(most, Audio.voices())
		_told = 0.0
	for part: String in _of_part:
		var ordered: PackedFloat32Array = _of_part[part]
		ordered.sort()
		print("COST  %-14s %.3f median, %.3f p99" % [part, _at(ordered, 0.5), _at(ordered, 0.99)])
	var total: float = 0.0
	for cost: float in costs:
		total += cost
	costs.sort()
	frames.sort()
	var count: int = costs.size()
	print("COST %d frames, %d bags" % [count, game.airport.sim.bag_count()])
	print(
		(
			"COST main thread %.3f ms average, %.3f median, %.3f p99, %.3f most"
			% [total / count, _at(costs, 0.5), _at(costs, 0.99), costs[-1]]
		)
	)
	print("COST voices %.1f average, %d most" % [float(voices) / count, most])
	print("COST frame %.2f median, %.2f p99" % [_at(frames, 0.5), _at(frames, 0.99)])
	if total / count > BUDGET_MSEC:
		_fail("the sound costs more than %.1f ms a frame" % BUDGET_MSEC)


## Another piece is read from the disk and begins while the airport is busy. The same seconds
## without it say what this machine does anyway.
func _change_the_piece() -> void:
	print("COST without a change: %s" % await _worst_of(CHANGE_SECONDS))
	Audio.music.play(MusicPlan.Mood.BUILD)
	var wanted: StringName = Audio.music.piece()
	print("COST change of piece:  %s" % await _worst_of(CHANGE_SECONDS))
	if Audio.music.chart.piece != wanted:
		_fail("%s has not begun" % wanted)


func _worst_of(seconds: float) -> String:
	var music: float = 0.0
	var longest: float = 0.0
	var left: float = seconds
	while left > 0.0:
		var start: int = Time.get_ticks_usec()
		await get_tree().process_frame
		var begin: int = Time.get_ticks_usec()
		Audio.music.call(&"_process", get_process_delta_time())
		music = maxf(music, _since(begin))
		longest = maxf(longest, _since(start))
		left -= get_process_delta_time()
	return "music %.2f ms at worst, longest frame %.2f ms" % [music, longest]


func _remember(part: String, cost: float) -> void:
	var costs: PackedFloat32Array = _of_part.get(part, PackedFloat32Array())
	costs.append(cost)
	_of_part[part] = costs


static func _name_of(part: Node) -> String:
	var script: Script = part.get_script()
	return script.resource_path.get_file()


static func _at(ordered: PackedFloat32Array, share: float) -> float:
	return ordered[int(ordered.size() * share)]


static func _find_flow(from: Node) -> FlowSound:
	for node: Node in from.find_children("*", "", true, false):
		if node is FlowSound:
			return node
	return null


static func _since(begin: int) -> float:
	return float(Time.get_ticks_usec() - begin) / 1000.0
