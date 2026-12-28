//! Evenings on which somebody wishes for something, as data: who flies, what the wish is and at which hours
//! its flights go. `tests/wishes/cases.json` has one for every wish of the calendar.

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};
use serde_json::Value;
use sim::content::{Content, Names};
use sim::evening::{self, Hours};
use sim::wish::Wish;

use super::Evening;

/// Money is no matter when it is asked what a machine can do.
const PLENTY: u32 = 10_000_000;

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Case {
    /// Its name in the calendar.
    pub evening: String,
    pub airport: String,
    pub contract: String,
    pub wish: Wish,
    /// Contracts signed on that evening, this one among them.
    pub tonight: Vec<String>,
    /// Those from the evenings before.
    pub before: Vec<String>,
    #[serde(default)]
    pub hours: BTreeMap<String, Hours>,
    /// The card of the reserve that is on the table instead of its own.
    #[serde(default)]
    pub surprise: Option<String>,
}

/// Plans of the bots that bring a contract to its target, and those of them that miss its wish.
#[derive(Clone, Copy, Debug, Default)]
pub struct Share {
    pub met: usize,
    pub missed: usize,
}

/// Who else flies on the day a machine is tried.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Company {
    /// Everybody who has signed so far.
    All,
    /// Those of the same evening.
    Tonight,
    Nobody,
}

impl Case {
    /// The name of this wish among all of them, for a file.
    pub fn name(&self) -> String {
        let wish = serde_json::to_value(&self.wish).unwrap_or_default();
        let wish = wish["kind"].as_str().unwrap_or_default();
        let surprise = self.surprise.iter().map(|card| format!("_{card}")).collect::<String>();
        format!("{}_{}_{wish}{surprise}", self.evening, self.contract)
    }

    /// Reads a file of cases. `content` gives an airport by its name.
    pub fn read(text: &str, content: impl Fn(&str) -> Content) -> Result<Vec<Self>, String> {
        let mut cases: Vec<Value> = serde_json::from_str(text).map_err(|why| why.to_string())?;
        let mut names: BTreeMap<String, Names> = BTreeMap::new();
        let one = |case: &mut Value| {
            let airport = case["airport"].as_str().unwrap_or_default().to_owned();
            let names = names.entry(airport.clone());
            names.or_insert_with(|| Names::of(&content(&airport).airport)).number(case)?;
            serde_json::from_value(case.take()).map_err(|why| format!("a case of {airport}: {why}"))
        };
        cases.iter_mut().map(one).collect()
    }

    /// The airport of that evening.
    pub fn content(&self, mut content: Content, company: Company) -> Result<Content, String> {
        let airport = &mut content.airport;
        airport.money = PLENTY;
        let mut signed: BTreeSet<&String> = BTreeSet::from([&self.contract]);
        if company != Company::Nobody {
            signed.extend(&self.tonight);
        }
        if company == Company::All {
            signed.extend(&self.before);
        }
        // Nobody can keep away from somebody who is not there.
        if let Wish::Apart { contract } = &self.wish {
            signed.insert(contract);
        }
        airport.signed = signed.into_iter().cloned().collect();
        for (code, hours) in &self.hours {
            let flight = airport.flights.iter_mut().find(|flight| flight.code == *code);
            hours.write_into(flight.ok_or_else(|| format!("no flight is called {code}"))?);
        }
        let mine = airport.contracts.iter_mut().find(|contract| contract.id == self.contract);
        let mine = mine.ok_or_else(|| format!("no contract is called {}", self.contract))?;
        mine.wish = Some(self.wish.clone());
        // Whoever wants something of the way has a gate that is known in the morning.
        let flights =
            airport.flights.iter_mut().filter(|flight| mine.flights.contains(&flight.code));
        flights.for_each(|flight| flight.announce = None);
        if let Some(id) = &self.surprise {
            let calendar = content.calendar.clone().ok_or("no calendar")?;
            let card = calendar.card(id).ok_or_else(|| format!("no card is called {id}"))?;
            card.day.write_into(&mut content);
            content.airport.guests = card.guests.iter().map(|one| one.code.clone()).collect();
        }
        let calendar = content.calendar.clone();
        for card in calendar.iter().flat_map(|calendar| self.cards_so_far(&calendar.evenings)) {
            content.airport.damp.extend(&card.stays.damp);
        }
        let problems = content.check_evening(&content.airport.signed);
        if problems.is_empty() { Ok(content) } else { Err(problems.join("\n")) }
    }

    /// The cards that were on the table by then. Whoever asks for the second time comes after all of them.
    fn cards_so_far<'a>(&self, all: &'a [evening::Evening]) -> &'a [evening::Evening] {
        let is_mine = |card: &evening::Evening| card.letter.contracts.contains(&self.contract);
        let own = all.iter().position(is_mine).filter(|_| !self.evening.ends_with('R'));
        own.map_or(all, |own| &all[..=own])
    }

    /// How hard the wish is for whoever has not heard of it, over so many seeds.
    pub fn share(&self, content: impl Fn() -> Content, seeds: u64) -> Result<Share, String> {
        let mut share = Share::default();
        for seed in 1..=seeds {
            let evening = self.evening(content(), Company::All, seed)?;
            let trials = evening.reference().into_iter().filter(|(_, _, trial)| trial.met);
            for (_, _, trial) in trials {
                share.met += 1;
                share.missed += usize::from(!trial.is_kept());
            }
        }
        Ok(share)
    }

    /// The evening with the parts that the stamps of the contracts before it can have unlocked.
    pub fn evening(
        &self,
        content: Content,
        company: Company,
        seed: u64,
    ) -> Result<Evening, String> {
        let before = self.before.iter().filter_map(|id| content.contract(id));
        let stamps = before.map(|contract| contract.stamps).sum();
        let content = self.content(content, company)?;
        Evening::new(content, &self.contract, seed, stamps).ok_or_else(|| "nobody wishes".into())
    }
}
