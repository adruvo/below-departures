class_name MenuLine
extends RefCounted
## One departure of the main menu.

var id: StringName
var time: String
## Keys of the string table, or words that are finished.
var title: String
var remark: String


static func create(
	new_id: StringName, new_time: String, new_title: String, new_remark: String = ""
) -> MenuLine:
	var line: MenuLine = MenuLine.new()
	line.id = new_id
	line.time = new_time
	line.title = new_title
	line.remark = new_remark
	return line
