//! What a letter would bring down tomorrow, against what the hall can take: told before anybody signs.

use serde::Serialize;

use crate::bag::Nature;
use crate::command::Command;
use crate::flight::Arrival;
use crate::grid::Cell;
use crate::node::{PATIENCE_TICKS, TOWER_BAGS};
use crate::part::PartKind;
use crate::rates;
use crate::shape;
use crate::world::World;

/// A queue before the scanner takes up so many percent more than it lets through.
const SLACK: u32 = 110;

/// An opening that one scanner is not enough for.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
pub struct Rush {
    pub hall: usize,
    /// Bags in its busiest minute, from everybody who flies tomorrow.
    pub peak: u32,
    /// Bags a minute that one scanner takes.
    pub takes: u32,
    /// So many scanners side by side it needs.
    pub scanners: u32,
    pub cell: Cell,
}

/// Animals that are down before their gate opens, and the places for them.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
pub struct Beds {
    pub animals: u32,
    /// Stores that everybody who waits with them fills.
    pub stores: u32,
    /// Stores that stand over a warm grate, a tower counted by its places.
    pub warm: u32,
    /// The grate nearest to their gate.
    pub cell: Cell,
}

/// The two things nobody sees in a letter before it is too late.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
pub struct Outlook {
    pub rushes: Vec<Rush>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub beds: Option<Beds>,
}

impl World {
    /// Nothing for a contract that nobody can sign tonight. `person` is empty where only one asks.
    pub fn outlook(&self, contract: &str, person: &str) -> Outlook {
        let mut tomorrow = self.clone();
        let contract = contract.to_owned();
        let order = if person.is_empty() {
            Command::SignContract { contract: contract.clone() }
        } else {
            Command::SignFor { contract: contract.clone(), person: person.to_owned() }
        };
        if tomorrow.apply(order).is_err() {
            return Outlook::default();
        }
        tomorrow.outlook_of(&contract)
    }

    /// The same for a contract that is signed.
    pub fn outlook_of(&self, contract: &str) -> Outlook {
        let ids = self.flights_of(contract);
        Outlook { rushes: self.rushes(&ids), beds: self.beds(&ids) }
    }

    /// The same for everybody who has signed for tomorrow.
    pub fn outlook_now(&self) -> Outlook {
        let ids: Vec<u8> = self.flights.active().map(|(id, _)| id).collect();
        Outlook { rushes: self.rushes(&ids), beds: self.beds(&ids) }
    }

    fn flights_of(&self, contract: &str) -> Vec<u8> {
        let flights = self.content.contract(contract).map(|found| &found.flights);
        let ids = flights.into_iter().flatten().filter_map(|code| self.content.flight_id(code));
        ids.collect()
    }

    /// The halls these flights use, while there are fewer scanners than all halls need together.
    fn rushes(&self, flights: &[u8]) -> Vec<Rush> {
        let Some(takes) = rates::of(&self.content, PartKind::Scanner) else { return Vec::new() };
        let halls = self.forecast().halls;
        let needs = |peak: u32| (peak * 100).div_ceil(takes * SLACK);
        let standing = |kind| self.layout.iter().filter(|(_, part)| part.spec.kind == kind).count();
        let is_enough = standing(PartKind::Scanner) as u32 >= halls.iter().map(|hall| needs(hall.peak)).sum()
            // The big one never holds anybody up.
            || standing(PartKind::BigScanner) > 0;
        if !self.content.airport.security || is_enough {
            return Vec::new();
        }
        let used = |hall: usize| {
            flights.iter().any(|id| {
                self.flights.get(*id).arrivals.iter().any(|bag| usize::from(bag.source) == hall)
            })
        };
        halls
            .iter()
            .enumerate()
            .filter(|(hall, load)| needs(load.peak) > 1 && used(*hall))
            .map(|(hall, load)| Rush {
                hall,
                peak: load.peak,
                takes,
                scanners: needs(load.peak),
                cell: self.content.airport.sources[hall].cell,
            })
            .collect()
    }

    /// The flight whose animals ask for most, while there are fewer warm places than that.
    fn beds(&self, flights: &[u8]) -> Option<Beds> {
        if !self.content.airport.cold {
            return None;
        }
        let warm = self.warm_stores();
        let all = flights.iter().filter_map(|id| self.beds_of(*id, warm));
        all.filter(|beds| beds.warm < beds.stores).max_by_key(|beds| beds.stores)
    }

    fn beds_of(&self, id: u8, warm: u32) -> Option<Beds> {
        let content = &self.content;
        let flight = self.flights.get(id);
        let is_alive = |bag: &&Arrival| content.bag(bag.kind).nature == Nature::Alive;
        let early = || flight.arrivals.iter().filter(|bag| bag.tick + PATIENCE_TICKS < flight.open);
        let animals = early().filter(is_alive).count() as u32;
        if animals == 0 {
            return None;
        }
        let length: i32 = early().map(|bag| content.bag(bag.kind).length).sum();
        let stores = (length as u32).div_ceil(shape::store_length() as u32);
        let stand = content.airport.stands[usize::from(flight.stand)].cell;
        let grates = content.airport.warm.iter().flat_map(|area| area.cells());
        let cell = grates.min_by_key(|cell| cell.x.abs_diff(stand.x) + cell.y.abs_diff(stand.y))?;
        Some(Beds { animals, stores, warm, cell })
    }

    fn warm_stores(&self) -> u32 {
        let of_tower = TOWER_BAGS as u32 / rates::places_of_store(&self.content);
        self.layout
            .iter()
            .map(|(_, part)| match part.spec.kind {
                PartKind::Tower => of_tower,
                PartKind::Store => {
                    u32::from(part.spec.cells().all(|cell| self.layout.is_warm(cell)))
                }
                _ => 0,
            })
            .sum()
    }
}
