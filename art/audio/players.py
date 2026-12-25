"""The people in the band. Each of them knows one way to play and gets a bar at a time; what they play is written
in the piece.

Nobody plays a bar twice in the same way: patterns come in variations, and never the same one twice in a row. Nobody
plays two notes equally loud: there is the place in the bar, the mood of the player, which wanders, and the hand.
"""

from pads import frost
from studio import hit, tone
from theory import OCTAVE, low, near

# Decibels between two steps of a written strength, 9 is full.
STRENGTH = 2.2
# How far the mood of a player wanders from bar to bar, and how much of it stays.
WANDERS, STAYS = 0.6, 0.8


class Player:
    """`patterns` belong to a feel of the piece: {"": [variation, ...], "bridge": [...]}. A plain list is for all."""

    loose = 0.006

    def __init__(self, patterns):
        self.patterns = patterns if isinstance(patterns, dict) else {"": patterns}
        self.mood = 0.0

    def play(self, band, chair, bar):
        self.mood = STAYS * self.mood + band.random.normal(0, WANDERS)
        choice = self.patterns.get(bar.part.feel) or self.patterns[""]
        self._bar(band, chair, bar, choice[band.dice.take((id(self), bar.part.feel), len(choice))])

    def _put(self, band, chair, bar, beat, sound, level, spread=0.9, late=0.0):
        level += self.mood + bar.part.swell + band.random.normal(0, spread)
        band.score.tracks[chair].add(band.score.at(bar.number, beat, self.loose) + late, sound, level)

    def _bar(self, band, chair, bar, pattern):
        raise NotImplementedError


class Comp(Player):
    """Chords: strokes of (beat, beats, level, which strings). "all" of them, the "low" one, the "top" ones, or "up",
    all of them from the highest down."""

    def __init__(self, instrument, between, patterns, spread=0.008, count=4, velocity=2, release=0.08):
        super().__init__(patterns)
        self.instrument, self.between, self.spread, self.count = instrument, between, spread, count
        self.velocity, self.release = velocity, release

    def _bar(self, band, chair, bar, pattern):
        hand = band.hand(bar.number, *self.between, self.count)
        for beat, beats, level, which in pattern:
            strings = {"low": hand[:1], "top": hand[1:], "up": hand[::-1]}.get(which, hand)
            late = 0.0
            for note in strings:
                length = beats * band.random.uniform(0.85, 1.05) * band.score.beat
                sound = tone(self.instrument, note, length, band.dice, self.velocity, self.release)
                accent = 1.2 if note == max(strings) else 0
                self._put(band, chair, bar, beat, sound, level + accent, late=late)
                late += self.spread * band.random.uniform(0.6, 1.4)


class Wheel(Player):
    """Broken chords. A variation is a row of places in the chord over the whole bar: "0 2 4 . 3"; a dot rests."""

    def __init__(self, instrument, between, patterns, beats=1.0, skip=0.1, velocity=2, release=0.3, weak=-3.0):
        super().__init__([row.split() for row in patterns] if isinstance(patterns, list) else
                         {feel: [row.split() for row in rows] for feel, rows in patterns.items()})
        self.instrument, self.between, self.beats, self.skip = instrument, between, beats, skip
        self.velocity, self.release, self.weak = velocity, release, weak

    def _bar(self, band, chair, bar, pattern):
        tones = band.ladder(bar.number, *self.between)
        size = band.song.piece.beats / len(pattern)
        for step, place in enumerate(pattern):
            if place == "." or band.random.random() < self.skip:
                continue
            beat = step * size
            sound = tone(
                self.instrument, tones[int(place) % len(tones)], self.beats * band.score.beat, band.dice, self.velocity,
                self.release,
            )
            self._put(band, chair, bar, beat, sound, 0 if beat % 1 == 0 else self.weak, 1.3)


class Bass(Player):
    """Notes of (beat, beats, step, level): 1, 3, 5 and 8 of the chord, or "to", a step into the next root."""

    loose = 0.005

    def __init__(self, instrument, bottom, patterns, velocity=2, release=0.06):
        super().__init__(patterns)
        self.instrument, self.bottom, self.velocity, self.release = instrument, bottom, velocity, release

    def _note(self, band, bar, step):
        root = low(bar.chord.bass, self.bottom)
        if step == 1:
            return root
        if step == 8:
            return root + OCTAVE
        if step == "to":
            goal = near(low(bar.follows.bass, self.bottom), root)
            goal = goal if goal >= self.bottom else goal + OCTAVE
            return goal + (1 if goal < root else -1) * int(band.random.integers(1, 3))
        steps = [(tone_of - bar.chord.root) % OCTAVE for tone_of in bar.chord.tones]
        wanted = (3, 4, 5) if step == 3 else (7, 6, 8)
        above = next((of for of in wanted if of in steps), 0 if step == 3 else 7)
        return near((bar.chord.root + above) % OCTAVE, root + (4 if step == 3 or root < self.bottom + 5 else -5))

    def _bar(self, band, chair, bar, pattern):
        for beat, beats, step, level in pattern:
            note = max(self._note(band, bar, step), self.bottom)
            sound = tone(self.instrument, note, beats * band.score.beat, band.dice, self.velocity, self.release)
            self._put(band, chair, bar, beat, sound, level, 0.8)


class Drums(Player):
    """Rows of {drum: strokes over the bar}. A stroke is a strength from 1 to 9; a letter from a to i is as strong
    and comes every other time. `fill` is played in the last bar of a part."""

    loose = 0.005

    def __init__(self, patterns, fill=None, seconds=None, pitch=None, late=0.0):
        super().__init__(patterns)
        self.fill, self.seconds, self.pitch, self.late = fill, seconds or {}, pitch or {}, late

    def _bar(self, band, chair, bar, pattern):
        rows = {**pattern, **self.fill} if self.fill and bar.is_last else pattern
        for drum, strokes in rows.items():
            size = band.song.piece.beats / len(strokes)
            for step, stroke in enumerate(strokes):
                if stroke == "." or (stroke.isalpha() and band.random.random() < 0.5):
                    continue
                strength = int(stroke) if stroke.isdigit() else ord(stroke) - ord("a") + 1
                sound = hit(drum, band.dice, self.seconds.get(drum), self.pitch.get(drum, 0))
                late = self.late if step * size % 1 else 0
                self._put(band, chair, bar, step * size, sound, (strength - 9) * STRENGTH, 1.0, late)


class Pad(Player):
    """Long tones that begin before the bar: `which` places of the hand, every so many bars."""

    loose = 0.02

    def __init__(self, instrument, between, which, every=1, count=4, early=0.4, release=1.2, velocity=2, partials=None):
        super().__init__([()])
        self.instrument, self.between, self.which, self.every = instrument, between, which, every
        self.count, self.early, self.release, self.velocity, self.partials = count, early, release, velocity, partials

    def _bar(self, band, chair, bar, _):
        if bar.number % self.every:
            return
        hand = band.hand(bar.number, *self.between, self.count)
        length = band.song.piece.beats * band.score.beat * self.every
        for place in self.which:
            note = hand[place % len(hand)]
            if self.partials:
                sound = frost(note, length + 1.6 + self.early, band.dice, self.partials)
            else:
                sound = tone(self.instrument, note, length + self.early * 0.5, band.dice, self.velocity, self.release)
            self._put(band, chair, bar, 0, sound, 0, late=-self.early)


class Glints(Player):
    """Now and then a few high tones of the chord, never where one expects them."""

    loose = 0.012

    def __init__(self, instrument, bottom, chance=0.4, most=3, beats=3.0, velocity=1, release=0.7):
        super().__init__([()])
        self.instrument, self.bottom, self.chance, self.most = instrument, bottom, chance, most
        self.beats, self.velocity, self.release = beats, velocity, release

    def _bar(self, band, chair, bar, _):
        if band.random.random() >= self.chance:
            return
        halves = band.song.piece.beats * 2
        for _ in range(int(band.random.integers(1, self.most + 1))):
            beat = int(band.random.integers(1, halves)) / 2
            name = bar.chord.tones[int(band.random.integers(len(bar.chord.tones)))]
            sound = tone(
                self.instrument, low(name, self.bottom), self.beats * band.score.beat, band.dice, self.velocity,
                self.release,
            )
            self._put(band, chair, bar, beat, sound, 0, 2.2)


class Both(Player):
    """Two ways to play in one chair, like the two hands of a pianist."""

    def __init__(self, *players):
        super().__init__([()])
        self.players = players

    def play(self, band, chair, bar):
        for player in self.players:
            player.play(band, chair, bar)
