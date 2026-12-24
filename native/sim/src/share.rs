//! Codes players send each other: a machine, or a whole airport. A code comes from strangers, so
//! nothing in it is believed: it is short, it is whole, and every part of it is checked like an
//! order of the player before it stands anywhere.
//!
//! `BELOW2-` and base64url of a checksum and packed JSON. The number is the version of the format.
//! Codes of version 1 know nothing of gates and of the day: a guest gets a day of their own.

use std::sync::Arc;

use miniz_oxide::deflate::compress_to_vec;
use miniz_oxide::inflate::decompress_to_vec_with_limit;
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};

use crate::bag::Bags;
use crate::campaign::{Mode, Signed};
use crate::command::Command;
use crate::content::Content;
use crate::gates::Berth;
use crate::grid::{Cell, UPSTAIRS};
use crate::layout::Layout;
use crate::part::{Config, PartSpec};
use crate::rule::Condition;
use crate::trouble::Trouble;
use crate::world::World;

pub const VERSION: u32 = 2;
const MARK: &str = "BELOW";
/// No code of the game comes near these.
const LONGEST_CODE: usize = 100_000;
const LONGEST_TEXT: usize = 2_000_000;
pub const MOST_PARTS: usize = 6000;
/// No airport is wider or deeper than this.
const FARTHEST: i16 = 400;
/// Packs well enough; more takes longer than it saves.
const EFFORT: u8 = 8;
/// No airport is open for longer than this, or has grown by more percent.
const LONGEST_CAREER: u32 = 100_000;
/// A guest may build on with this.
const GUEST_MONEY: u32 = 50_000;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "is", rename_all = "snake_case", deny_unknown_fields)]
pub enum Shared {
    Blueprint {
        /// Where it was copied: rules about flights and gates mean something there only.
        airport: String,
        parts: Vec<PartSpec>,
    },
    Airport {
        airport: String,
        /// Pieces of land that were bought.
        parcels: Vec<usize>,
        works: Vec<String>,
        livery: u8,
        contracts: Vec<String>,
        parts: Vec<PartSpec>,
        /// Codes of flights with the number of the stand they leave from.
        #[serde(default)]
        gates: Vec<(String, u8)>,
        /// What tomorrow brings hangs on these.
        #[serde(default)]
        tomorrow: Option<Tomorrow>,
    },
}

/// Everything that makes a day the same for a guest as for the host.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Tomorrow {
    pub seed: u64,
    pub day: u32,
    /// Ticks since the airport opened: trays go on every few of them.
    pub clock: u32,
    /// Bags that came down so far. The second look opens every third one of those with an alarm.
    pub bags: u32,
    /// Percent of bags more than in the timetable, see [`crate::endless`].
    pub growth: u32,
    /// The trouble of the day was called off.
    pub is_calm: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ShareError {
    /// Some other text.
    NoCode,
    /// A letter is missing or wrong.
    Damaged,
    /// From a newer game.
    TooNew,
    /// It is whole, but no airport of this game looks like that.
    Impossible,
}

impl ShareError {
    pub const fn code(self) -> &'static str {
        match self {
            ShareError::NoCode => "no_code",
            ShareError::Damaged => "damaged",
            ShareError::TooNew => "too_new",
            ShareError::Impossible => "impossible",
        }
    }
}

impl Shared {
    pub fn encode(&self) -> String {
        let packed = pack(self);
        let bytes: Vec<u8> = checksum(&packed).to_le_bytes().into_iter().chain(packed).collect();
        format!("{MARK}{VERSION}-{}", to_letters(&bytes))
    }

    /// Reads a code. Spaces and line breaks of a chat do not matter.
    pub fn decode(text: &str) -> Result<Self, ShareError> {
        if text.len() > LONGEST_CODE {
            return Err(ShareError::NoCode);
        }
        let text: String = text.chars().filter(|letter| !letter.is_whitespace()).collect();
        let (version, letters) = text
            .strip_prefix(MARK)
            .and_then(|rest| rest.split_once('-'))
            .ok_or(ShareError::NoCode)?;
        let version: u32 = version.parse().map_err(|_| ShareError::NoCode)?;
        if version > VERSION {
            return Err(ShareError::TooNew);
        }
        let bytes = from_letters(letters).ok_or(ShareError::Damaged)?;
        let (sum, packed) = bytes.split_first_chunk().ok_or(ShareError::Damaged)?;
        if u32::from_le_bytes(*sum) != checksum(packed) {
            return Err(ShareError::Damaged);
        }
        unpack(packed).filter(Self::is_sane).ok_or(ShareError::Impossible)
    }

    pub fn airport(&self) -> &str {
        match self {
            Shared::Blueprint { airport, .. } | Shared::Airport { airport, .. } => airport,
        }
    }

    fn parts(&self) -> &[PartSpec] {
        match self {
            Shared::Blueprint { parts, .. } | Shared::Airport { parts, .. } => parts,
        }
    }

    /// Before anything is reckoned with its numbers.
    fn is_sane(&self) -> bool {
        let parts = self.parts();
        let is_sane_day = |tomorrow: &Tomorrow| {
            (1..=LONGEST_CAREER).contains(&tomorrow.day)
                && tomorrow.growth <= LONGEST_CAREER
                && tomorrow.clock.max(tomorrow.bags) <= u32::MAX / 2
        };
        let is_sane_day = match self {
            Shared::Airport { tomorrow, .. } => tomorrow.as_ref().is_none_or(is_sane_day),
            Shared::Blueprint { .. } => true,
        };
        is_sane_day
            && parts.len() <= MOST_PARTS
            && (matches!(self, Shared::Airport { .. }) || !parts.is_empty())
            && parts.iter().all(is_sane_part)
    }
}

/// Any data as few bytes.
pub(crate) fn pack<T: Serialize>(data: &T) -> Vec<u8> {
    let text = serde_json::to_vec(data).expect("codes hold plain data");
    compress_to_vec(&text, EFFORT)
}

/// Reads what somebody else packed. `None` for anything that is not whole.
pub(crate) fn unpack<T: DeserializeOwned>(packed: &[u8]) -> Option<T> {
    let text = decompress_to_vec_with_limit(packed, LONGEST_TEXT).ok()?;
    serde_json::from_slice(&text).ok()
}

pub(crate) fn is_near(cell: Cell) -> bool {
    let row = if cell.is_upstairs() { cell.y - UPSTAIRS } else { cell.y };
    (0..FARTHEST).contains(&cell.x) && (0..FARTHEST).contains(&row)
}

/// A part that could stand somewhere. Whether it can stand here is for the rules to say.
pub(crate) fn is_sane_part(part: &PartSpec) -> bool {
    is_near(part.cell)
        && part.partner().is_none_or(is_near)
        && !part.kind.is_fixed()
        && part.is_on_its_floor()
        && part.accepts(&part.config)
}

impl World {
    /// The whole airport as a code.
    pub fn share(&self) -> Shared {
        let bought = self.content.airport.parcels.iter().enumerate();
        let bought = bought.filter(|(id, parcel)| parcel.cost > 0 && self.layout.owns_parcel(*id));
        let gates = self.flights.active().map(|(id, flight)| {
            let code = self.content.airport.flights[usize::from(id)].code.clone();
            // Tomorrow's news will send this one away once more.
            let stand = match self.trouble {
                Some(Trouble::GateChange { flight, from, .. }) if flight == id => from,
                _ => flight.stand,
            };
            (code, stand)
        });
        let tomorrow = Tomorrow {
            seed: self.seed,
            day: self.books.day,
            clock: self.clock,
            bags: self.bags.next_serial(),
            growth: self.books.growth,
            is_calm: self.trouble.is_none(),
        };
        Shared::Airport {
            airport: self.content.airport.id.clone(),
            parcels: bought.map(|(id, _)| id).collect(),
            works: self.books.works.clone(),
            livery: self.books.livery,
            contracts: self.books.signed.iter().map(|signed| signed.contract.clone()).collect(),
            parts: own_parts(&self.layout),
            gates: gates.collect(),
            tomorrow: Some(tomorrow),
        }
    }

    /// Parts copied somewhere as they can stand here: rules nobody here can follow are gone.
    pub fn fit_parts(&self, airport: &str, mut parts: Vec<PartSpec>) -> Vec<PartSpec> {
        let is_home = airport == self.content.airport.id;
        for part in &mut parts {
            let is_local = part.rule().is_some_and(|rule| {
                matches!(rule.condition, Condition::Flight { .. } | Condition::Gate { .. })
            });
            if (is_local && !is_home) || !self.is_valid_config(part, &part.config) {
                part.config = Config::None;
            }
        }
        parts
    }

    /// Opens somebody's airport as a guest. Nothing of it reaches the career.
    pub fn visit(content: Arc<Content>, shared: Shared, seed: u64) -> Result<Self, ShareError> {
        let Shared::Airport { airport, parcels, works, livery, contracts, parts, gates, tomorrow } =
            shared
        else {
            return Err(ShareError::Impossible);
        };
        if airport != content.airport.id {
            return Err(ShareError::Impossible);
        }
        let mut world = Self::bare(content, tomorrow.map_or(seed, |tomorrow| tomorrow.seed));
        world.books.mode = Mode::Guest;
        world.books.parts.extend(world.content.airport.unlocks.iter().flatten());
        world.books.groups = (0..world.content.airport.unlocks.len()).collect();
        for parcel in parcels {
            if parcel >= world.layout.owned_parcels().len() {
                return Err(ShareError::Impossible);
            }
            world.layout.own_parcel(parcel);
        }
        for id in works {
            let gives = world.content.work(&id).map(|work| work.gives);
            let gives = gives.filter(|_| !world.has_work(&id)).ok_or(ShareError::Impossible)?;
            world.finish_work(&id, gives);
        }
        world.check_paint(livery).map_err(|_| ShareError::Impossible)?;
        world.books.livery = livery;
        world.books.signed.clear();
        for id in contracts {
            let contract = world.content.contract(&id).filter(|_| !world.books.has_signed(&id));
            let contract = contract.ok_or(ShareError::Impossible)?;
            if contract.needs.as_ref().is_some_and(|work| !world.has_work(work)) {
                return Err(ShareError::Impossible);
            }
            world.books.signed.push(Signed::new(&id, true));
        }
        world.books.money = u32::MAX;
        let plan = world.check_edit(&[], &parts).map_err(|_| ShareError::Impossible)?;
        if !plan.gone.is_empty() {
            return Err(ShareError::Impossible);
        }
        for part in plan.new {
            world.layout.place(part);
        }
        world.books.money = GUEST_MONEY;
        world.assemble_all();
        if let Some(Tomorrow { day, clock, bags, growth, .. }) = tomorrow {
            world.clock = clock;
            world.bags = Bags::with_next_serial(bags);
            world.books.day = day;
            world.books.growth = growth;
        }
        world.take_gates(&gates)?;
        world.prepare_day();
        if tomorrow.is_some_and(|tomorrow| tomorrow.is_calm) {
            world.call_off_trouble();
        }
        Ok(world)
    }
}

impl World {
    /// Sends flights where they leave from in the airport of the host. The others look for a gate.
    fn take_gates(&mut self, gates: &[(String, u8)]) -> Result<(), ShareError> {
        self.flights.list.iter_mut().for_each(|flight| flight.berth = Berth::New);
        for (code, stand) in gates {
            let flight = self.content.flight_id(code).filter(|_| {
                usize::from(*stand) < self.content.airport.stands.len()
                    && self.is_stand_built(*stand)
            });
            let flight = self.flights.get_mut(flight.ok_or(ShareError::Impossible)?);
            flight.stand = *stand;
            flight.berth = Berth::Chosen;
        }
        Ok(())
    }
}

impl World {
    /// The longest start of a list of parts that can stand here and be paid.
    pub fn affordable(&self, mut parts: Vec<PartSpec>) -> Vec<PartSpec> {
        let can_stand = |parts: &Vec<PartSpec>| {
            self.check(&Command::Edit { remove: Vec::new(), place: parts.clone() }).is_ok()
        };
        while !parts.is_empty() && !can_stand(&parts) {
            parts.truncate(parts.len() - (parts.len() / 32).max(1));
        }
        parts
    }
}

/// Everything the player has built, in the order of the floor.
fn own_parts(layout: &Layout) -> Vec<PartSpec> {
    let parts = layout.sorted_ids().into_iter().map(|id| &layout.part(id).spec);
    parts.filter(|spec| !spec.kind.is_fixed()).cloned().collect()
}

/// CRC-32 as in ZIP files.
fn checksum(bytes: &[u8]) -> u32 {
    let turn = |sum: u32| if sum & 1 == 1 { sum >> 1 ^ 0xedb8_8320 } else { sum >> 1 };
    let add = |sum: u32, byte: &u8| (0..8).fold(sum ^ u32::from(*byte), |sum, _| turn(sum));
    !bytes.iter().fold(!0, add)
}

const LETTERS: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";

/// Six bits a letter. Three bytes give four letters, a rest gives one letter more than bytes.
fn to_letters(bytes: &[u8]) -> String {
    let mut text = String::with_capacity(bytes.len() * 4 / 3 + 3);
    for chunk in bytes.chunks(3) {
        let bits = (0..3).fold(0, |bits, at| bits << 8 | u32::from(*chunk.get(at).unwrap_or(&0)));
        for at in 0..=chunk.len() {
            text.push(char::from(LETTERS[(bits >> (18 - 6 * at) & 63) as usize]));
        }
    }
    text
}

fn from_letters(text: &str) -> Option<Vec<u8>> {
    let mut bytes = Vec::with_capacity(text.len() * 3 / 4);
    for chunk in text.as_bytes().chunks(4) {
        if chunk.len() == 1 {
            return None;
        }
        let mut bits = 0;
        for at in 0..4 {
            let value = match chunk.get(at) {
                Some(letter) => LETTERS.iter().position(|known| known == letter)?,
                None => 0,
            };
            bits = bits << 6 | value as u32;
        }
        bytes.extend((1..chunk.len()).map(|at| (bits >> (24 - 8 * at)) as u8));
    }
    Some(bytes)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn letters_carry_every_length() {
        for length in 0..20_u8 {
            let bytes: Vec<u8> = (0..length).map(|byte| byte.wrapping_mul(97)).collect();
            assert_eq!(from_letters(&to_letters(&bytes)), Some(bytes));
        }
        assert_eq!(from_letters("AAAAB"), None);
        assert_eq!(from_letters("AA!A"), None);
    }

    #[test]
    fn the_checksum_is_the_common_one() {
        assert_eq!(checksum(b"123456789"), 0xcbf4_3926);
    }
}
