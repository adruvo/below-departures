//! Evenings on which somebody wishes for something, as data: who flies, what the wish is and at which hours
//! its flights go. `tests/wishes/cases.json` has one for every wish of the calendar.

use std::collections::{BTreeMap, BTreeSet};

use serde::Deserialize;
use serde_json::Value;
use sim::content::{Content, FlightDef, Names};
use sim::wish::Wish;

use super::Evening;

/// Money is no matter when it is asked what a machine can do.
const PLENTY: u32 = 10_000_000;

/// The hours of a flight on that evening, where they are not those of the airport.
#[derive(Clone, Debug, Default, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Hours {
    pub checkin: Option<(u32, u32)>,
    pub open: Option<u32>,
    pub close: Option<u32>,
    pub bags: Option<u32>,
    pub stand: Option<u8>,
    pub hall: Option<u8>,
}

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
}

/// Who else flies on the day a machine is tried.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Company {
    /// Everybody who has signed so far.
    All,
    /// Those of the same evening.
    Tonight,
    Nobody,
}

impl Case {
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
            hours.set(flight.ok_or_else(|| format!("no flight is called {code}"))?);
        }
        let mine = airport.contracts.iter_mut().find(|contract| contract.id == self.contract);
        let mine = mine.ok_or_else(|| format!("no contract is called {}", self.contract))?;
        mine.wish = Some(self.wish.clone());
        // Whoever wants something of the way has a gate that is known in the morning.
        let flights =
            airport.flights.iter_mut().filter(|flight| mine.flights.contains(&flight.code));
        flights.for_each(|flight| flight.announce = None);
        let problems = content.check_evening(&content.airport.signed);
        if problems.is_empty() { Ok(content) } else { Err(problems.join("\n")) }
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

impl Hours {
    pub fn set(&self, flight: &mut FlightDef) {
        fn set<T: Copy>(value: &mut T, new: Option<T>) {
            *value = new.unwrap_or(*value);
        }
        set(&mut flight.checkin, self.checkin);
        set(&mut flight.open, self.open);
        set(&mut flight.close, self.close);
        set(&mut flight.bags, self.bags);
        set(&mut flight.stand, self.stand);
        set(&mut flight.source, self.hall);
    }
}
