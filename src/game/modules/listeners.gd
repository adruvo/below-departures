class_name Listeners
extends GameModule
## What only watches a game and never changes it: the sound, and the achievements.

var _feats: Feats = Feats.new()


func join(new_game: Game) -> void:
	super(new_game)
	var sound: FlowSound = FlowSound.new()
	add_child(sound)
	sound.set_up(game.view)
	_feats.earned.connect(Platform.backend.unlock_achievement)
	_feats.set_up(game.airport)
	Platform.backend.set_rich_presence("steam_display", "#Playing_" + game.airport.id)
