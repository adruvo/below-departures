//! Airlines: who asks, who has signed, who was let down.

use std::sync::Arc;

use serde::{Deserialize, Serialize};

use crate::books::works::Gives;
use crate::books::{Books, OFFERS};
use crate::command::CommandError;
use crate::content::{Content, ContractDef};
use crate::evening::diary;
use crate::incident::EffectDef;
use crate::report::{ContractReport, FlightReport};
use crate::rng::Rng;
use crate::world::World;

/// An airline that was let down this many days in a row takes its flights away. It may ask
/// again later. Without this an airport that took on too much could never get up again.
pub const PATIENCE: u8 = 3;
/// Nobody waits for ever, however nice it is upstairs.
const MOST_PATIENCE: usize = 2;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Signed {
    pub contract: String,
    /// On target on the last day.
    pub met: bool,
    /// Stamps are paid once.
    pub stamped: bool,
    /// Days in a row below the target.
    pub missed: u8,
    /// Days on target so far. After a few a calendar pays less, see [`diary::reward`].
    #[serde(default)]
    pub good: u8,
}

impl Books {
    /// Looks at every contract in the evening, and pays for those on target.
    pub(super) fn judge_contracts(
        &mut self,
        content: &Content,
        flights: &[FlightReport],
    ) -> Vec<ContractReport> {
        let mut contracts = Vec::new();
        let has_diary = self.diary.is_some();
        let (planned, loaded) = flights.iter().fold((0, 0), |(planned, loaded), flight| {
            (planned + flight.planned, loaded + flight.loaded)
        });
        let patience = self.patience(content);
        let is_bad = has_diary && loaded * 100 < planned * diary::GOOD_DAY;
        for signed in &mut self.signed {
            let Some(contract) = content.contract(&signed.contract) else { continue };
            if !content.flies(&contract.id) {
                continue;
            }
            let percent = percent_of(content, contract, flights);
            signed.met = percent >= contract.target;
            signed.missed = if signed.met { 0 } else { signed.missed + 1 };
            let full = contract.reward;
            let reward = if has_diary { diary::reward(full, signed.good.into()) } else { full };
            // Nobody pays for a day of queues as if nothing had happened.
            let reward = if is_bad { reward / 2 } else { reward };
            signed.good = signed.good.saturating_add(signed.met.into());
            let stamps = if signed.met && !signed.stamped { contract.stamps } else { 0 };
            signed.stamped |= signed.met;
            contracts.push(ContractReport {
                contract: contract.id.clone(),
                percent,
                target: contract.target,
                met: signed.met,
                reward: if signed.met { reward } else { 0 },
                stamps,
                days_left: patience.saturating_sub(signed.missed),
                wish: None,
            });
        }
        self.money += contracts.iter().map(|contract| contract.reward).sum::<u32>();
        self.earn_stamps(contracts.iter().map(|contract| contract.stamps).sum());
        self.let_down_airlines_leave(patience);
        contracts
    }

    /// Bad days in a row that an airline stands. One more for everything the people upstairs can look at.
    pub fn patience(&self, content: &Content) -> u8 {
        let is_nice = |id: &&String| content.work(id).is_some_and(|work| work.gives == Gives::Look);
        let nice = self.works.iter().filter(is_nice).count();
        PATIENCE + nice.min(MOST_PATIENCE) as u8
    }

    /// The last contract stays: an airport needs a flight to earn its way back.
    fn let_down_airlines_leave(&mut self, patience: u8) {
        while self.signed.len() > 1
            && let Some(index) = self.signed.iter().position(|signed| signed.missed >= patience)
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

    /// Whether a contract was on target once.
    pub fn has_fulfilled(&self, id: &str) -> bool {
        let signed = self.signed.iter().find(|signed| signed.contract == id);
        signed.map_or(self.stamped_before.contains(id), |signed| signed.stamped)
    }

    pub fn has_signed(&self, id: &str) -> bool {
        self.signed.iter().any(|signed| signed.contract == id)
    }

    pub fn sign(&mut self, id: &str) -> Result<(), CommandError> {
        if !self.offers.iter().any(|offer| offer == id) {
            return Err(CommandError::NotOffered);
        }
        if self.diary.is_some() {
            self.offers.retain(|offer| offer != id);
        } else {
            self.offers.clear();
        }
        self.welcome(id);
        Ok(())
    }

    /// Writes a contract into the books, once.
    pub(crate) fn welcome(&mut self, id: &str) {
        if !self.has_signed(id) {
            let stamped = self.stamped_before.remove(id);
            self.signed.push(Signed::new(id, stamped));
        }
    }
}

impl World {
    /// The wish of an airline was fulfilled today. False when it has said thanks for that before.
    pub fn please(&mut self, contract: &str) -> bool {
        let content = Arc::clone(&self.content);
        let Some(contract) = content.contract(contract) else { return false };
        let is_new = self.books.pleased.insert(contract.id.clone());
        if is_new {
            // They will still know it at the next airport.
            self.books.memory.flags.insert(pleased(&contract.id));
            for effect in contract.thanks.iter().filter_map(EffectDef::at_once) {
                self.books.settle(&effect);
            }
        }
        is_new
    }
}

/// The flag for a wish that was fulfilled once, see [`crate::books::Memory`].
pub fn pleased(contract: &str) -> String {
    format!("pleased_{contract}")
}

impl Signed {
    pub(crate) fn new(id: &str, stamped: bool) -> Self {
        Self { contract: id.to_owned(), met: false, stamped, missed: 0, good: 0 }
    }
}

/// Share of the bags of a contract that made it, rounded down: 89.9 is not 90.
fn percent_of(content: &Content, contract: &ContractDef, flights: &[FlightReport]) -> u32 {
    let mine = flights.iter().filter(|report| {
        contract.flights.contains(&content.airport.flights[report.flight as usize].code)
    });
    let (planned, loaded) = mine.fold((0, 0), |(planned, loaded), report| {
        (planned + report.planned, loaded + report.loaded)
    });
    (loaded * 100).checked_div(planned).unwrap_or(0)
}
