class_name DevTools
extends RefCounted
## Starts development tools from user command line arguments (after "--"):
##   --autoplay=smoke   scripted visual playtest with screenshots (tools/autoplay.gd)
##   --shot=out.png     one picture of an airport the solver bot built (tools/shot.gd)
##   --look=out         the whole game with its panels in any state (tools/look.gd)
##   --styles=out       every style of the interface on one page (tools/style_sheet.gd)
##   --thumbnails       pictures of the parts for the build bar (tools/thumbnails.gd)
##   --keepsakes        pictures of what stands on the shelf and of who signs (tools/keepsakes.gd)
##   --bench=155        frame times of a machine with N blocks (tools/bench.gd)
##   --moments=FILE     the single long frames of a kept night (tools/moments.gd)
##   --feats=FOLDER     which achievements the days of kept nights earn (tools/feats.gd)
##   --film=TAKE        short scenes for the store (tools/film.gd)
##   --sound-film=DAY   whole days for the ear (tools/sound_film.gd)
##   --sound-cost=60    what the sound costs in a full hall (tools/sound_cost.gd)
##   --sound-clock=600  the clock of the music against the mixer (tools/sound_clock.gd)
##   --pilot=FOLDER     somebody plays it by pictures and written steps (tools/pilot.gd)
## The tools folder is not in release exports, so those ignore these arguments.

const TOOLS: Dictionary[String, String] = {
	"--autoplay": "res://tools/autoplay.gd",
	"--shot": "res://tools/shot.gd",
	"--look": "res://tools/look.gd",
	"--styles": "res://tools/style_sheet.gd",
	"--thumbnails": "res://tools/thumbnails.gd",
	"--keepsakes": "res://tools/keepsakes.gd",
	"--bench": "res://tools/bench.gd",
	"--moments": "res://tools/moments.gd",
	"--feats": "res://tools/feats.gd",
	"--film": "res://tools/film.gd",
	"--sound-film": "res://tools/sound_film.gd",
	"--sound-cost": "res://tools/sound_cost.gd",
	"--sound-clock": "res://tools/sound_clock.gd",
	"--pilot": "res://tools/pilot.gd",
}

## Tests set this so a window that loses focus does not open the pause menu mid-test.
static var force_automated: bool = false


## Value of "--name=value" in the arguments, "" when absent. "--name" alone gives "1".
static func argument(arguments: PackedStringArray, name: String) -> String:
	for raw: String in arguments:
		if raw == name:
			return "1"
		if raw.begins_with(name + "="):
			return raw.substr(name.length() + 1)
	return ""


## True when a script drives the game instead of a player: a dev tool from the command
## line, or a test that set force_automated. The game then does not pause itself when
## the window loses focus.
static func is_automated() -> bool:
	if force_automated:
		return true
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for flag: String in TOOLS:
		if not argument(arguments, flag).is_empty():
			return true
	return false


static func attach_if_requested(host: Node) -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for flag: String in TOOLS:
		var value: String = argument(arguments, flag)
		if value.is_empty() or not ResourceLoader.exists(TOOLS[flag]):
			continue
		_leave_alone(host.get_window())
		var script: GDScript = load(TOOLS[flag])
		var tool_node: Node = script.new()
		tool_node.set("argument", value)
		host.add_child.call_deferred(tool_node)


## The window of a tool takes neither the keyboard nor the mouse from whoever works at this
## machine. Nor can they disturb it: a window that loses focus lets go of all keys and buttons, and
## the click that a script was just about to finish would be lost.
static func _leave_alone(window: Window) -> void:
	window.unfocusable = true
	window.mouse_passthrough = true
