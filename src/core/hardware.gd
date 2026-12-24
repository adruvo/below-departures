class_name Hardware
extends RefCounted
## What the game runs on, for the first picture it shows.

## Steam sets this on a Deck, in both of its modes.
const DECK_ENVIRONMENT: String = "SteamDeck"
## Names of the graphics chip of the Deck, old and new, as the driver tells them.
const DECK_CARDS: PackedStringArray = ["VANGOGH", "SEPHIROTH", "AMD CUSTOM GPU 0405"]


static func machine() -> PictureData.Machine:
	return judge(
		OS.get_environment(DECK_ENVIRONMENT) == "1",
		RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_type()
	)


## A player opened this, no script and no developer.
static func is_at_home() -> bool:
	var is_ours: bool = OS.get_environment(PlatformFactory.NO_STEAM_ENVIRONMENT) == "1"
	return OS.has_feature("template") and not is_ours and not DevTools.is_automated()


static func judge(
	says_deck: bool, card: String, kind: RenderingDevice.DeviceType
) -> PictureData.Machine:
	var is_deck_card: Callable = func(name: String) -> bool: return card.to_upper().contains(name)
	if says_deck or Array(DECK_CARDS).any(is_deck_card):
		return PictureData.Machine.STEAM_DECK
	match kind:
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
			return PictureData.Machine.BIG_CARD
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			return PictureData.Machine.SMALL_CARD
	return PictureData.Machine.UNKNOWN
