//! Game data from `content/*.json`: what parts cost, what bags look like, airports with their
//! flights and contracts. The files speak of names, everything in here of numbers, see [`Names`].

mod check;
pub mod index;
mod names;
mod stories;

use std::collections::BTreeMap;
use std::sync::Arc;

use serde::de::IgnoredAny;
use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::bag::{BagKind, Nature};
use crate::books::{Gift, works::WorkDef};
use crate::content::stories::{Stories, steps_at};
use crate::evening::Calendar;
use crate::grid::{Area, Cell, Dir};
use crate::incident::{EffectDef, IncidentDef, Troubles};
use crate::keepsake::Keepsakes;
use crate::part::{PartKind, PartSpec};
use crate::scenario::{Play, Scenario};
use crate::share::checksum;
use crate::units::seconds;
use crate::wish::Wish;

pub use names::Names;
pub(crate) use names::Numbers;

/// Flights fit into rules and stands; more would not fit on a board either.
pub const MOST_FLIGHTS: usize = 96;

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PartInfo {
    /// Paid when placed, returned in full when removed.
    pub cost: u32,
    /// Energy per second while it works, in watts of a small kettle. Only medals use it.
    pub energy: u32,
    /// How it is laid and sold. That is up to the build bar of the game.
    #[serde(default, skip_serializing)]
    pub bar: IgnoredAny,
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
    /// Who speaks for it, by the name of the picture.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub person: Option<String>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Parcel {
    pub id: String,
    pub area: Area,
    /// 0: the airport owns it from the start.
    pub cost: u32,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Opening {
    pub id: String,
    pub cell: Cell,
    pub dir: Dir,
    /// Bags come in from the apron, from planes that have just landed.
    #[serde(default)]
    pub hatch: bool,
}

/// Parts that one stamp unlocks together.
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Unlock {
    pub id: String,
    pub parts: Vec<PartKind>,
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
    /// Two letters painted on bags and signs, and the name of the flight everywhere else.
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
    #[serde(default, skip_serializing_if = "Option::is_none")]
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
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub needs: Option<String>,
    /// What the airline would like to see beyond its percent. Never needed for the goal.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub wish: Option<Wish>,
    /// What comes of it when its wish is fulfilled for the first time: money, stamps, a flag.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub thanks: Vec<EffectDef>,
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
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub court: Option<Area>,
    /// Pipes hang low here: belts and small machines only.
    #[serde(default)]
    pub low: Vec<Area>,
    /// All the parts together may not take more energy than this.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub power: Option<u32>,
    /// What there is of it on the first evening. Every further contract brings its share of the rest.
    #[serde(default, skip_serializing_if = "Option::is_none")]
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
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub head_start: Option<String>,
    /// What it costs here to take something along to the next airport.
    #[serde(default)]
    pub farewell: BTreeMap<Gift, u32>,
    /// Heated grates in the floor. A belt on top of one is a warm belt.
    #[serde(default)]
    pub warm: Vec<Area>,
    /// Ground that is taped off. Nothing new is built there, and what stands there stands still.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub tape: Vec<Area>,
    /// Parts that stand still everywhere.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub rests: Vec<PartKind>,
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
    /// What stamps buy, one group for each.
    pub unlocks: Vec<Unlock>,
    pub flights: Vec<FlightDef>,
    pub contracts: Vec<ContractDef>,
    /// Flights that come today without a contract.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub guests: Vec<String>,
    /// Whether its evenings are written down in `content/evenings`.
    #[serde(default)]
    pub evenings: bool,
    /// Contracts signed before the first morning, and what the last engineer left behind.
    pub signed: Vec<String>,
    #[serde(default)]
    pub built: Vec<PartSpec>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub troubles: Option<Troubles>,
    /// What only happens here.
    #[serde(default)]
    pub incidents: BTreeMap<String, IncidentDef>,
    /// Contracts on target on one day that finish the airport.
    pub goal: u32,
    pub medals: Medals,
}

#[derive(Clone, Debug)]
pub struct Content {
    pub parts: BTreeMap<PartKind, PartInfo>,
    pub bags: BTreeMap<BagKind, BagInfo>,
    pub airlines: BTreeMap<String, Airline>,
    /// What can happen anywhere.
    pub incidents: BTreeMap<String, IncidentDef>,
    /// Ways to play, see [`crate::scenario`].
    pub scenarios: BTreeMap<String, Scenario>,
    pub airport: Airport,
    pub play: Play,
    /// The evenings of a career, where they are written down.
    pub calendar: Option<Arc<Calendar>>,
    pub keepsakes: Arc<Keepsakes>,
    revision: u32,
}

impl Content {
    /// One airport with everything that is the same everywhere. `text` gives the text of a file in
    /// `content/`.
    pub fn read<Text: AsRef<str>>(
        airport_id: &str,
        text: impl Fn(&str) -> Text,
    ) -> Result<Self, String> {
        fn parse<T: serde::de::DeserializeOwned>(
            path: &str,
            text: impl AsRef<str>,
        ) -> Result<T, String> {
            serde_json::from_str(text.as_ref()).map_err(|error| format!("{path}: {error}"))
        }
        let file = format!("airports/{airport_id}.json");
        let mut airport: Value = parse(&file, text(&file))?;
        let names = Names::declared(&airport)?;
        names.number(&mut airport)?;
        let scenarios = parse("scenarios.json", text("scenarios.json"))?;
        let mut content = Self {
            parts: parse("parts.json", text("parts.json"))?,
            bags: parse("bags.json", text("bags.json"))?,
            airlines: parse("airlines.json", text("airlines.json"))?,
            incidents: parse("incidents.json", text("incidents.json"))?,
            play: Play::career(&scenarios).ok_or("scenarios.json: no career")?,
            scenarios,
            airport: serde_json::from_value(airport).map_err(|error| format!("{file}: {error}"))?,
            calendar: None,
            keepsakes: Arc::new(parse("keepsakes.json", text("keepsakes.json"))?),
            revision: 0,
        };
        let stories: Stories = parse("stories.json", text("stories.json"))?;
        content.airport.incidents.extend(steps_at(airport_id, stories, &names)?);
        let lists = (&content.parts, &content.bags, &content.airlines);
        let all = (lists, &content.incidents, &content.scenarios, &content.airport);
        let all = serde_json::to_vec(&all).expect("content holds plain data");
        content.revision = checksum(&all);
        for (kind, energy) in &content.airport.energy {
            if let Some(part) = content.parts.get_mut(kind) {
                part.energy = *energy;
            }
        }
        let problems = content.check();
        if !problems.is_empty() {
            return Err(problems.join("\n"));
        }
        if content.airport.evenings {
            let text = text(&format!("evenings/{airport_id}.json"));
            content.take_calendar(text.as_ref())?;
        }
        Ok(content)
    }

    /// Guests have their numbers from the first day on, so that no other flight ever changes its own.
    fn take_calendar(&mut self, text: &str) -> Result<(), String> {
        let calendar = Calendar::read(text, self)?;
        let cards = calendar.evenings.iter().chain(&calendar.reserve);
        self.airport.flights.extend(cards.flat_map(|card| card.guests.iter().cloned()));
        let both = [self.revision.to_le_bytes(), checksum(text.as_bytes()).to_le_bytes()];
        self.revision = checksum(&both.concat());
        self.calendar = Some(Arc::new(calendar));
        Ok(())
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

    pub fn incident(&self, id: &str) -> Option<&IncidentDef> {
        self.airport.incidents.get(id).or_else(|| self.incidents.get(id))
    }

    pub fn flight_id(&self, code: &str) -> Option<u8> {
        self.airport.flights.iter().position(|flight| flight.code == code).map(|id| id as u8)
    }

    /// The stands a flight of `stand` may be sent to by the tower.
    pub fn pier_of(&self, stand: u8) -> Vec<u8> {
        let mine = self.airport.piers.iter().find(|pier| pier.contains(&stand));
        mine.cloned().unwrap_or_else(|| (0..self.airport.stands.len() as u8).collect())
    }

    /// Another number for every state of the files. A save that knows another one is looked at for
    /// what this version has no more.
    pub const fn revision(&self) -> u32 {
        self.revision
    }

    /// Another number whenever the same orders may give another day: scores of one edition can be
    /// compared and proven.
    pub fn edition(&self) -> u32 {
        checksum(&[self.revision.to_le_bytes(), crate::RULES.to_le_bytes()].concat())
    }

    pub fn day_ticks(&self) -> u32 {
        seconds(self.airport.day_seconds)
    }
}
