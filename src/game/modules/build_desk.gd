class_name BuildDesk
extends GameModule
## The hand of the player: what mouse, keys and pad do to the machine, and how that sounds.

var _input: BuildInput


func join(new_game: Game) -> void:
	super(new_game)
	var tool: BuildTool = game.tool
	_input = BuildInput.new()
	add_child(_input)
	_input.set_up(tool, game.view)
	tool.built.connect(_on_built)
	tool.removed.connect(func(_count: int, _money: int) -> void: Audio.play(&"erase"))
	tool.refused.connect(func(_problem: String) -> void: Audio.play(&"ui_error"))
	tool.flip_refused.connect(_on_flip_refused)
	tool.selected.connect(_on_selected)
	tool.land_pressed.connect(LandSale.ask.bind(game.airport, game.desk, game.view.refresh_land))


func advance(_delta: float) -> void:
	_input.enabled = not is_blocked()
	game.tool.fills_rules = not game.guide.is_leading()


## A page or the wheel has all the input.
func is_blocked() -> bool:
	var shell: Shell = game.ui()
	return shell.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED or shell.is_choosing()


## An opening in the wall has no switches: what is upstairs in front of it is what one can change.
func _on_selected(part: Dictionary) -> void:
	if str(part.get("kind", "")) == "source":
		var cell: Vector2i = part["cell"]
		game.pages.open_hall(game.port.read.halls.at(cell))


func _on_flip_refused() -> void:
	Audio.play(&"ui_error")
	Events.toast_requested.emit("TOAST_NO_SIDE")


func _on_built(parts: Array, _money: int) -> void:
	var is_machine: bool = false
	for part: Dictionary in parts:
		var kind: String = part["kind"]
		is_machine = is_machine or not PartCatalog.has_trait(kind, PartCatalog.MERGES)
		var is_blank: bool = str(RuleText.rule_of(part).get("by", "none")) == "none"
		if PartCatalog.has_trait(kind, PartCatalog.RULE) and is_blank:
			# A diverter without a rule does nothing, so it asks for one at once. The tool stays in
			# the hand for the next one.
			game.tool.selected.emit(game.airport.sim.part_at(Fields.cell(part)))
	if is_machine:
		Audio.play(&"place_machine")
	else:
		Audio.desk.lay(parts.size())
