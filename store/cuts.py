"""What is shown when: the trailer, the short cut, the film of the demo and the loops, see trailer.py.

One bar of the music (112 beats a minute) lasts 2.143 s, and cuts lie on bars or half bars. Every film has a piece of its
own that is written for its cuts, see art/audio/film.py: when a cut moves, the piece has to move with it.
"""

from dataclasses import dataclass, field
from typing import List, Tuple

BAR = 60 / 112 * 4
HALF = BAR / 2
# Upper edge of the words: over the build bar, lower where there are no panels, over a page.
PLACES = {"bar": 772, "low": 900, "top": 6}


@dataclass
class Cut:
    """A piece of a take: from a mark the game set, some seconds before or after it."""

    take: str
    mark: str
    after: float
    seconds: float
    words: str = ""
    loud: float = 1.0
    # Where the words stand, a key of PLACES.
    at: str = "bar"


@dataclass
class Film:
    name: str
    cuts: List[Cut]
    # The piece in store/music.
    music: str
    # The logo: when, how long.
    card: Tuple[float, float]
    dark: float = 0.6
    # Sounds of the game laid over a cut: (second, file, level).
    accents: List[Tuple[float, str, float]] = field(default_factory=list)

    @property
    def seconds(self):
        return sum(cut.seconds for cut in self.cuts)

    def placed(self):
        at = 0.0
        for cut in self.cuts:
            yield at, cut
            at += cut.seconds

    def lines(self):
        """Every line of words once: when, how long. Cuts one after the other may share one."""
        found = []
        for at, cut in self.placed():
            if cut.words and found and found[-1][2] == cut.words and abs(found[-1][0] + found[-1][1] - at) < 0.01:
                found[-1][1] += cut.seconds
            elif cut.words:
                found.append([at, cut.seconds, cut.words, cut.at])
        return found


TRAILER = Film(
    name="below_departures_trailer",
    cuts=[
        Cut("chute", "bag", -0.08, BAR, "One suitcase.", loud=1.8, at="low"),
        Cut("rush", "leave", -0.1, 2 * BAR, "And eleven thousand more today.", at="low"),
        Cut("rush", "leave", -0.1 + 2 * BAR, 1.5 * BAR, at="low"),
        Cut("build", "drag", -0.35, BAR, "Build the machine under the airport."),
        Cut("build", "rule", -0.75, HALF, "Build the machine under the airport."),
        Cut("build", "ruled", -0.9, HALF, "Give every flight its way out."),
        Cut("build", "runs", 0.0, BAR, "Give every flight its way out."),
        Cut("snow", "start", 0.0, 1.5 * BAR, "Every airport breaks the machine"),
        Cut("summer", "start", 0.0, 1.5 * BAR, "that won the last one."),
        Cut("floors", "up", -1.0, 1.5 * BAR, "Two floors."),
        Cut("fog", "start", 0.0, 1.5 * BAR, "No gates until the last minute."),
        Cut("carts", "start", 0.0, 1.5 * BAR, "Roads that no belt may cross."),
        Cut("power", "dark", -1.1, 1.5 * BAR, "One fuse."),
        Cut("cause", "lost", 0.0, BAR, "A bag missed its plane?"),
        Cut("cause", "report", 0.0, 1.5 * BAR, "You get the true reason.", at="top"),
        Cut("cause", "place", 0.0, 1.5 * BAR),
        Cut("rush", "racks", 0.0, 1.5 * BAR),
        Cut("goal", "goal", 0.2, BAR),
        Cut("rush", "hall", 0.0, 2.5 * BAR),
    ],
    music="one_suitcase_trailer",
    card=(23 * BAR + 0.1, 2.5 * BAR - 0.1),
    dark=1.0,
)

SHORT = Film(
    name="below_departures_short",
    cuts=[
        Cut("chute", "bag", -0.08, BAR, "One suitcase.", loud=1.8, at="low"),
        Cut("rush", "leave", 0.9, 1.5 * BAR, "And eleven thousand more today.", at="low"),
        Cut("build", "drag", -0.35, HALF, "Build the machine under the airport."),
        Cut("build", "runs", 0.0, HALF, "Build the machine under the airport."),
        Cut("summer", "start", 0.0, HALF, "Every airport breaks it."),
        Cut("carts", "start", 1.0, HALF, "Every airport breaks it."),
        Cut("power", "dark", -0.5, HALF, "Every airport breaks it."),
        Cut("rush", "racks", 0.0, 2 * BAR, at="low"),
    ],
    music="one_suitcase_short",
    card=(5.4 * BAR, 1.6 * BAR),
)

# Only what is in the demo.
DEMO = Film(
    name="below_departures_demo",
    cuts=[
        Cut("demo", "close", 0.0, BAR, "Every bag has a plane."),
        Cut("build", "drag", -0.35, BAR, "Build the machine under the airport."),
        Cut("build", "rule", -0.75, HALF, "Build the machine under the airport."),
        Cut("build", "ruled", -0.9, HALF, "Give every flight its way out."),
        Cut("build", "runs", 0.0, BAR, "Give every flight its way out."),
        Cut("cause", "report", 0.0, 1.5 * BAR, "Lose one, and you get the true reason.", at="top"),
        Cut("cause", "place", 0.0, BAR),
        Cut("demo", "rush", 0.0, 1.5 * BAR),
    ],
    music="one_suitcase_demo",
    card=(6.8 * BAR, 1.2 * BAR),
)

LOOPS = {
    "loop_hall": [Cut("rush", "racks", 0.0, 4.0)],
    "loop_sorting": [Cut("demo", "belt", 0.1, 4.6)],
}
