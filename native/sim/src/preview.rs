//! What a rule would have done: every part with a rule remembers the last bags that came by, so that
//! another rule can be tried on them before it costs anything. Nothing here decides an outcome, and
//! nothing of it is saved.

use std::collections::{BTreeMap, VecDeque};

use crate::bag::{Bag, BagKind, Screening};
use crate::flight::Flights;
use crate::grid::Cell;
use crate::rule::{Condition, Rule, Traits};
use crate::world::World;

/// So many bags a part remembers.
pub const MEMORY: usize = 20;

/// A bag as it was when it came by.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Passer {
    pub kind: BagKind,
    pub flight: u8,
    pub read: bool,
    priority: bool,
    marked: bool,
    screening: Screening,
    is_early: bool,
    is_late: bool,
    left: Option<u32>,
}

impl Passer {
    fn new(bag: &Bag, flights: &Flights) -> Self {
        Self {
            kind: bag.kind,
            flight: bag.flight,
            read: bag.read,
            priority: bag.priority,
            marked: bag.marked,
            screening: bag.screening,
            is_early: flights.is_early(bag.flight),
            is_late: flights.is_late(bag.flight),
            left: flights.ticks_to_close(bag.flight),
        }
    }
}

impl Traits for Passer {
    fn kind(&self) -> BagKind {
        self.kind
    }

    fn flight(&self) -> u8 {
        self.flight
    }

    fn is_read(&self) -> bool {
        self.read
    }

    fn has_priority(&self) -> bool {
        self.priority
    }

    fn screening(&self) -> Screening {
        self.screening
    }

    fn is_marked(&self) -> bool {
        self.marked
    }

    fn is_early(&self, _flights: &Flights) -> bool {
        self.is_early
    }

    fn is_late(&self, _flights: &Flights) -> bool {
        self.is_late
    }

    fn ticks_to_close(&self, _flights: &Flights) -> Option<u32> {
        self.left
    }
}

/// The last bags at every part with a rule, by its field.
#[derive(Clone, Debug, Default)]
pub struct Passers(BTreeMap<Cell, VecDeque<Passer>>);

impl Passers {
    pub fn note(&mut self, cell: Cell, bag: &Bag, flights: &Flights) {
        let bags = self.0.entry(cell).or_insert_with(|| VecDeque::with_capacity(MEMORY));
        if bags.len() == MEMORY {
            bags.pop_front();
        }
        bags.push_back(Passer::new(bag, flights));
    }

    /// The oldest first.
    pub fn at(&self, cell: Cell) -> impl Iterator<Item = &Passer> {
        self.0.get(&cell).into_iter().flatten()
    }

    /// Forgets the parts that `is_there` does not know any more.
    pub(crate) fn keep(&mut self, is_there: impl Fn(Cell) -> bool) {
        self.0.retain(|cell, _| is_there(*cell));
    }
}

/// How a rule would do at a part.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Preview {
    /// The last bags that came by and whether each of them would leave, the oldest first.
    pub bags: Vec<(Passer, bool)>,
    /// Bags on the board that would leave and all of them, for a rule that asks only what a bag is
    /// from its check-in on.
    pub day: Option<(u32, u32)>,
}

/// A rule about what a bag is from its check-in on, not about where it stands or how late it is.
fn asks_the_tag(rule: &Rule) -> bool {
    !matches!(
        rule.condition,
        Condition::None | Condition::Status { .. } | Condition::TimeLeft { .. }
    )
}

impl World {
    pub fn preview(&self, cell: Cell, rule: &Rule) -> Preview {
        let bags = self.passers.at(cell);
        let bags = bags.map(|bag| (*bag, rule.fits(bag, &self.flights))).collect();
        Preview { bags, day: asks_the_tag(rule).then(|| self.count_of_day(rule)) }
    }

    fn count_of_day(&self, rule: &Rule) -> (u32, u32) {
        let mut found = (0, 0);
        for (id, flight) in self.flights.active() {
            for arrival in &flight.arrivals {
                let bag = Passer {
                    kind: arrival.kind,
                    flight: id,
                    read: true,
                    priority: arrival.priority,
                    marked: arrival.marked,
                    screening: Screening::Unscreened,
                    is_early: false,
                    is_late: false,
                    left: None,
                };
                found.0 += u32::from(rule.fits(&bag, &self.flights));
                found.1 += 1;
            }
        }
        found
    }
}
