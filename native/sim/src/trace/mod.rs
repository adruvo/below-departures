//! The record of a bag: which belts it took, where it was pushed and where it dropped, how long it
//! stood, which floor it was on, whether it saw a window. Facts only, each with its place and its
//! tick; what they are worth is decided in [`crate::wish`].
//!
//! Only bags that somebody has a wish for carry one, so everybody else costs nothing and is saved
//! as before. [`watch`] writes it down.

use serde::{Deserialize, Serialize};

use crate::cause::Spot;
use crate::grid::Cell;
use crate::part::Slot;
use crate::refs::{Ref, Refs};

pub(crate) mod watch;

/// Where a line starts, which is what it is known by. See [`crate::line::Line::key`].
pub type LineKey = (Cell, Slot);

/// Something that happened to a bag.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Mark {
    pub cell: Cell,
    /// Tick of the day.
    pub at: u32,
}

/// A bag that did not move: from the first to the last time it was seen at the same place.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Rest {
    pub cell: Cell,
    /// How far in on that field, so that a queue which moves up is seen to move.
    pub offset: i32,
    pub since: u32,
    pub until: u32,
    /// What held it up there. Nothing does in a rack that keeps it for its gate.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub why: Option<Spot>,
    /// On a heated grate.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub warm: bool,
}

/// A bag got into a box.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Boxed {
    pub mark: Mark,
    /// So many were in it when it closed.
    pub bags: u32,
}

/// Where a bag stands.
#[derive(Clone, Copy)]
pub(crate) struct Place {
    pub cell: Cell,
    pub offset: i32,
    pub warm: bool,
}

impl Rest {
    pub fn ticks(&self) -> u32 {
        self.until.saturating_sub(self.since)
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Trace {
    /// When it came down from its hall, the first time.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub down: Option<Mark>,
    /// Every belt line it was on, in this order, each of them once.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub lines: Vec<LineKey>,
    /// The first belt that was faster than the ordinary one.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub ran: Option<Mark>,
    /// The first cart it rode on.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub ride: Option<Mark>,
    /// The longest one, in fields from station to station.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub longest_ride: Option<u32>,
    /// Where that one began.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub far_from: Option<Mark>,
    /// The first cart it shared with a bag of another flight.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub company: Option<Mark>,
    /// Every push of an arm.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub pushed: Vec<Mark>,
    /// The first time it fell: off a tray or down a spiral.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub dropped: Option<Mark>,
    /// The first window in the floor it passed.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub window: Option<Mark>,
    /// The first one it passed while somebody stood there to see it.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub shown: Option<Mark>,
    /// The first time it came from the upper floor to the lower one.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub sank: Option<Mark>,
    /// Where it got on the loop it rides on, or on the last one.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub aboard: Option<Mark>,
    /// The first time it had been once around: past the place where it got on, or on a belt for the second time.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub lap: Option<Mark>,
    /// The place it stands at, or stood at last.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rest: Option<Rest>,
    /// The longest time it stood without a break, anywhere and in a warm place.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub longest: Option<Rest>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub warmest: Option<Rest>,
    /// The box it is in, or was.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub boxed: Option<Boxed>,
    /// The first time it was on one belt with somebody it should not meet.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub met: Option<Mark>,
    /// Its share of the power of whatever carried it, in thousandths of a unit and ticks.
    #[serde(default, skip_serializing_if = "is_nothing")]
    pub energy: u64,
}

fn is_nothing(value: &u64) -> bool {
    *value == 0
}

impl Trace {
    /// It is on this line now. True when it was never there before.
    pub(crate) fn enter(&mut self, line: LineKey, is_fast: bool, now: u32) -> bool {
        if is_fast {
            self.ran.get_or_insert(Mark { cell: line.0, at: now });
        }
        let is_new = !self.lines.contains(&line);
        if is_new {
            self.lines.push(line);
        } else {
            // Belts lead round in a circle too.
            self.lap.get_or_insert(Mark { cell: line.0, at: now });
        }
        is_new
    }

    /// It was seen standing, held up by this if anything did.
    pub(crate) fn stand(&mut self, place: Place, why: Option<Spot>, now: u32) {
        let Place { cell, offset, warm } = place;
        let same = self.rest.filter(|rest| (rest.cell, rest.offset) == (cell, offset));
        let since = same.map_or(now, |rest| rest.since);
        let why = why.or(same.and_then(|rest| rest.why));
        let rest = Rest { cell, offset, since, until: now, why, warm };
        self.rest = Some(rest);
        let is_longer = |best: Option<Rest>| best.is_none_or(|best| best.ticks() < rest.ticks());
        if is_longer(self.longest) {
            self.longest = Some(rest);
        }
        if warm && is_longer(self.warmest) {
            self.warmest = Some(rest);
        }
    }

    /// What a box went through happened to every one of the bags in it.
    pub(crate) fn go_on(&mut self, shared: &Trace, many: u64) {
        for line in &shared.lines {
            if !self.lines.contains(line) {
                self.lines.push(*line);
            }
        }
        let pairs = [
            (&mut self.ran, shared.ran),
            (&mut self.ride, shared.ride),
            (&mut self.company, shared.company),
            (&mut self.window, shared.window),
            (&mut self.shown, shared.shown),
            (&mut self.met, shared.met),
        ];
        pairs.into_iter().for_each(|(own, mark)| *own = own.or(mark));
        if self.longest_ride < shared.longest_ride {
            (self.longest_ride, self.far_from) = (shared.longest_ride, shared.far_from);
        }
        self.pushed.extend(&shared.pushed);
        let longer = |own: Option<Rest>, other: Option<Rest>| {
            let is_longer = other.map(|rest| rest.ticks()) > own.map(|rest| rest.ticks());
            if is_longer { other } else { own }
        };
        self.rest = shared.rest.or(self.rest);
        self.longest = longer(self.longest, shared.longest);
        self.warmest = longer(self.warmest, shared.warmest);
        self.energy += shared.energy / many.max(1);
    }

    pub(crate) fn board(&mut self, cell: Cell, now: u32) {
        self.aboard = Some(Mark { cell, at: now });
    }

    /// The tray it is on comes by a place where bags get on.
    pub(crate) fn pass(&mut self, cell: Cell, now: u32) {
        if self.aboard.is_some_and(|mark| mark.cell == cell && mark.at < now) {
            self.lap.get_or_insert(Mark { cell, at: now });
        }
    }
}

impl Refs for Mark {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.cell.refs(see)
    }
}

impl Refs for Rest {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.why.refs(see);
        self.cell.refs(see)
    }
}

impl Refs for Trace {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.lines.retain_mut(|(cell, _)| cell.refs(see));
        self.pushed.refs(see);
        let marks = [
            &mut self.down,
            &mut self.ran,
            &mut self.ride,
            &mut self.dropped,
            &mut self.window,
            &mut self.sank,
            &mut self.aboard,
            &mut self.lap,
            &mut self.met,
        ];
        marks.into_iter().for_each(|mark| {
            mark.refs(see);
        });
        if self.boxed.is_some_and(|boxed| !see(Ref::Cell(boxed.mark.cell))) {
            self.boxed = None;
        }
        [&mut self.rest, &mut self.longest, &mut self.warmest].into_iter().for_each(|rest| {
            rest.refs(see);
        });
        true
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const HERE: Cell = Cell::new(3, 4);

    #[test]
    fn a_queue_that_moves_up_breaks_the_rest() {
        let mut trace = Trace::default();
        let place = |offset: i32| Place { cell: HERE, offset, warm: false };
        for now in [10, 20, 30] {
            trace.stand(place(700), None, now);
        }
        trace.stand(place(900), None, 40);
        trace.stand(place(900), None, 50);
        assert_eq!(trace.rest.map(|rest| rest.ticks()), Some(10));
        assert_eq!(trace.longest.map(|rest| (rest.since, rest.until)), Some((10, 30)));
        assert_eq!(trace.warmest, None);
    }

    #[test]
    fn a_line_counts_once_and_speed_is_noted_where_it_began() {
        let mut trace = Trace::default();
        assert!(trace.enter((HERE, 3), false, 1));
        assert!(trace.enter((HERE, 4), true, 2));
        assert!(!trace.enter((HERE, 3), true, 3));
        assert_eq!(trace.lines, [(HERE, 3), (HERE, 4)]);
        assert_eq!(trace.ran, Some(Mark { cell: HERE, at: 2 }));
        assert_eq!(trace.lap, Some(Mark { cell: HERE, at: 3 }));
    }

    #[test]
    fn a_lap_ends_where_it_began() {
        let mut trace = Trace::default();
        trace.board(HERE, 5);
        trace.pass(HERE, 5);
        trace.pass(Cell::new(9, 9), 6);
        assert_eq!(trace.lap, None);
        trace.pass(HERE, 45);
        assert_eq!(trace.lap, Some(Mark { cell: HERE, at: 45 }));
    }
}
