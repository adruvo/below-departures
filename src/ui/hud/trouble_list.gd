class_name TroubleList
extends VBoxContainer
## Everything the board announces for the day and that is not over yet.

signal place_wanted(cell: Vector2i)


func _init() -> void:
	add_theme_constant_override("separation", 10)
	visible = false


func refresh(airport: Airport) -> void:
	var news: Array[Dictionary] = Incidents.to_warn_of(airport)
	while get_child_count() < news.size():
		var line: TroubleLine = TroubleLine.new()
		line.place_wanted.connect(place_wanted.emit)
		add_child(line)
	for index: int in get_child_count():
		var line: TroubleLine = get_child(index)
		line.visible = index < news.size()
		if line.visible:
			line.show_incident(airport, news[index])
	visible = not news.is_empty()


## The lines that are shown, for tests.
func lines() -> Array[TroubleLine]:
	var shown: Array[TroubleLine] = []
	for line: TroubleLine in get_children():
		if visible and line.visible:
			shown.append(line)
	return shown
