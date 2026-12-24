class_name GuideDesk
extends GameModule
## Whoever helps the player: the first day, the tips, and the place that the report spoke of.

var _onboarding: Onboarding = Onboarding.new()
var _improvement: Improvement = Improvement.new()


func join(new_game: Game) -> void:
	super(new_game)
	add_child(_onboarding)
	_onboarding.set_up(game.view, game.ui(), game.tool)
	add_child(_improvement)
	_improvement.set_up(game.view, game.ui().hint)


## Whether the first lesson is going on.
func is_leading() -> bool:
	return _onboarding.is_leading()


func show_place() -> void:
	_improvement.show_place()


func put_place_away() -> void:
	_improvement.put_away()
