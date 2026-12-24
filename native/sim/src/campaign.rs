//! Money, contracts, stamps and what they unlock: everything between two days.

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};

use crate::bag::Nature;
use crate::cause::Damage;
use crate::command::CommandError;
use crate::content::{Content, ContractDef};
use crate::event::Event;
use crate::flight::Flights;
use crate::grid::Cell;
use crate::part::PartKind;
use crate::report::{ContractReport, Report, Tally, contract_percent, flight_reports, medals};
use crate::rng::Rng;
use crate::works::Gift;

/// Contracts and unlocks are offered in threes.
pub const OFFERS: usize = 3;
/// An airline that was let down this many days in a row takes its flights away. It may ask
/// again later. Without this an airport that took on too much could never get up again.
pub const PATIENCE: u8 = 3;
/// The least the town pays when an airport is broke.
const LEAST_HELP: u32 = 600;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Signed {
    pub contract: String,
    /// On target on the last day.
    pub met: bool,
    /// Stamps are paid once.
    pub stamped: bool,
    /// Days in a row below the target.
    pub missed: u8,
}

/// What an airport is opened for.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "is", rename_all = "snake_case")]
pub enum Mode {
    #[default]
    Career,
    /// The one schedule of a date, the same for everybody.
    Daily { date: u32 },
    /// Somebody else built it.
    Guest,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Books {
    #[serde(default)]
    pub mode: Mode,
    /// The day that runs or comes next, from 1.
    pub day: u32,
    pub money: u32,
    pub stamps: u32,
    pub parts: BTreeSet<PartKind>,
    /// Unlock groups that were taken.
    pub groups: Vec<usize>,
    pub signed: Vec<Signed>,
    /// Contracts of airlines that have left after they had given their stamps.
    pub stamped_before: BTreeSet<String>,
    /// One contract may be signed per night.
    pub offers: Vec<String>,
    pub today: Tally,
    pub report: Option<Report>,
    pub finished: bool,
    /// Best medals so far, see [`Report::medals`].
    pub medals: [u8; 3],
    /// Building works, in the order they were paid.
    #[serde(default)]
    pub works: Vec<String>,
    /// The colours of the house plus one, 0 for bare metal.
    #[serde(default)]
    pub livery: u8,
    /// What was brought along from the airport before.
    #[serde(default)]
    pub gifts: Vec<Gift>,
    /// What was paid here for the next airport.
    #[serde(default)]
    pub packed: Vec<Gift>,
    /// The airport stays open after its goal, see [`crate::endless`].
    #[serde(default)]
    pub endless: bool,
    /// Percent of bags more than in the timetable.
    #[serde(default)]
    pub growth: u32,
    /// Most bags on time on one good day since then.
    #[serde(default)]
    pub record: u32,
    /// All bags that ever left from here in the right plane.
    #[serde(default)]
    pub carried: u32,
    /// Stamps the town gets for its help before the player gets any.
    #[serde(default)]
    pub owed: u32,
}

impl Books {
    pub fn new(content: &Content) -> Self {
        let airport = &content.airport;
        Self {
            mode: airport.date.map_or(Mode::Career, |date| Mode::Daily { date }),
            day: 1,
            money: airport.money,
            stamps: 0,
            parts: airport.parts.iter().copied().collect(),
            groups: Vec::new(),
            signed: airport.signed.iter().map(|id| Signed::new(id, false)).collect(),
            stamped_before: BTreeSet::new(),
            offers: Vec::new(),
            today: Tally::default(),
            report: None,
            finished: false,
            medals: [0; 3],
            works: Vec::new(),
            livery: 0,
            gifts: Vec::new(),
            packed: Vec::new(),
            endless: false,
            growth: 0,
            record: 0,
            carried: 0,
            owed: 0,
        }
    }

    /// Every kind of part the player may build.
    pub(crate) fn parts_for_sale(&self, content: &Content) -> BTreeSet<PartKind> {
        let airport = &content.airport;
        let unlocked = self.groups.iter().filter_map(|group| airport.unlocks.get(*group));
        let works = self.works.iter().filter_map(|id| content.work(id));
        let mut parts: BTreeSet<PartKind> = airport.parts.iter().copied().collect();
        parts.extend(unlocked.flat_map(|unlock| &unlock.parts));
        parts.extend(works.flat_map(|work| work.gives.parts()));
        parts
    }

    /// Whoever has less than this in the till may ask the town for help.
    pub fn poverty_line(content: &Content) -> u32 {
        (content.airport.money / 6).max(LEAST_HELP / 4)
    }

    /// What the town pays: enough for a plain machine.
    pub fn help(content: &Content) -> u32 {
        (content.airport.money / 2).max(LEAST_HELP)
    }

    pub(crate) fn check_help(&self, content: &Content) -> Result<(), CommandError> {
        let is_poor = self.money < Self::poverty_line(content);
        if self.mode == Mode::Career && is_poor { Ok(()) } else { Err(CommandError::NotOffered) }
    }

    pub(crate) fn take_help(&mut self, content: &Content) {
        self.money += Self::help(content);
        if self.stamps > 0 {
            self.stamps -= 1;
        } else {
            self.owed += 1;
        }
    }

    /// Stamps go to the town first.
    fn earn_stamps(&mut self, count: u32) {
        let back = count.min(self.owed);
        self.owed -= back;
        self.stamps += count - back;
    }

    /// Books one bag that left.
    pub fn digest(&mut self, content: &Content, event: &Event) {
        match event {
            Event::Delivered { .. } => {
                self.today.delivered += 1;
                self.today.income += content.airport.fee;
                self.money += content.airport.fee;
            }
            Event::Lost { reason, why, .. } => {
                let fine = content.airport.fee * reason.weight();
                *self.today.losses.entry(*reason).or_insert(0) += 1;
                Damage::count(&mut self.today.damages, why, *reason);
                let paid = fine.min(self.money);
                self.today.fines += paid;
                self.money -= paid;
            }
            _ => {}
        }
    }

    /// Closes the day: judges the contracts, pays rewards, writes the report.
    pub fn close_day(
        &mut self,
        content: &Content,
        flights: &Flights,
        tiles: u32,
        slowest: Option<(Cell, u32)>,
    ) -> Report {
        let mut today = std::mem::take(&mut self.today);
        crate::cause::sort(&mut today.damages);
        let flights = flight_reports(flights);
        let planned: u32 = flights.iter().map(|flight| flight.planned).sum();
        let mut contracts = Vec::new();
        let mut earned_stamps = 0;
        for signed in &mut self.signed {
            let Some(contract) = content.contract(&signed.contract) else { continue };
            let percent = contract_percent(content, &flights, &contract.id);
            signed.met = percent >= contract.target;
            signed.missed = if signed.met { 0 } else { signed.missed + 1 };
            let stamps = if signed.met && !signed.stamped { contract.stamps } else { 0 };
            signed.stamped |= signed.met;
            earned_stamps += stamps;
            let reward = if signed.met { contract.reward } else { 0 };
            self.money += reward;
            contracts.push(ContractReport {
                contract: contract.id.clone(),
                percent,
                target: contract.target,
                met: signed.met,
                reward,
                stamps,
                days_left: PATIENCE.saturating_sub(signed.missed),
            });
        }
        self.earn_stamps(earned_stamps);
        self.let_down_airlines_leave();
        let on_time = today.delivered * 1000 / planned.max(1);
        let compact = today.delivered * 100 / tiles.max(1);
        let ticks = u64::from(crate::units::TICKS_PER_SECOND);
        let energy = (today.energy / ticks / u64::from(today.delivered.max(1))) as u32;
        let met = contracts.iter().filter(|contract| contract.met).count() as u32;
        let goal_reached = met >= content.airport.goal;
        let is_working = today.delivered * 10 >= planned * 9;
        let levels = medals(&content.airport.medals, on_time, compact, energy, is_working);
        // Medals are for the timetable as it is.
        let earned = if goal_reached && self.growth == 0 { levels } else { [0; 3] };
        for (best, now) in self.medals.iter_mut().zip(earned) {
            *best = now.max(*best);
        }
        self.carried += today.delivered;
        let goal_is_new = goal_reached && !self.finished;
        self.finished |= goal_reached;
        let report = Report {
            day: self.day,
            planned,
            delivered: today.delivered,
            losses: today.losses,
            income: today.income,
            fines: today.fines,
            rewards: contracts.iter().map(|contract| contract.reward).sum(),
            flights,
            contracts,
            slowest,
            on_time,
            compact,
            energy,
            medals: earned,
            levels,
            goal_reached,
            goal_is_new,
            damages: today.damages,
            tip: None,
        };
        self.report = Some(report.clone());
        self.day += 1;
        report
    }

    /// The last contract stays: an airport needs a flight to earn its way back.
    fn let_down_airlines_leave(&mut self) {
        while self.signed.len() > 1
            && let Some(index) = self.signed.iter().position(|signed| signed.missed >= PATIENCE)
        {
            let left = self.signed.remove(index);
            if left.stamped {
                self.stamped_before.insert(left.contract);
            }
        }
    }

    /// Three contracts for tonight, drawn from everything that is open by now, and those that wait
    /// for something the player has built.
    pub fn draw_offers(&mut self, content: &Content, seed: u64) {
        let contracts = content.airport.contracts.iter();
        let (called, mut open): (Vec<&ContractDef>, Vec<&ContractDef>) = contracts
            .filter(|contract| !self.has_signed(&contract.id))
            .filter(|contract| match &contract.needs {
                Some(work) => self.works.contains(work),
                None => contract.day <= self.day,
            })
            .partition(|contract| contract.needs.is_some());
        Rng::stream(seed, &[2, u64::from(self.day)]).shuffle(&mut open);
        open.truncate(OFFERS);
        open.sort_by_key(|contract| contract.day);
        self.offers = open.into_iter().chain(called).map(|contract| contract.id.clone()).collect();
    }

    /// A new gate is ready: the airline that waited for it calls the same night.
    pub(crate) fn call_airlines(&mut self, content: &Content, work: &str) {
        let contracts = content.airport.contracts.iter();
        let waiting = contracts.filter(|contract| contract.needs.as_deref() == Some(work));
        self.offers.extend(waiting.map(|contract| contract.id.clone()));
    }

    /// Whether the great contract was on target once: the one that needs something built for it.
    pub fn has_star(&self, content: &Content) -> bool {
        let mut great = content.airport.contracts.iter().filter(|c| c.needs.is_some());
        great.any(|contract| {
            let signed = self.signed.iter().find(|signed| signed.contract == contract.id);
            signed.map_or(self.stamped_before.contains(&contract.id), |signed| signed.stamped)
        })
    }

    /// Whether the rule of such a bag can be broken here, with the parts the player has.
    pub fn can_go_wrong(&self, content: &Content, nature: Nature) -> bool {
        let has = |kind: PartKind| self.parts.contains(&kind);
        match nature {
            Nature::Plain => false,
            Nature::Long => has(PartKind::ExpressBelt) || has(PartKind::SorterTrack),
            Nature::Wide => has(PartKind::Store),
            Nature::Fragile => has(PartKind::SorterExit) || has(PartKind::Spiral),
            Nature::Alive => content.airport.cold,
            Nature::Sealed => content.airport.security,
            Nature::Soft => has(PartKind::Diverter),
        }
    }

    pub fn has_signed(&self, id: &str) -> bool {
        self.signed.iter().any(|signed| signed.contract == id)
    }

    pub fn sign(&mut self, id: &str) -> Result<(), CommandError> {
        if !self.offers.iter().any(|offer| offer == id) {
            return Err(CommandError::NotOffered);
        }
        self.offers.clear();
        let stamped = self.stamped_before.remove(id);
        self.signed.push(Signed::new(id, stamped));
        Ok(())
    }

    /// Unlock groups on offer: the same three until one is taken.
    pub fn choices(&self, content: &Content, seed: u64) -> Vec<usize> {
        let mut open: Vec<usize> = (0..content.airport.unlocks.len())
            .filter(|group| !self.groups.contains(group))
            .collect();
        Rng::stream(seed, &[3, self.groups.len() as u64]).shuffle(&mut open);
        open.truncate(OFFERS);
        open.sort_unstable();
        open
    }

    pub fn unlock(
        &mut self,
        content: &Content,
        seed: u64,
        group: usize,
    ) -> Result<(), CommandError> {
        if self.stamps == 0 || !self.choices(content, seed).contains(&group) {
            return Err(CommandError::NotOffered);
        }
        self.stamps -= 1;
        self.groups.push(group);
        self.parts.extend(&content.airport.unlocks[group].parts);
        Ok(())
    }
}

impl Signed {
    pub(crate) fn new(id: &str, stamped: bool) -> Self {
        Self { contract: id.to_owned(), met: false, stamped, missed: 0 }
    }
}
