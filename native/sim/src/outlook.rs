//! What a letter would bring down tomorrow, against what the hall can take: told before anybody signs.

use serde::{Deserialize, Serialize};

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
/// A grate so many fields from a gate belongs to it.
const AT_THE_GATE: u16 = 3;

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

/// How long the gate of a flight is open, and what gets through it in that time.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct Door {
    pub gate: u8,
    pub bags: u32,
    /// Ticks.
    pub open: u32,
    /// Bags that one plain belt loads while it is open.
    pub plain: u32,
}

/// A flight with more bags than one plain belt loads.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
pub struct Tight {
    pub flight: u8,
    #[serde(flatten)]
    pub door: Door,
    /// Bags that a fast belt loads in the same time.
    pub fast: u32,
}

/// Animals that leave from a gate without a warm grate.
#[derive(Clone, Debug, PartialEq, Eq, Serialize)]
pub struct Cold {
    pub flight: u8,
    pub gate: u8,
    /// Gates that have one.
    pub warm: Vec<u8>,
}

/// What nobody sees in a letter before it is too late.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
pub struct Outlook {
    pub rushes: Vec<Rush>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub beds: Option<Beds>,
    pub doors: Vec<Tight>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub cold: Option<Cold>,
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
        self.outlook_for(&self.flights_of(contract))
    }

    /// The same for everybody who has signed for tomorrow.
    pub fn outlook_now(&self) -> Outlook {
        let ids: Vec<u8> = self.flights.active().map(|(id, _)| id).collect();
        self.outlook_for(&ids)
    }

    fn outlook_for(&self, ids: &[u8]) -> Outlook {
        Outlook {
            rushes: self.rushes(ids),
            beds: self.beds(ids),
            doors: ids.iter().filter_map(|id| self.tight(*id)).collect(),
            cold: ids.iter().find_map(|id| self.cold(*id)),
        }
    }

    pub fn door(&self, id: u8) -> Door {
        let flight = self.flights.get(id);
        let open = flight.close.saturating_sub(flight.open);
        Door {
            gate: flight.stand,
            bags: flight.arrivals.len() as u32,
            open,
            plain: rates::loads(&self.content, PartKind::Belt, open),
        }
    }

    fn tight(&self, id: u8) -> Option<Tight> {
        let door = self.door(id);
        let fast = rates::loads(&self.content, PartKind::FastBelt, door.open);
        (door.bags > door.plain).then_some(Tight { flight: id, door, fast })
    }

    fn cold(&self, id: u8) -> Option<Cold> {
        let warm = self.warm_gates();
        let gate = self.flights.get(id).stand;
        let is_cold = self.waits_with_animals(id) && !warm.is_empty() && !warm.contains(&gate);
        is_cold.then_some(Cold { flight: id, gate, warm })
    }

    /// Whether animals of a flight are down so early that they lose their patience on a cold floor.
    pub(crate) fn waits_with_animals(&self, id: u8) -> bool {
        let flight = self.flights.get(id);
        self.content.airport.cold
            && flight.arrivals.iter().any(|bag| {
                bag.tick + PATIENCE_TICKS < flight.open
                    && self.content.bag(bag.kind).nature == Nature::Alive
            })
    }

    /// Gates with a warm grate right below them.
    pub(crate) fn warm_gates(&self) -> Vec<u8> {
        let airport = &self.content.airport;
        let is_warm = |gate: &crate::content::Opening| {
            let cells = airport.warm.iter().flat_map(|area| area.cells());
            cells.into_iter().any(|cell| {
                cell.x.abs_diff(gate.cell.x) + cell.y.abs_diff(gate.cell.y) <= AT_THE_GATE
            })
        };
        let gates = airport.stands.iter().enumerate().filter(|(_, gate)| is_warm(gate));
        gates.map(|(gate, _)| gate as u8).collect()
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
