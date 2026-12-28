//! What a machine for a wish is made of, piece by piece, for each flight that shares the wish.

use sim::bag::{BagKind, Nature};
use sim::flight::Flight;
use sim::part::PartKind;
use sim::rule::Rule;
use sim::units::TICKS_PER_SECOND;
use sim::world::World;

use super::block::{Piece, When};

/// Bags a scanner looks at while its flight checks in.
const BAGS_A_SCANNER: usize = 60;
/// Seconds from the last bag at the desk until everybody waits where they should.
const UNDER_WAY: u32 = 14;

/// One thing on the way from the hall to the gate.
#[derive(Clone, Debug)]
pub(super) enum Stage {
    /// Over one of the windows.
    Over,
    Through(Piece),
    /// The same, with its racks on a heated grate.
    Warm(Piece),
    /// The same, with a window below it.
    OverIn(Piece),
    /// Bags of a rule go right, or everybody by turns. In front of the gate they come together.
    Part {
        by: Option<Rule>,
        right: Vec<Stage>,
        on: Vec<Stage>,
        first: First,
    },
}

/// Who goes first where two ways meet.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum First {
    Turns,
    Right,
    On,
}

/// The way of the bags of one flight that come out of one opening.
#[derive(Clone, Debug)]
pub(super) struct Line {
    pub flight: u8,
    pub source: usize,
    pub belt: PartKind,
    pub stages: Vec<Stage>,
}

/// A kind of machine for a wish.
#[derive(Clone, Debug)]
pub struct Recipe {
    pub name: &'static str,
    /// Ways of their own for the flights of the contract.
    pub(super) lines: Vec<Line>,
    /// Or what everybody of their hall goes through before the street of [`super::street`].
    pub(super) street: Vec<Stage>,
}

/// A flight as a recipe sees it.
pub(super) struct Guest<'a> {
    pub world: &'a World,
    pub id: u8,
    pub flight: &'a Flight,
}

impl Guest<'_> {
    pub(super) fn hall(&self) -> usize {
        usize::from(self.flight.source)
    }

    pub(super) fn bags(&self) -> usize {
        self.flight.arrivals.len()
    }

    pub(super) fn of_kind(&self, kind: BagKind) -> usize {
        self.flight.arrivals.iter().filter(|bag| bag.kind == kind).count()
    }

    pub(super) fn kinds(&self) -> Vec<BagKind> {
        let def = &self.world.content.airport.flights[usize::from(self.id)];
        def.mix.keys().copied().collect()
    }

    /// Seconds into the day at which the last bag has been checked in and is under way no more.
    pub(super) fn all_there(&self) -> u32 {
        let last = self.flight.arrivals.iter().map(|bag| bag.tick).max().unwrap_or(0);
        last / TICKS_PER_SECOND + UNDER_WAY
    }

    /// Lets bags go when all of them are there.
    pub(super) fn when_all_are_there(&self) -> When {
        self.at(self.all_there())
    }

    pub(super) fn at(&self, second: u32) -> When {
        let close = self.flight.close / TICKS_PER_SECOND;
        When::Closing(close.saturating_sub(second.max(self.flight.open / TICKS_PER_SECOND)))
    }

    /// The same, and it may be before the gate opens.
    pub(super) fn from(&self, second: u32) -> When {
        When::Closing((self.flight.close / TICKS_PER_SECOND).saturating_sub(second))
    }

    pub(super) fn fragile(&self) -> Option<BagKind> {
        let is_fragile = |kind: &BagKind| self.world.content.bag(*kind).nature == Nature::Fragile;
        self.kinds().into_iter().find(is_fragile)
    }

    /// A line of its own, by way of the scanners and down to the gates.
    pub(super) fn line(&self, belt: PartKind, stages: Vec<Stage>) -> Line {
        let down = Stage::Through(Piece::Slide { fragile: self.fragile() });
        self.line_down(belt, stages, down)
    }

    pub(super) fn line_down(&self, belt: PartKind, stages: Vec<Stage>, down: Stage) -> Line {
        let airport = &self.world.content.airport;
        let mut all = Vec::new();
        if airport.security {
            all.push(Stage::Through(self.scanners()));
        }
        all.extend(stages);
        if airport.sources[self.hall()].cell.is_upstairs() {
            all.push(down);
        }
        Line { flight: self.id, source: self.hall(), belt, stages: all }
    }

    pub(super) fn scanners(&self) -> Piece {
        let count = self.bags().div_ceil(BAGS_A_SCANNER).clamp(1, 3);
        Piece::Scanners { hall: self.hall(), count }
    }
}
