class_name HandIn
extends RefCounted
## The one press with which a player reports a problem: a folder is put together and opened. The
## game sends nothing, see `ProblemReport`.

## What opens the folder. A test only wants to know which one.
static var opener: Callable = ProblemReport.show


## `sim` is the airport that is open, null in the menu.
static func report(sim: SimWorld = null) -> void:
	var folder: String = Save.make_report(sim)
	if folder.is_empty():
		Audio.play(&"ui_error")
		Events.toast_requested.emit("PROBLEM_FAILED")
		return
	opener.call(folder)
	Events.toast_requested.emit("PROBLEM_READY")
