class_name Palette
extends RefCounted
## Colors used by code (theme builder, custom drawing). Change the look of a game here,
## then run tools/build_theme.cmd to regenerate the theme resource.

const BACKGROUND_DEEP: Color = Color("0b0c0f")
const BACKGROUND: Color = Color("121418")
const BACKGROUND_GLOW: Color = Color("2a2d35")
const SURFACE: Color = Color("17191e")
const SURFACE_RAISED: Color = Color("24272e")
const SURFACE_HOVER: Color = Color("31353e")
const OUTLINE: Color = Color("3a3f49")
const OUTLINE_BRIGHT: Color = Color("6b7280")
const TEXT: Color = Color("f6f5f0")
const TEXT_DIM: Color = Color("a8adb8")
## Yours to press, to choose or to buy, and nothing else.
const ACCENT: Color = Color("ffc72c")
const ACCENT_BRIGHT: Color = Color("ffdb70")
const ACCENT_TEXT: Color = Color("17140a")
## Signals in the hall. No flight has a color close to one of these.
## Time runs out here: bags that are too late, belts that stand still, a door that closes.
const ALARM: Color = Color("ff3322")
## Held back by the scanner.
const SUSPECT: Color = Color("e23bd2")

## Set by Settings. When on, meaning is never carried by red against green.
static var color_safe: bool:
	get:
		return FlightColors.is_safe
	set(value):
		FlightColors.is_safe = value


static func positive() -> Color:
	return Color("4cc9f0") if color_safe else Color("5fd38d")


static func negative() -> Color:
	return Color("f77f00") if color_safe else Color("ff6b6b")
