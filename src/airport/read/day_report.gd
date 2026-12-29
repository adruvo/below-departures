class_name DayReport
extends RefCounted
## The last day in words and numbers, as far as anybody can show it.

## Percent of all bags.
const GOLD: int = 3
const FINE: int = 90

## What became of a bag with a ribbon, in a sentence each.
var stories: PackedStringArray = PackedStringArray()
## Things that lie on the shelf since today.
var finds: Array[KeepsakeNow] = []
var day: int = 0
var planned: int = 0
var delivered: int = 0
## The dearest first.
var losses: Array[LossNow] = []
## Bags lost for reasons that are not in [member losses].
var other_bags: int = 0
var contracts: Array[ContractDay] = []
## Contracts on target that are not in [member contracts].
var more_met: int = 0
var medals: Array[MedalDay] = []
var fees: int = 0
var rewards: int = 0
## The day was so bad that the airlines pay half: below so many percent, 0 when they pay it all.
var half_below: int = 0
var fines: int = 0
## Percent of bags more than in the beginning, and the best day. Only of an airport that stays open.
var growth: int = -1
var record: int = 0
var is_goal_new: bool = false
## The last evening of the calendar is over and the goal is not reached: people come back.
var goes_on: bool = false
var is_goal_reached: bool = false
## The one thing for tomorrow, where it is, and the part that helps, "" when none does.
var tip: String = ""
var tip_cell: Vector2i = Floors.NOWHERE
var tip_part: String = ""


func percent() -> int:
	return floori(100.0 * delivered / maxi(planned, 1))


## Whether anybody can be proud of the day.
func is_fine() -> bool:
	return percent() >= FINE


func all_met() -> bool:
	return contracts.all(func(contract: ContractDay) -> bool: return contract.is_met)


func balance() -> int:
	return fees + rewards - fines


## Nobody has an advice. Only what is true is said about a day like that.
func praise() -> String:
	var lost: int = planned - delivered
	if lost > 0:
		return Counted.text("TIP_ALL_MENDED", lost).format({"bags": lost})
	var is_all_gold: bool = medals.all(func(medal: MedalDay) -> bool: return medal.level == GOLD)
	return TranslationServer.translate("TIP_NOTHING_LEFT" if is_all_gold else "TIP_NOTHING_LOST")


## The button over everything but the worst loss, with the bags nobody would look for behind a fold.
func words_for_the_rest() -> String:
	var bags: int = other_bags
	for loss: LossNow in losses.slice(1):
		bags += loss.bags
	if bags == 0:
		return "REPORT_UNFOLD"
	return Counted.text("REPORT_UNFOLD_BAGS", bags).format({"bags": bags})
