//! What is known today of every wish: who has done it, who was the first that did not, in which
//! order the bags were loaded.

use serde::{Deserialize, Serialize};

use super::judge::{self, Boarding, State};
use super::{Breach, Outcome, Slip, Who, Wish, WishReport};
use crate::bag::{Bag, BagKind, Bags};
use crate::books::Signed;
use crate::content::Content;
use crate::flight::Flights;
use crate::grid::Cell;
use crate::node::BOX_BAGS;
use crate::refs::{Ref, Refs};
use crate::trace::{Boxed, LineKey, Trace};

/// A bag that got into its plane.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Load {
    pub serial: u32,
    pub kind: BagKind,
    pub flight: u8,
    pub gate: Cell,
    /// Tick of the day.
    pub at: u32,
}

/// What wishes about the hall itself are judged by.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct House {
    /// Power drawn and ticks, within the quiet hours and at all other times.
    pub(super) quiet: (u64, u32),
    pub(super) usual: (u64, u32),
    /// The most that was drawn within the quiet hours, by what most of all, and when.
    pub(super) loudest: Option<(u32, Cell, u32)>,
    /// Fields of the strip that something stood on, at the worst.
    pub(super) built: u32,
    /// The most that was drawn at once.
    #[serde(default, skip_serializing_if = "is_nobody")]
    pub(super) peak: u32,
    /// Ticks in which nothing moved where it should be still.
    #[serde(default, skip_serializing_if = "is_nobody")]
    pub(super) still: u32,
}

/// The wish of one contract on one day.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Watched {
    pub contract: String,
    pub wish: Wish,
    pub(super) flights: Vec<u8>,
    /// Flights its bags should not meet.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    strangers: Vec<u8>,
    /// Flights that should not leave with anybody before its own bags are in.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    rivals: Vec<u8>,
    /// The most of its bags that were in the hall at once, or the boxes with room in them.
    #[serde(default, skip_serializing_if = "is_nobody")]
    pub(super) crowd: u32,
    /// Bags that got away as it was wished.
    pub(super) kept: u32,
    pub first: Option<Breach>,
    /// The order of loading.
    pub(super) loads: Vec<Load>,
    /// Bags per line between hall and gate, by the place where the line starts.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub(super) carried: Vec<(LineKey, u32)>,
    /// Power for its bags, by the place where it was drawn. As in [`Trace::energy`].
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub(super) drawn: Vec<(Cell, u64)>,
    /// Power of all bags that got away.
    #[serde(default)]
    pub(super) energy: u64,
    #[serde(default)]
    pub(super) house: House,
}

/// How a wish stands right now.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Progress {
    pub contract: String,
    /// So many of so many, or an amount and its limit.
    pub kept: u32,
    pub of: u32,
    pub first: Option<Breach>,
}

/// All wishes of the day, empty when nobody has any.
#[derive(Clone, Debug, PartialEq, Eq, Default, Serialize, Deserialize)]
#[serde(transparent)]
pub struct Wishes {
    all: Vec<Watched>,
}

fn is_nobody(crowd: &u32) -> bool {
    *crowd == 0
}

impl Watched {
    fn new(content: &Content, contract: &str, wish: &Wish) -> Self {
        let flights = |id: &str| -> Vec<u8> {
            let contract = content.contract(id).into_iter();
            contract.flat_map(|one| &one.flights).filter_map(|f| content.flight_id(f)).collect()
        };
        let strangers = match wish {
            Wish::Apart { contract } => flights(contract),
            _ => Vec::new(),
        };
        let rivals = match wish {
            Wish::Before { contract, .. } => flights(contract),
            _ => Vec::new(),
        };
        Self {
            contract: contract.to_owned(),
            wish: wish.clone(),
            flights: flights(contract),
            strangers,
            rivals,
            crowd: 0,
            kept: 0,
            first: None,
            loads: Vec::new(),
            carried: Vec::new(),
            drawn: Vec::new(),
            energy: 0,
            house: House::default(),
        }
    }

    /// Of all slips the first one is told.
    pub(super) fn slip(&mut self, breach: Breach) {
        if self.first.is_none_or(|first| breach.order() < first.order()) {
            self.first = Some(breach);
        }
    }

    fn state(&self, bag: &Bag, trace: &Trace, flights: &Flights) -> State {
        judge::state(&self.wish, bag, trace, flights.get(bag.home()).open, flights.now)
    }
}

impl Wishes {
    /// The wishes of all contracts that fly today.
    pub(crate) fn of(content: &Content, signed: &[Signed]) -> Self {
        let mine = signed.iter().filter_map(|signed| content.contract(&signed.contract));
        let mine = mine.filter(|contract| content.flies(&contract.id));
        let wishes = mine.filter_map(|contract| Some((contract, contract.wish.as_ref()?)));
        let watched = wishes.map(|(contract, wish)| Watched::new(content, &contract.id, wish));
        Self { all: watched.collect() }
    }

    pub fn is_empty(&self) -> bool {
        self.all.is_empty()
    }

    pub fn iter(&self) -> impl Iterator<Item = &Watched> {
        self.all.iter()
    }

    pub(super) fn iter_mut(&mut self) -> impl Iterator<Item = &mut Watched> {
        self.all.iter_mut()
    }

    fn watched(&mut self, flight: u8) -> Option<&mut Watched> {
        self.all.iter_mut().find(|watched| watched.flights.contains(&flight))
    }

    /// A blank record for a bag that somebody has a wish for.
    pub(crate) fn trace(&self, flight: u8) -> Option<Box<Trace>> {
        let is_watched = self.all.iter().any(|watched| watched.flights.contains(&flight));
        is_watched.then(Box::default)
    }

    /// Whether the two should not be on one belt, for the sake of the first.
    pub(crate) fn avoids(&self, flight: u8, other: u8) -> bool {
        // Two planes of one contract may be strangers to each other, but nobody is to themselves.
        let mine = self.all.iter().filter(|watched| watched.strangers.contains(&other));
        flight != other && mine.into_iter().any(|watched| watched.flights.contains(&flight))
    }

    /// Whether anybody wants to stay away from anybody.
    pub(crate) fn has_strangers(&self) -> bool {
        self.all.iter().any(|watched| !watched.strangers.is_empty())
    }

    /// Whether anybody asks how long a bag stands or what it takes of the power.
    pub(crate) fn needs_time(&self) -> bool {
        self.all.iter().any(|watched| watched.wish.needs_time())
    }

    /// A bag came onto a line between hall and gate where it never was before.
    pub(crate) fn carry(&mut self, line: LineKey, bag: &Bag, flights: &Flights) {
        let Some(watched) = self.watched(bag.home()) else { return };
        let Wish::Spread { percent } = watched.wish else { return };
        let index = match watched.carried.binary_search_by_key(&line, |(known, _)| *known) {
            Ok(index) => index,
            Err(index) => {
                watched.carried.insert(index, (line, 0));
                index
            }
        };
        watched.carried[index].1 += bag.count();
        let bags = watched.carried[index].1;
        let of: usize = watched.flights.iter().map(|id| flights.get(*id).arrivals.len()).sum();
        if bags * 100 > percent * of as u32 {
            let count = (bags * 100).div_ceil((of as u32).max(1));
            let breach = Breach::new(Slip::Crowded, line.0, flights.now).of(bag).count(count);
            watched.slip(breach);
        }
    }

    /// A box around bags of one plane closes, and this is one of them.
    pub(crate) fn pack(&mut self, bag: &Bag, boxed: Boxed) {
        let Some(watched) = self.watched(bag.home()) else { return };
        let Wish::Full { boxes } = watched.wish else { return };
        watched.crowd += u32::from((boxed.bags as usize) < BOX_BAGS);
        if watched.crowd > boxes {
            let breach = Breach::new(Slip::HalfEmpty, boxed.mark.cell, boxed.mark.at);
            watched.slip(breach.of(bag).count(boxed.bags));
        }
    }

    /// A bag took its share of the power of whatever starts at `cell`.
    pub(crate) fn draw(&mut self, bag: &mut Bag, cell: Cell, energy: u64) {
        let Some(trace) = bag.trace.as_mut().filter(|_| energy > 0) else { return };
        trace.energy += energy;
        let is_thrifty = |watched: &&mut Watched| matches!(watched.wish, Wish::Thrifty { .. });
        let Some(watched) = self.watched(bag.home()).filter(is_thrifty) else { return };
        match watched.drawn.binary_search_by_key(&cell, |(known, _)| *known) {
            Ok(index) => watched.drawn[index].1 += energy,
            Err(index) => watched.drawn.insert(index, (cell, energy)),
        }
    }

    /// A bag stands at its desk, the last one that its flight has counted.
    pub(crate) fn come(&mut self, bag: &Bag, desk: Cell, flights: &Flights) {
        let Some(watched) = self.watched(bag.home()) else { return };
        let Wish::Trickle { bags } = watched.wish else { return };
        let inside = flights.get(bag.home()).inside();
        watched.crowd = watched.crowd.max(inside);
        if inside > bags {
            watched.slip(Breach::new(Slip::TooMany, desk, flights.now).of(bag).count(inside));
        }
    }

    /// The first bag of a rival is in its plane.
    fn overtake(&mut self, bag: &Bag, at: Boarding, flights: &Flights) {
        for watched in self.all.iter_mut().filter(|one| one.rivals.contains(&bag.home())) {
            let Wish::Before { percent, .. } = watched.wish else { continue };
            let mine = || watched.flights.iter().map(|flight| flights.get(*flight));
            let all: usize = mine().map(|flight| flight.arrivals.len()).sum();
            let loaded: u32 = mine().map(|flight| flight.loaded).sum();
            let count = loaded * 100 / (all as u32).max(1);
            if count < percent {
                watched.slip(Breach::new(Slip::Overtaken, at.gate, at.now).of(bag).count(count));
            }
        }
    }

    /// A bag is in its plane. The flight has counted it already.
    pub(crate) fn board(&mut self, bag: &Bag, at: Boarding, flights: &Flights) {
        self.overtake(bag, at, flights);
        let Some(trace) = &bag.trace else { return };
        let Some(watched) = self.watched(bag.home()) else { return };
        let Who { serial, kind, flight } = bag.into();
        watched.loads.push(Load { serial, kind, flight, gate: at.gate, at: at.now });
        watched.energy += trace.energy;
        if !watched.wish.concerns(kind) {
            return;
        }
        let breach = match watched.state(bag, trace, flights) {
            State::Kept => None,
            State::Broken(breach) => Some(breach),
            State::Open => judge::missing(&watched.wish, bag, trace, at)
                .or_else(|| watched.look_at_last_load(flights)),
        };
        match breach {
            Some(breach) => watched.slip(breach),
            None => watched.kept += 1,
        }
    }

    /// A bag left without its plane. What it broke before stays broken; what it never got to do
    /// is no fault of its own.
    pub(crate) fn lose(&mut self, bag: &Bag, flights: &Flights) {
        let Some(trace) = &bag.trace else { return };
        let Some(watched) = self.watched(bag.home()) else { return };
        if watched.wish.concerns(bag.kind)
            && let State::Broken(breach) = watched.state(bag, trace, flights)
        {
            watched.slip(breach);
        }
    }

    /// How the wishes stand, with the bags that are still below.
    pub fn progress(&self, bags: &Bags, flights: &Flights) -> Vec<Progress> {
        let mut all = self.all.clone();
        for id in bags.ids() {
            let bag = bags.get(id);
            let Some(trace) = &bag.trace else { continue };
            let mine = all.iter_mut().find(|watched| watched.flights.contains(&bag.home()));
            let Some(watched) = mine.filter(|watched| watched.wish.concerns(bag.kind)) else {
                continue;
            };
            match watched.state(bag, trace, flights) {
                State::Open => {}
                State::Kept => watched.kept += 1,
                State::Broken(breach) => watched.slip(breach),
            }
        }
        all.into_iter()
            .map(|watched| {
                let (kept, of) = watched.score(flights);
                Progress { contract: watched.contract, kept, of, first: watched.first }
            })
            .collect()
    }

    /// The verdict in the evening. `is_met` tells whether a contract got its percent.
    pub(crate) fn close(
        &mut self,
        flights: &Flights,
        is_met: impl Fn(&str) -> bool,
    ) -> Vec<(String, WishReport)> {
        let close = |watched: Watched| {
            let is_met = is_met(&watched.contract);
            let first = watched.first.or_else(|| watched.look_back(flights).filter(|_| is_met));
            let outcome = match first {
                Some(_) => Outcome::Broken,
                None if is_met => Outcome::Kept,
                None => Outcome::TooFew,
            };
            let (kept, of) = watched.score(flights);
            (watched.contract, WishReport { outcome, kept, of, first })
        };
        std::mem::take(&mut self.all).into_iter().map(close).collect()
    }

    /// Wishes the game no longer has, or words otherwise by now.
    pub(crate) fn forget_unknown(&mut self, content: &Content) {
        self.all.retain(|watched| {
            let contract = content.contract(&watched.contract);
            contract.is_some_and(|contract| contract.wish.as_ref() == Some(&watched.wish))
        });
    }
}

impl Refs for Load {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.gate.refs(see) && see(Ref::Flight(&mut self.flight))
    }
}

impl Refs for Watched {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.strangers.retain_mut(|flight| see(Ref::Flight(flight)));
        self.rivals.retain_mut(|flight| see(Ref::Flight(flight)));
        self.first.refs(see);
        if self.house.loudest.is_some_and(|(_, cell, _)| !see(Ref::Cell(cell))) {
            self.house.loudest = None;
        }
        self.carried.retain_mut(|((cell, _), _)| cell.refs(see));
        self.drawn.retain_mut(|(cell, _)| cell.refs(see));
        self.loads.refs(see);
        self.flights.retain_mut(|flight| see(Ref::Flight(flight)));
        !self.flights.is_empty()
    }
}

impl Refs for Wishes {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.all.refs(see)
    }
}
