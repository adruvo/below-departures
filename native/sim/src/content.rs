//! Game data from `content/*.json`: what parts cost, what bags look like, airports with their
//! flights and contracts. [`Content::check`] finds mistakes a schema cannot see.

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};

use crate::bag::{BagKind, Nature};
use crate::grid::{Area, Cell, Dir};
use crate::part::{PartKind, PartSpec};
use crate::trouble::Troubles;
use crate::units::{HALF, LONGEST_BAG, seconds};
use crate::wish::{self, Wish};
use crate::works::{Gift, WorkDef};

/// Flights fit into rules and stands; more would not fit on a board either.
pub const MOST_FLIGHTS: usize = 96;

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PartInfo {
    /// Paid when placed, returned in full when removed.
    pub cost: u32,
    /// Energy per second while it works, in watts of a small kettle. Only medals use it.
    pub energy: u32,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct BagInfo {
    /// Room on the belt in length units, spacing included.
    pub length: i32,
    #[serde(default)]
    pub nature: Nature,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Airline {
    pub name: String,
    pub color: String,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Parcel {
    pub area: Area,
    /// 0: the airport owns it from the start.
    pub cost: u32,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Opening {
    pub cell: Cell,
    pub dir: Dir,
    /// Bags come in from the apron, from planes that have just landed.
    #[serde(default)]
    pub hatch: bool,
}

/// Bags of passengers who change planes. They all come down at once and were screened where they
/// came from.
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Transfer {
    pub source: u8,
    pub at: u32,
    pub bags: u32,
}

/// All times are seconds after the airport opens in the morning.
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FlightDef {
    /// Two letters painted on bags and signs.
    pub code: String,
    pub number: String,
    pub to: String,
    pub color: String,
    pub symbol: u8,
    pub airline: String,
    pub source: u8,
    pub stand: u8,
    /// First and last bag at the check-in desk.
    pub checkin: (u32, u32),
    /// The chute takes bags from `open` to `close`.
    pub open: u32,
    pub close: u32,
    pub bags: u32,
    pub mix: BTreeMap<BagKind, u32>,
    /// Percent of bags with a priority tag.
    #[serde(default)]
    pub priority: u32,
    #[serde(default)]
    pub transfers: Vec<Transfer>,
    /// The tower decides on the gate only this many seconds before it opens, on another one
    /// every day.
    #[serde(default)]
    pub announce: Option<u32>,
}

impl FlightDef {
    /// Bags of a day without trouble.
    pub fn all_bags(&self) -> u32 {
        self.bags + self.transfers.iter().map(|transfer| transfer.bags).sum::<u32>()
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ContractDef {
    pub id: String,
    pub airline: String,
    pub flights: Vec<String>,
    /// Offered from this day on.
    pub day: u32,
    /// Percent of bags that have to make it.
    pub target: u32,
    /// Money for every day on target.
    pub reward: u32,
    pub stamps: u32,
    /// The building work it waits for. Such a contract is a great one: it asks more than the others.
    #[serde(default)]
    pub needs: Option<String>,
    /// What the airline would like to see beyond its percent. Never needed for the goal.
    #[serde(default)]
    pub wish: Option<Wish>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Medals {
    /// Thousandths of bags delivered on time, bronze to gold.
    pub on_time: [u32; 3],
    /// Bags per hundred tiles.
    pub compact: [u32; 3],
    /// Energy per bag, bronze to gold, so falling.
    pub energy: [u32; 3],
}

const fn one() -> u8 {
    1
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Airport {
    pub id: String,
    /// Set when this is the schedule of one date, see [`crate::daily`].
    #[serde(skip)]
    pub date: Option<u32>,
    pub size: (i16, i16),
    /// 1, or 2 with a deck above the floor. Its cells start in row [`crate::grid::UPSTAIRS`].
    #[serde(default = "one")]
    pub floors: u8,
    pub security: bool,
    /// Winter comes in: animals only wait where the floor is heated.
    #[serde(default)]
    pub cold: bool,
    /// Length of the day, and what the clock shows at both ends (minutes after midnight).
    pub day_seconds: u32,
    pub clock: (u32, u32),
    pub money: u32,
    /// Paid for each delivered bag.
    pub fee: u32,
    pub parcels: Vec<Parcel>,
    #[serde(default)]
    pub solid: Vec<Area>,
    /// Tractors drive below the airport here. No part stands in their way, only carts pass above.
    #[serde(default)]
    pub tunnels: Vec<Area>,
    /// A yard in the open that the building goes around. Nobody builds machines there.
    #[serde(default)]
    pub court: Option<Area>,
    /// Pipes hang low here: belts and small machines only.
    #[serde(default)]
    pub low: Vec<Area>,
    /// All the parts together may not take more energy than this.
    #[serde(default)]
    pub power: Option<u32>,
    /// What there is of it on the first evening. Every further contract brings its share of the rest.
    #[serde(default)]
    pub first_power: Option<u32>,
    /// Parts that take another amount of energy here than elsewhere.
    #[serde(default)]
    pub energy: BTreeMap<PartKind, u32>,
    /// Parts of which there are only so many.
    #[serde(default)]
    pub most: BTreeMap<PartKind, u32>,
    /// What money can build for good.
    #[serde(default)]
    pub works: Vec<WorkDef>,
    /// The work an engineer can bring along for the first day.
    #[serde(default)]
    pub head_start: Option<String>,
    /// What it costs here to take something along to the next airport.
    #[serde(default)]
    pub farewell: BTreeMap<Gift, u32>,
    /// Heated grates in the floor. A belt on top of one is a warm belt.
    #[serde(default)]
    pub warm: Vec<Area>,
    /// Windows in the floor. Whoever is below sees the bags go by.
    #[serde(default)]
    pub glass: Vec<Cell>,
    pub sources: Vec<Opening>,
    pub stands: Vec<Opening>,
    /// Stands that belong together. A gate that is called late or changes stays in its pier.
    /// Empty: all stands are one.
    #[serde(default)]
    pub piers: Vec<Vec<u8>>,
    /// Parts that can be built from the first day.
    pub parts: Vec<PartKind>,
    /// Groups of parts that stamps unlock, one group per stamp.
    pub unlocks: Vec<Vec<PartKind>>,
    pub flights: Vec<FlightDef>,
    pub contracts: Vec<ContractDef>,
    /// Contracts signed before the first morning, and what the last engineer left behind.
    pub signed: Vec<String>,
    #[serde(default)]
    pub built: Vec<PartSpec>,
    #[serde(default)]
    pub troubles: Option<Troubles>,
    /// Contracts on target on one day that finish the airport.
    pub goal: u32,
    pub medals: Medals,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct Content {
    pub parts: BTreeMap<PartKind, PartInfo>,
    pub bags: BTreeMap<BagKind, BagInfo>,
    pub airlines: BTreeMap<String, Airline>,
    pub airport: Airport,
}

impl Content {
    /// `parts`, `bags`, `airlines` and one airport, each a JSON text.
    pub fn parse(parts: &str, bags: &str, airlines: &str, airport: &str) -> Result<Self, String> {
        fn read<T: serde::de::DeserializeOwned>(name: &str, text: &str) -> Result<T, String> {
            serde_json::from_str(text).map_err(|error| format!("{name}: {error}"))
        }
        let mut content = Self {
            parts: read("parts", parts)?,
            bags: read("bags", bags)?,
            airlines: read("airlines", airlines)?,
            airport: read("airport", airport)?,
        };
        for (kind, energy) in &content.airport.energy {
            if let Some(part) = content.parts.get_mut(kind) {
                part.energy = *energy;
            }
        }
        let problems = content.check();
        if problems.is_empty() { Ok(content) } else { Err(problems.join("\n")) }
    }

    pub fn part(&self, kind: PartKind) -> &PartInfo {
        &self.parts[&kind]
    }

    pub fn bag(&self, kind: BagKind) -> &BagInfo {
        &self.bags[&kind]
    }

    /// Length of a bag, averaged over everything that flies from here.
    pub fn ordinary_length(&self) -> u32 {
        let (mut length, mut bags) = (0, 0);
        for flight in &self.airport.flights {
            let shares: u32 = flight.mix.values().sum();
            for (kind, share) in &flight.mix {
                let count = flight.bags * share;
                length += u64::from(count) * self.bag(*kind).length as u64 / u64::from(shares);
                bags += u64::from(count) / u64::from(shares);
            }
        }
        (length / bags.max(1)) as u32
    }

    pub fn contract(&self, id: &str) -> Option<&ContractDef> {
        self.airport.contracts.iter().find(|contract| contract.id == id)
    }

    pub fn flight_id(&self, code: &str) -> Option<u8> {
        self.airport.flights.iter().position(|flight| flight.code == code).map(|id| id as u8)
    }

    /// The stands a flight of `stand` may be sent to by the tower.
    pub fn pier_of(&self, stand: u8) -> Vec<u8> {
        let mine = self.airport.piers.iter().find(|pier| pier.contains(&stand));
        mine.cloned().unwrap_or_else(|| (0..self.airport.stands.len() as u8).collect())
    }

    pub fn day_ticks(&self) -> u32 {
        seconds(self.airport.day_seconds)
    }

    /// Problems in the data, empty when it is fine.
    pub fn check(&self) -> Vec<String> {
        let mut problems = Vec::new();
        for kind in PartKind::ALL {
            if !self.parts.contains_key(&kind) {
                problems.push(format!("part {kind:?} has no entry"));
            }
        }
        for kind in BagKind::ALL {
            match self.bags.get(&kind) {
                None => problems.push(format!("bag {kind:?} has no entry")),
                Some(bag) if bag.length < HALF / 2 || bag.length > LONGEST_BAG => {
                    problems.push(format!("bag {kind:?} has a length no belt can carry"));
                }
                Some(_) => {}
            }
        }
        self.check_airport(&mut problems);
        self.check_flights(&mut problems);
        self.check_contracts(&mut problems);
        self.check_works(&mut problems);
        problems
    }

    fn check_airport(&self, problems: &mut Vec<String>) {
        let airport = &self.airport;
        let (width, height) = airport.size;
        if !(1..=2).contains(&airport.floors) {
            problems.push("an airport has one floor or two".into());
        }
        let inside = |cell: Cell| {
            let (below, exists) = (cell.downstairs(), !cell.is_upstairs() || airport.floors > 1);
            exists && below.x >= 0 && below.y >= 0 && below.x < width && below.y < height
        };
        for opening in airport.sources.iter().chain(&airport.stands) {
            if !inside(opening.cell) {
                problems.push(format!("opening at {:?} is outside", opening.cell));
            }
        }
        if airport.first_power > airport.power {
            problems.push("the first evening has more power than there is".into());
        }
        if airport.goal as usize > airport.contracts.len() || airport.goal == 0 {
            problems.push("the goal needs more contracts than there are".into());
        }
        if airport.clock.0 >= airport.clock.1 || airport.day_seconds == 0 {
            problems.push("the day has no length".into());
        }
        if airport.troubles.as_ref().is_some_and(|plan| plan.every == 0 || plan.kinds.is_empty()) {
            problems.push("trouble without a kind or a rhythm".into());
        }
        let mut stands: Vec<u8> = airport.piers.concat();
        stands.sort_unstable();
        if !stands.is_empty() && !stands.into_iter().eq(0..airport.stands.len() as u8) {
            problems.push("every stand belongs to one pier".into());
        }
        let is_court = |cell| airport.court.is_some_and(|court| court.contains(cell));
        if airport.parcels.iter().flat_map(|parcel| parcel.area.cells()).any(is_court) {
            problems.push("a piece of land reaches into the yard".into());
        }
        if !airport.parcels.iter().any(|parcel| parcel.cost == 0) {
            problems.push("no ground to start on".into());
        }
    }

    fn check_flights(&self, problems: &mut Vec<String>) {
        let airport = &self.airport;
        if airport.flights.len() > MOST_FLIGHTS {
            problems.push(format!("more than {MOST_FLIGHTS} flights"));
        }
        let mut codes = BTreeSet::new();
        for flight in &airport.flights {
            let code = &flight.code;
            if code.chars().count() != 2 || !codes.insert(code) {
                problems.push(format!("flight code {code} is not two letters or used twice"));
            }
            if !self.airlines.contains_key(&flight.airline) {
                problems.push(format!("flight {code}: unknown airline"));
            }
            if flight.source as usize >= airport.sources.len()
                || flight.stand as usize >= airport.stands.len()
            {
                problems.push(format!("flight {code}: no such hall or stand"));
            }
            let ordered = flight.checkin.0 < flight.checkin.1
                && flight.checkin.1 < flight.close
                && flight.open < flight.close
                && flight.close < airport.day_seconds;
            if !ordered {
                problems.push(format!("flight {code}: times out of order"));
            }
            for transfer in &flight.transfers {
                let hatch = airport.sources.get(transfer.source as usize);
                if hatch.is_none_or(|opening| !opening.hatch) || transfer.at + 8 >= flight.close {
                    problems.push(format!("flight {code}: transfer that cannot arrive"));
                }
            }
            if airport.sources.get(flight.source as usize).is_some_and(|opening| opening.hatch) {
                problems.push(format!("flight {code}: checks in at a hatch"));
            }
            if flight.bags == 0 || flight.mix.values().sum::<u32>() == 0 {
                problems.push(format!("flight {code}: nothing to load"));
            }
        }
        for (index, a) in airport.flights.iter().enumerate() {
            for b in &airport.flights[index + 1..] {
                let apart = a.close <= b.open || b.close <= a.open;
                if a.stand == b.stand && !apart {
                    problems.push(format!("{} and {} share stand {}", a.code, b.code, a.stand));
                }
            }
        }
    }

    fn check_contracts(&self, problems: &mut Vec<String>) {
        let mut taken = BTreeSet::new();
        for contract in &self.airport.contracts {
            for code in &contract.flights {
                if self.flight_id(code).is_none() || !taken.insert(code) {
                    problems.push(format!("contract {}: flight {code} is wrong", contract.id));
                }
            }
            if contract.target > 100 || contract.flights.is_empty() {
                problems.push(format!("contract {} cannot be judged", contract.id));
            }
            if let Some(wish) = &contract.wish {
                problems.extend(wish.problems(contract, self));
            }
        }
        problems.extend(wish::check_windows(self));
        for id in &self.airport.signed {
            if self.contract(id).is_none() {
                problems.push(format!("signed contract {id} does not exist"));
            }
        }
    }
}
