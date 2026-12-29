class_name FaultSlip
extends RefCounted
## What is wrong with a part and what to do about it, on a slip in its label.


static func put_on(parent: Control, worry: WorryNow, width: float) -> void:
	var slip: PanelContainer = Ui.panel(parent, &"TroubleNote")
	var row: HBoxContainer = Ui.row(slip, 14)
	Ui.picture(row, Ui.icon("warning"), 34.0)
	var words: VBoxContainer = Ui.column(row, 2)
	for line: Array in [[worry.title, &"PaperStrong"], [worry.detail, &"PaperSmall"]]:
		var look: StringName = line[1]
		var label: Label = Ui.paragraph(words, str(line[0]), look, width)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
