//! Codes players send each other: a machine, or a whole airport. A code comes from strangers, so
//! nothing in it is believed: it is short, it is whole, and every part of it is checked like an
//! order of the player before it stands anywhere.
//!
//! `BELOW3-` and base64url of a checksum and packed JSON. The number is the version of the format.
//! Codes of version 1 know nothing of gates and of the day: a guest gets a day of their own. Since
//! version 3 a code says what its numbers stand for.

mod guest;
mod letters;

use miniz_oxide::deflate::compress_to_vec;
use miniz_oxide::inflate::decompress_to_vec_with_limit;
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};

use crate::content::{Content, Names};
use crate::evening::night::Eve;
use crate::grid::{Cell, UPSTAIRS};
use crate::part::PartSpec;
use crate::refs::{Ref, Refs};
use crate::save::old;
use letters::{from_letters, to_letters};

pub(crate) use letters::checksum;

pub const VERSION: u32 = 3;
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

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "is", rename_all = "snake_case", deny_unknown_fields)]
pub enum Shared {
    Blueprint {
        /// Where it was copied: rules about flights and gates mean something there only.
        airport: String,
        /// Of the flights and gates in its rules.
        #[serde(default)]
        names: Names,
        parts: Vec<PartSpec>,
    },
    Airport {
        airport: String,
        /// Of the flights, gates and pieces of land in it.
        #[serde(default)]
        names: Names,
        /// Pieces of land that were bought.
        parcels: Vec<usize>,
        works: Vec<String>,
        livery: u8,
        contracts: Vec<String>,
        parts: Vec<PartSpec>,
        /// Codes of flights with the stand they leave from.
        #[serde(default)]
        gates: Vec<(String, u8)>,
        /// What tomorrow brings hangs on these.
        #[serde(default)]
        tomorrow: Option<Tomorrow>,
        /// Where the airport goes by a calendar.
        #[serde(default, skip_serializing_if = "Option::is_none")]
        eve: Option<Box<Eve>>,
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
        let mut shared: Self = unpack(packed).ok_or(ShareError::Impossible)?;
        if version < 3 {
            *shared.names_mut() = old::names_of(shared.airport());
        }
        Some(shared).filter(Self::is_sane).ok_or(ShareError::Impossible)
    }

    pub fn airport(&self) -> &str {
        match self {
            Shared::Blueprint { airport, .. } | Shared::Airport { airport, .. } => airport,
        }
    }

    fn names(&self) -> &Names {
        match self {
            Shared::Blueprint { names, .. } | Shared::Airport { names, .. } => names,
        }
    }

    fn names_mut(&mut self) -> &mut Names {
        match self {
            Shared::Blueprint { names, .. } | Shared::Airport { names, .. } => names,
        }
    }

    pub fn parts(&self) -> &[PartSpec] {
        match self {
            Shared::Blueprint { parts, .. } | Shared::Airport { parts, .. } => parts,
        }
    }

    /// Whether every number in it has a name.
    fn is_explained(&self) -> bool {
        let mut is_explained = true;
        self.clone().refs(&mut |one| {
            is_explained &= match one {
                Ref::Flight(number) => usize::from(*number) < self.names().flights.len(),
                Ref::Stand(number) => usize::from(*number) < self.names().stands.len(),
                Ref::Parcel(number) => *number < self.names().parcels.len(),
                Ref::Hall(_) | Ref::Unlock(_) | Ref::Cell(_) => true,
            };
            true
        });
        is_explained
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
            && self.is_explained()
    }

    /// Keeps only the names something in here speaks of.
    pub(crate) fn with_names_used(mut self) -> Self {
        let all = std::mem::take(self.names_mut());
        let mut used = Names::default();
        self.refs(&mut |one| match one {
            Ref::Flight(number) => note(number, &all.flights, &mut used.flights),
            Ref::Stand(number) => note(number, &all.stands, &mut used.stands),
            Ref::Parcel(number) => note(number, &all.parcels, &mut used.parcels),
            Ref::Hall(_) | Ref::Unlock(_) | Ref::Cell(_) => true,
        });
        *self.names_mut() = used;
        self
    }

    /// The same with the numbers of today. What the airport has no more is gone from it.
    pub(crate) fn at_home(mut self, content: &Content) -> Self {
        let today = Names::of(&content.airport);
        let numbers = std::mem::replace(self.names_mut(), today.clone()).numbers_in(&today);
        self.refs(&mut |one| numbers.give(one));
        self
    }

    /// Parts that were copied, as a code. Without the airport nothing local can be said about them.
    pub fn blueprint(content: &Content, parts: Vec<PartSpec>) -> Self {
        let airport = &content.airport;
        let names = Names::of(airport);
        Shared::Blueprint { airport: airport.id.clone(), names, parts }.with_names_used()
    }

    /// Parts as profiles kept them before codes had names.
    pub fn old_blueprint(airport: &str, parts: Vec<PartSpec>) -> Self {
        let names = old::names_of(airport);
        Shared::Blueprint { airport: airport.to_owned(), names, parts }.with_names_used()
    }
}

/// Gives a name its place among those that were used.
fn note<T: Copy + TryFrom<usize>>(number: &mut T, all: &[String], used: &mut Vec<String>) -> bool
where
    usize: TryFrom<T>,
{
    let name = usize::try_from(*number).ok().and_then(|number| all.get(number));
    let Some(name) = name else { return false };
    let place = used.iter().position(|other| other == name).unwrap_or_else(|| {
        used.push(name.clone());
        used.len() - 1
    });
    T::try_from(place).is_ok_and(|place| {
        *number = place;
        true
    })
}

impl Refs for Shared {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        match self {
            Shared::Blueprint { parts, .. } => parts.refs(see),
            Shared::Airport { parcels, parts, gates, .. } => {
                parcels.retain_mut(|parcel| see(Ref::Parcel(parcel)));
                gates.retain_mut(|(_, stand)| see(Ref::Stand(stand)));
                parts.refs(see)
            }
        }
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
