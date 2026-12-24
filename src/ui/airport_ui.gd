class_name AirportUi
extends Control
## What lies over the running airport, as the game around it knows it. There are two of them while
## the new one grows: Hud and Shell. The panels both of them share are made here.

var part: PartPanel = PartPanel.new()
var blueprints: BlueprintPanel = BlueprintPanel.new()
var board: DeparturesBoard = DeparturesBoard.new()
var gates: GateList = GateList.new()
var hint: HintCard = HintCard.new()
var legend: OverlayLegend = OverlayLegend.new()


## After money, contracts, parts or the day are others.
func refresh() -> void:
	pass


## Where a part is taken from, null while it is locked. Hints point at it.
func button_of(_kind: String) -> Control:
	return null


## A tool that is not a part, by the name of its icon.
func tool_button(_icon: String) -> BaseButton:
	return null


func open_button() -> BaseButton:
	return null


func contracts_button() -> BaseButton:
	return null


func speed_button(_level: int) -> BaseButton:
	return null


## Whether the wheel has all input for itself.
func is_choosing() -> bool:
	return false


## Whether a panel that takes the focus of a pad is open.
func has_open_panel() -> bool:
	return part.visible or blueprints.visible or gates.visible or is_choosing()


## Everything that may lie over the airport, open or not.
func panels() -> Array[Control]:
	return []


## Where panels lie over the airport.
func covered() -> Array[Rect2]:
	var places: Array[Rect2] = []
	for panel: Control in panels():
		if panel.is_visible_in_tree():
			places.append(panel.get_global_rect())
	return places
