class_name WorkNow
extends RefCounted
## Something that money builds for good, or colours of the house.

var id: String = ""
var title: String = ""
var story: String = ""
## What the machine gets out of it, "" when it is only nice to look at.
var effect: String = ""
var picture: Texture2D
## It can be shown in its place before it is paid.
var has_model: bool = false
var cost: int = 0
## Stamps it costs because another one was chosen before it, 0 for none.
var stamps: int = 0
var is_built: bool = false
## Money that is missing.
var short_of: int = 0
## Works that money alone does not buy any more once this one stands.
var rivals: PackedStringArray = []
## Who will ask for a contract once it stands, "" when nobody does.
var airline: String = ""
## Name of the question it is an answer to, "" when it competes with nothing.
var choice: String = ""
## Colours of the house: their number, 0 for the bare ones, -1 for every other work.
var livery: int = -1
var color: Color
## The house has these colours now.
var is_painted: bool = false
