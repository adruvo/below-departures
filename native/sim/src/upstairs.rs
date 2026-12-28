//! What stands in front of the desks, in the hall above. It changes when the bags of a hall come down, or in which
//! hall, and never how many. Everything is given back for the full price, like a machine.

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

use crate::command::CommandError;
use crate::content::Content;
use crate::flight::Flight;
use crate::units::{TICKS_PER_SECOND, seconds};
use crate::world::{Time, World};

/// So many pieces find room in front of the desks of a hall.
pub const PLOTS: usize = 2;
/// Every third one has a cup of tea first, for so long.
const DRINKERS: usize = 3;
const TEA: u32 = seconds(25);
/// How finely the wave of a hall is drawn.
pub const WAVE: u32 = seconds(10);
/// The least time between two people at a rope.
const STEP: u32 = TICKS_PER_SECOND / 2;
/// So long before the door opens the first one lets go of the dog, and so long it takes at least until the last does.
const LAST_HUG: u32 = seconds(8);
const HUGS: u32 = seconds(40);

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Piece {
    /// Every third one checks in later.
    TeaStall,
    /// Never more than two a second.
    RopeQueue,
    /// One flight goes to the next hall.
    Signpost,
    /// The people of one flight say goodbye until its door opens, and then all check in.
    Goodbye,
}

impl Piece {
    pub const ALL: [Piece; 4] =
        [Piece::TeaStall, Piece::RopeQueue, Piece::Signpost, Piece::Goodbye];

    /// Whether it is there for the people of one flight.
    pub fn is_for_one(self) -> bool {
        matches!(self, Piece::Signpost | Piece::Goodbye)
    }
}

/// What a piece costs, and with which evening it comes.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Offer {
    pub cost: u32,
    /// The evening whose letter brings it. There from the start without one.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub with: Option<String>,
}

pub type Offers = BTreeMap<Piece, Offer>;

/// A piece where it stands.
#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Stall {
    pub hall: u8,
    pub piece: Piece,
    /// Whom a signpost sends to the next hall or who says goodbye, by the code of the flight.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub flight: Option<String>,
}

/// The hall next to this one where people check in, the first one after the last.
pub fn next_hall(content: &Content, hall: u8) -> u8 {
    let halls: Vec<u8> = (0..content.airport.sources.len())
        .filter(|hall| !content.airport.sources[*hall].hatch)
        .map(|hall| hall as u8)
        .collect();
    let place = halls.iter().position(|one| *one == hall).unwrap_or(0);
    halls.get((place + 1) % halls.len().max(1)).copied().unwrap_or(hall)
}

/// Mistakes in the offers of an airport.
pub(crate) fn problems(content: &Content) -> Option<String> {
    let halls = content.airport.sources.iter().filter(|source| !source.hatch).count();
    let is_lonely = halls < 2 && content.airport.upstairs.contains_key(&Piece::Signpost);
    is_lonely.then(|| "a signpost and no other hall".to_owned())
}

impl World {
    /// What the player may put up tonight.
    pub fn pieces(&self) -> impl Iterator<Item = (Piece, u32)> {
        let offers = self.content.airport.upstairs.iter();
        offers
            .filter(|(_, offer)| offer.with.as_ref().is_none_or(|evening| self.was_dealt(evening)))
            .map(|(piece, offer)| (*piece, offer.cost))
    }

    /// Whether an evening of the calendar has been played or is on the table. Without a calendar all have.
    fn was_dealt(&self, evening: &str) -> bool {
        self.books.diary.as_ref().is_none_or(|diary| {
            diary.played.iter().chain(&diary.tonight).any(|played| played.card == evening)
        })
    }

    /// Bags that check in at a hall tomorrow, in steps of [`WAVE`] ticks.
    pub fn wave(&self, hall: u8) -> Vec<u32> {
        let mut wave = Vec::new();
        for (_, flight) in self.flights.active() {
            for bag in flight.arrivals.iter().filter(|bag| bag.source == hall) {
                let step = (bag.tick / WAVE) as usize;
                if wave.len() <= step {
                    wave.resize(step + 1, 0);
                }
                wave[step] += 1;
            }
        }
        wave
    }

    fn worth_of(&self, stalls: &[Stall]) -> u32 {
        let offers = &self.content.airport.upstairs;
        stalls.iter().filter_map(|stall| offers.get(&stall.piece)).map(|offer| offer.cost).sum()
    }

    pub(crate) fn check_upstairs(&self, stalls: &[Stall]) -> Result<(), CommandError> {
        if self.time != Time::Night {
            return Err(CommandError::NotNow);
        }
        let airport = &self.content.airport;
        // What stands already may stay, whoever moved to another hall since.
        let new = |stall: &Stall| !self.books.upstairs.contains(stall);
        for (index, stall) in stalls.iter().enumerate() {
            let hall = airport.sources.get(usize::from(stall.hall)).filter(|hall| !hall.hatch);
            let hall = hall.ok_or(CommandError::NothingThere)?;
            if !self.layout.is_ground(hall.cell.step(hall.dir)) && !self.layout.is_ground(hall.cell)
            {
                return Err(CommandError::NoGround);
            }
            if !self.pieces().any(|(piece, _)| piece == stall.piece) {
                return Err(CommandError::Locked);
            }
            let beside = || stalls.iter().enumerate().filter(|(_, other)| other.hall == stall.hall);
            if beside().count() > PLOTS {
                return Err(CommandError::NoGround);
            }
            if beside().any(|(other, one)| other != index && one.piece == stall.piece) {
                return Err(CommandError::OnlyOne);
            }
            let is_known = |code: &String| {
                let known = airport.flights.iter().find(|flight| flight.code == *code);
                known.is_some_and(|flight| flight.source == stall.hall)
            };
            let is_for_one = stall.piece.is_for_one();
            if new(stall) && stall.flight.as_ref().is_some_and(is_known) != is_for_one {
                return Err(CommandError::WrongConfig);
            }
        }
        let purse = self.books.money + self.worth_of(&self.books.upstairs);
        if self.worth_of(stalls) > purse { Err(CommandError::TooExpensive) } else { Ok(()) }
    }

    /// Puts all that up and everything else away.
    pub(crate) fn set_upstairs(&mut self, stalls: &[Stall]) {
        self.books.money += self.worth_of(&self.books.upstairs);
        self.books.money -= self.worth_of(stalls);
        self.books.upstairs = stalls.to_vec();
        self.schedule_all();
    }

    /// The people of a flight look around before they check in.
    pub(crate) fn walk_upstairs(&mut self, id: u8) {
        let def = &self.content.airport.flights[usize::from(id)];
        let flight = self.flights.get_mut(id);
        let stalls = &self.books.upstairs;
        let is_theirs =
            |stall: &Stall| stall.hall == def.source && stall.flight.as_ref() == Some(&def.code);
        let theirs = |piece: Piece| {
            stalls.iter().find(|stall| stall.piece == piece && is_theirs(stall))
        };
        if theirs(Piece::Goodbye).is_some() {
            say_goodbye(flight);
        }
        if let Some(sign) = theirs(Piece::Signpost) {
            let next = next_hall(&self.content, sign.hall);
            let here = flight.arrivals.iter_mut().filter(|bag| bag.source == sign.hall);
            here.for_each(|bag| bag.source = next);
            flight.source = next;
        }
        let stands = stalls.iter().filter(|stall| stall.piece == Piece::TeaStall);
        stands.for_each(|stall| have_tea(flight, stall.hall));
    }

    /// Where a rope hangs people come up one after the other, whoever they fly with. Those who stand like that
    /// already stay as they are.
    pub(crate) fn stand_in_line(&mut self) {
        for stall in self.books.upstairs.iter().filter(|stall| stall.piece == Piece::RopeQueue) {
            let flights = self.flights.list.iter().enumerate().filter(|(_, flight)| flight.active);
            let mut line: Vec<(u32, usize, usize)> = flights
                .flat_map(|(id, flight)| {
                    let bags = flight.arrivals.iter().enumerate();
                    let here = bags.filter(|(_, bag)| bag.source == stall.hall);
                    here.map(move |(index, bag)| (bag.tick, id, index))
                })
                .collect();
            line.sort_unstable();
            let mut free = 0;
            for (tick, id, index) in line {
                let turn = tick.max(free);
                self.flights.list[id].arrivals[index].tick = turn;
                free = turn + STEP;
            }
        }
    }
}

/// Nobody checks in long before the door opens. Whoever came first is still the first.
fn say_goodbye(flight: &mut Flight) {
    let start = flight.open.saturating_sub(LAST_HUG);
    let ticks = || flight.arrivals.iter().map(|bag| bag.tick);
    let (Some(first), Some(last)) = (ticks().min(), ticks().max()) else { return };
    if first >= start {
        return;
    }
    let (span, whole) = (last.max(start + HUGS) - start, (last - first).max(1));
    for bag in &mut flight.arrivals {
        bag.tick = start + (u64::from(bag.tick - first) * u64::from(span) / u64::from(whole)) as u32;
    }
}

fn have_tea(flight: &mut Flight, hall: u8) {
    let here = flight.arrivals.iter_mut().filter(|bag| bag.source == hall);
    here.skip(1).step_by(DRINKERS).for_each(|bag| bag.tick += TEA);
    flight.arrivals.sort_by_key(|bag| bag.tick);
}
