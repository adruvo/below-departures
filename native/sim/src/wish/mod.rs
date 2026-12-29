//! What an airline wishes beyond its percent: a condition on the way its bags take or on the hour
//! they take it. The percent of a contract is what counts for the goal. A wish never does; one that
//! was missed costs nothing and stays open for the next day.
//!
//! A [`Wish`] is data on a contract. Each has one sentence, can be seen on the floor, and is judged
//! by facts alone: [`judge`] looks at the record of a single bag ([`crate::trace`]), [`group`] at
//! the order of loading, at two contracts or at the hall as a whole. [`ledger`] keeps the count of
//! the day and the first bag that broke it, [`verdict`] says how that is told.

use serde::{Deserialize, Serialize};

use crate::bag::{BagKind, Nature};
use crate::content::{Content, ContractDef, FlightDef};
use crate::grid::{Area, Cell};

pub(crate) mod clock;
mod group;
pub(crate) mod judge;
pub mod ledger;
pub mod verdict;

pub use ledger::{Progress, Watched, Wishes};
pub use verdict::{Breach, Outcome, Slip, Who, WishReport};

/// Fewer fields of glass are hard to find on the way, more are no detour.
const WINDOWS: std::ops::RangeInclusive<usize> = 6..=10;
/// A strip is a detour, not a wall.
const LARGEST_STRIP: usize = 60;
/// Under a telescope there may be more: belts lie there, they only stand for a while.
const LARGEST_QUIET: usize = 160;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "snake_case", deny_unknown_fields)]
pub enum Wish {
    /// Every bag passes a window in the floor.
    Window {},
    /// No bag is ever on a belt faster than the ordinary one, or on a cart.
    Walk {},
    /// So many percent of the bags of each plane are in within so many seconds of the first.
    Together {
        #[serde(default = "everybody")]
        percent: u32,
        seconds: u32,
    },
    /// Two flights have so many percent of their bags within so many seconds of each other.
    NeckAndNeck { percent: u32, seconds: u32 },
    /// Every bag of a kind stands so many seconds without a break on a heated grate or in a tower.
    Nap { bag: BagKind, seconds: u32 },
    /// Every bag is in its plane so many seconds after it came down.
    Prompt { seconds: u32 },
    /// Nothing else is loaded before so many percent of the bags of a kind are in.
    FirstIn { bag: BagKind, percent: u32 },
    /// No bag is pushed more often than this, and none drops.
    KidGloves { pushes: u32 },
    /// The last so many percent loaded are of this kind.
    LastIn { bag: BagKind, percent: u32 },
    /// Between two times the hall draws no more than so many percent of what it draws otherwise.
    Silence { from: u32, to: u32, percent: u32 },
    /// Its bags take no more power each than this.
    Thrifty { most: u32 },
    /// Nothing stands on a strip of the floor all day.
    OffLimits { strip: Area },
    /// No belt between the hall and the gate carries more than so many percent of its bags.
    Spread { percent: u32 },
    /// No bag comes down to the lower floor before its gate is open.
    Upstairs {},
    /// Never on one belt with a bag of that contract. When it is its own, its two flights keep apart.
    Apart { contract: String },
    /// Every bag rides once around on a loop.
    Lap {},
    /// Two kinds take turns at the gate, with so many percent out of turn at most.
    Pairs { bags: [BagKind; 2], percent: u32 },
    /// Every bag rides on a cart for so many fields without getting off.
    Ride { fields: u32 },
    /// No bag shares a cart with a bag of another flight.
    OwnCart {},
    /// No cart takes one of its bags further than so many fields.
    ShortHops { fields: u32 },
    /// No bag stands longer than so many seconds at a time.
    NeverStill { seconds: u32 },
    /// No bag passes a window in the floor.
    Unseen {},
    /// Never more than so many bags of a plane between the desk and the door.
    Trickle { bags: u32 },
    /// So many percent of its bags are in before the first one of that contract gets into its plane.
    Before { contract: String, percent: u32 },
    /// The whole hall never draws more than so much at once.
    Dim { most: u32 },
    /// So many percent of its bags are loaded in teams of exactly so many, with a pause between two teams.
    Teams { bags: u32, percent: u32 },
    /// Nothing moves on a piece of the floor between two times.
    Hush { area: Area, from: u32, to: u32 },
    /// Every bag passes a window in the floor between two times.
    Show { from: u32, to: u32 },
    /// Every bag is in a box so many seconds after it came down, and stays there.
    Boxed { seconds: u32 },
    /// None does.
    Loose {},
    /// Every bag travels in a box, and so many boxes at most close with room in them.
    Full { boxes: u32 },
}

/// Wishes of saves from before there was a share meant all of them.
fn everybody() -> u32 {
    100
}

impl Wish {
    /// Whether both ask for the same kind of thing.
    pub fn is_like(&self, other: &Wish) -> bool {
        std::mem::discriminant(self) == std::mem::discriminant(other)
    }

    /// Whether it asks something of bags of this kind.
    pub fn concerns(&self, kind: BagKind) -> bool {
        match self {
            Wish::Nap { bag, .. } => *bag == kind,
            Wish::Pairs { bags, .. } => bags.contains(&kind),
            _ => true,
        }
    }

    /// Whether it matters how long a bag stands, or what it takes of the power. That is looked at
    /// all the time, so only for those who ask.
    pub(crate) fn needs_time(&self) -> bool {
        matches!(
            self,
            Wish::Nap { .. } | Wish::NeverStill { .. } | Wish::Prompt { .. } | Wish::Thrifty { .. }
        )
    }

    /// Why nobody could ever fulfil it at this contract, empty when it is fine.
    pub(crate) fn problems(&self, contract: &ContractDef, content: &Content) -> Vec<String> {
        let airport = &content.airport;
        let mut problems = Vec::new();
        let mut must = |holds: bool, what: &str| {
            if !holds {
                problems.push(format!("wish of {}: {what}", contract.id));
            }
        };
        let flights = || {
            let mine = contract.flights.iter().filter_map(|code| content.flight_id(code));
            mine.map(|id| &airport.flights[usize::from(id)])
        };
        let brings = |kind: BagKind| flights().any(|flight| flight.mix.contains_key(&kind));
        let is_share = |percent: u32| (1..=100).contains(&percent);
        match self {
            Wish::Window {} | Wish::Unseen {} => {
                must(!airport.glass.is_empty(), "there is no window");
            }
            Wish::Show { from, to } => {
                must(!airport.glass.is_empty(), "there is no window");
                must(from < to && *to < airport.day_seconds, "no such hours");
                let is_there = |flight: &FlightDef| flight.checkin.1 < *to && *from < flight.close;
                must(flights().all(is_there), "nobody is there at that hour");
            }
            Wish::Hush { area, from, to } => {
                must(from < to && *to < airport.day_seconds, "no such hours");
                must((1..=LARGEST_QUIET).contains(&area.cells().count()), "no such place");
            }
            Wish::Dim { .. } => must(airport.power.is_some(), "power does not matter here"),
            Wish::Teams { bags, percent } => {
                must(flights().all(|flight| (2..flight.bags).contains(bags)), "no such teams");
                must(is_share(*percent), "not a percent");
            }
            Wish::Trickle { bags } => {
                must(flights().all(|flight| (1..flight.bags).contains(bags)), "all may come");
            }
            Wish::Before { contract: other, percent } => {
                let is_other = *other != contract.id && content.contract(other).is_some();
                must(is_other, "nobody to be ahead of");
                must(is_share(*percent), "not a percent");
            }
            Wish::NeckAndNeck { percent, .. } => {
                must(contract.flights.len() == 2, "it takes two flights");
                must(is_share(*percent), "not a percent");
            }
            Wish::Together { percent, .. } => must(is_share(*percent), "not a percent"),
            Wish::Nap { bag, .. } => {
                must(brings(*bag), "no such bag");
                must(!airport.warm.is_empty(), "there is no warm place");
            }
            Wish::FirstIn { bag, percent } | Wish::LastIn { bag, percent } => {
                must(brings(*bag), "no such bag");
                must(is_share(*percent), "not a percent");
            }
            Wish::Pairs { bags, percent } => {
                must(bags[0] != bags[1] && bags.iter().all(|bag| brings(*bag)), "no such bags");
                must(*percent < 100, "not a percent");
            }
            Wish::Silence { from, to, percent } => {
                must(from < to && *to < airport.day_seconds, "no such hours");
                must(is_share(*percent), "not a percent");
            }
            Wish::OffLimits { strip } => {
                let is_opening = |cell: Cell| {
                    let openings = airport.sources.iter().chain(&airport.stands);
                    openings.into_iter().any(|opening| opening.cell == cell)
                };
                let (width, height) = airport.size;
                let ends = strip.cells().all(|cell| {
                    (0..width).contains(&cell.x) && (0..height).contains(&cell.downstairs().y)
                });
                must((1..=LARGEST_STRIP).contains(&strip.cells().count()), "no such strip");
                must(ends && !strip.cells().any(is_opening), "the strip is in the way");
            }
            Wish::ShortHops { fields } => must(*fields > 1, "no cart is as short as that"),
            Wish::KidGloves { pushes } => must(*pushes <= 1, "no gloves at all"),
            Wish::Spread { percent } => must(is_share(*percent), "not a percent"),
            Wish::Upstairs {} => {
                let halls = flights().map(|flight| &airport.sources[usize::from(flight.source)]);
                must(halls.into_iter().all(|hall| hall.cell.is_upstairs()), "it starts below");
            }
            Wish::Apart { contract: other } => {
                let is_pair = *other == contract.id && contract.flights.len() == 2;
                let is_other = *other != contract.id && content.contract(other).is_some();
                must(is_other || is_pair, "nobody to stay away from");
            }
            Wish::Boxed { .. } | Wish::Full { .. } => {
                let fits = |flight: &FlightDef| {
                    let mut natures = flight.mix.keys().map(|kind| content.bag(*kind).nature);
                    natures.all(|nature| matches!(nature, Nature::Plain | Nature::Soft))
                };
                must(flights().all(fits), "not everything fits into a box");
            }
            Wish::Walk {}
            | Wish::Loose {}
            | Wish::Prompt { .. }
            | Wish::Thrifty { .. }
            | Wish::Lap {}
            | Wish::Ride { .. }
            | Wish::OwnCart {}
            | Wish::NeverStill { .. } => {}
        }
        problems
    }
}

/// Mistakes in the windows of a floor.
pub(crate) fn check_windows(content: &Content) -> Option<String> {
    let glass = &content.airport.glass;
    let is_built_over = |cell: &Cell| {
        let airport = &content.airport;
        let walls = airport.solid.iter().chain(&airport.tunnels).chain(&airport.court);
        let is_land = airport.parcels.iter().any(|parcel| parcel.area.contains(*cell));
        !is_land || walls.into_iter().any(|area| area.contains(*cell))
    };
    let mut sorted = glass.clone();
    sorted.sort_unstable();
    sorted.dedup();
    if glass.is_empty() || (WINDOWS.contains(&glass.len()) && sorted.len() == glass.len()) {
        let wrong = glass.iter().find(|cell| is_built_over(cell));
        return wrong.map(|cell| format!("no window at {cell:?}"));
    }
    Some(format!("{} windows, each of them once, instead of {WINDOWS:?}", glass.len()))
}
