class_name Errands
extends Node
## Work that has to be done soon but not all in one picture. The start and the end of a day come
## with so much of it that the game would stand still for a moment. One errand is run per frame, in
## the order in which they were given.

var _waiting: Array[Callable] = []
## The frame in which the last one was given. It has enough to do already.
var _given_in: int = -1


func _init() -> void:
	# A page that opens stops the time of the airport, not what is left to do.
	process_mode = Node.PROCESS_MODE_ALWAYS


func add(errand: Callable) -> void:
	_waiting.append(errand)
	_given_in = Engine.get_process_frames()


func is_done() -> bool:
	return _waiting.is_empty()


func _process(_delta: float) -> void:
	if not _waiting.is_empty() and Engine.get_process_frames() != _given_in:
		var errand: Callable = _waiting.pop_front()
		errand.call()
