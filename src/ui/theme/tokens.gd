class_name Tokens
extends RefCounted
## The materials of the interface in numbers: paper decides, flaps report, the dark case is what the
## hand holds, paint belongs to the floor. ThemeBuilder turns them into styles, controls that draw
## themselves take them from here. After a change run tools\build_theme.cmd.

const INK: Color = Color("1d2430")
const INK_SOFT: Color = Color("5a5f68")
const PAPER: Color = Color("f4eddd")
const PAPER_HIGH: Color = Color("f8f3e6")
const PAPER_LOW: Color = Color("e7dcc4")
const PAPER_LINE: Color = Color("cbbd9f")
## Written with white under a key on paper.
const PAPER_KEY: Color = Color("fffdf6")
const KRAFT: Color = Color("d2ab74")
const BOARD_WOOD: Color = Color("8a5f3a")
const STEEL_HIGH: Color = Color("aeb4bd")
const STEEL_LOW: Color = Color("6f757f")
const CASE: Color = Color("181b21")
const CASE_RAISED: Color = Color("2a2e37")
const CASE_EDGE: Color = Color("3a3f4a")
const CARD_HIGH: Color = Color("d8cfba")
const CARD_LOW: Color = Color("c6bba2")
const CARD_INK: Color = Color("3b3527")
const CREAM: Color = Color("f7f1e2")
const CREAM_DIM: Color = Color("b9b6ac")
const FLAP_TOP: Color = Color("2b2e36")
const FLAP_LOW: Color = Color("17191e")
const HINGE: Color = Color("0b0c0f")
## Yours to press or chosen, and nothing else.
const GO: Color = Color("ffc72c")
const GO_HIGH: Color = Color("ffd95e")
const GO_EDGE: Color = Color("b98709")
const GO_INK: Color = Color("17140a")
const CHOSEN_ROW: Color = Color("fff4c9")
const ALARM: Color = Color("d92b1c")
## Signed. Not red: red is only bad.
const STAMP_BLUE: Color = Color("24449c")
## How full a plane is, behind the words of its tag.
const LOADED: Color = Color("cfe0c8")
const BLUEPRINT: Color = Color("2f4f7e")
const SHADOW: Color = Color(0.039, 0.047, 0.071, 0.42)

const CASE_COVER: float = 0.93

## In units of a screen of 1920x1080, on a grid of 4.
const GAP_SMALL: int = 8
const GAP: int = 14
const GAP_WIDE: int = 22
const EDGE: float = 18.0
const RADIUS_PAPER: int = 6
const RADIUS_TAG: int = 9
const RADIUS_CASE: int = 14
const RADIUS_WOOD: int = 16
## Nothing that is pressed is smaller.
const TARGET: float = 44.0
const ROW: float = 52.0

## The smallest text: 12 pixels on a screen of 1280x800.
const TEXT_TINY: int = 18
const TEXT_SMALL: int = 20
const TEXT: int = 22
const TEXT_BIG: int = 26

## Seconds. Nothing waits for a motion, and nothing shakes.
const FLAP_TIME: float = 0.09
const FLAP_STEPS: int = 6
const FLAP_STAGGER: float = 0.012
const TAG_TIME: float = 0.22
const TAG_LEAVES: float = 0.18
const DRAWER_TIME: float = 0.12
const SINK_TIME: float = 0.06
const PAPER_TIME: float = 0.16
const PAPER_WAY: float = 24.0
## Every motion with "reduced motion".
const CALM_TIME: float = 0.08


## Good and bad on paper, always beside a sign or a symbol.
static func good() -> Color:
	return Color("1c5fa8") if Palette.color_safe else Color("1a6e44")


static func bad() -> Color:
	return Color("964400") if Palette.color_safe else Color("b3261a")


## On the dark case.
static func good_light() -> Color:
	return Color("6fc3ff") if Palette.color_safe else Color("7fd6a0")


static func bad_light() -> Color:
	return Color("ffb066") if Palette.color_safe else Color("ff8d80")
