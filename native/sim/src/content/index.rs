//! What there is to play: `content/index.json`. The rules need little of it, the game reads the rest.

use std::collections::BTreeSet;

use serde::Deserialize;
use serde::de::IgnoredAny;

use crate::rng::Rng;

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Index {
    /// In the order a career visits them.
    pub airports: Vec<Entry>,
    /// Which of them take turns on the schedule of the day. Every pool counts until the next one
    /// begins, so a new airport gets a new pool, and the days before stay what they were.
    pub daily: Vec<Pool>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Entry {
    pub id: String,
    /// Any finished one of these opens it.
    pub needs: Vec<String>,
    pub achievement: String,
    #[serde(default)]
    pub demo: bool,
    #[serde(default)]
    pub tips: IgnoredAny,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Pool {
    /// The first date it counts for, as days since 1970.
    pub from: u32,
    pub airports: Vec<String>,
}

impl Index {
    pub fn read(text: &str) -> Result<Self, String> {
        let index: Self =
            serde_json::from_str(text).map_err(|error| format!("index.json: {error}"))?;
        let problems = index.problems();
        if problems.is_empty() { Ok(index) } else { Err(problems.join("\n")) }
    }

    fn problems(&self) -> Vec<String> {
        let mut problems = Vec::new();
        let mut earlier = BTreeSet::new();
        for (place, entry) in self.airports.iter().enumerate() {
            let is_open = entry.needs.is_empty() == (place == 0);
            if !is_open || !entry.needs.iter().all(|id| earlier.contains(id)) {
                problems.push(format!("index.json: {} opens with one before it", entry.id));
            }
            if !earlier.insert(&entry.id) {
                problems.push(format!("index.json: {} is there twice", entry.id));
            }
        }
        if self.daily.first().is_none_or(|pool| pool.from > 0) {
            problems.push("index.json: no schedule for the first date".into());
        }
        if !self.daily.is_sorted_by(|one, next| one.from < next.from) {
            problems.push("index.json: the pools are not in the order of their dates".into());
        }
        for pool in &self.daily {
            let once: BTreeSet<&String> = pool.airports.iter().collect();
            if once.is_empty() || once.len() < pool.airports.len() || !once.is_subset(&earlier) {
                problems.push(format!("index.json: the pool of {} is wrong", pool.from));
            }
        }
        problems
    }

    /// The airport of the schedule of a day, the same everywhere.
    pub fn airport_of(&self, date: u32) -> Option<&str> {
        let pool = self.daily.iter().rfind(|pool| pool.from <= date)?;
        let (day, count) = ((date - pool.from) as usize, pool.airports.len());
        // Neighbouring days show different places, and every place comes once in a round.
        let round = pool.from as usize + day / count;
        let mut order: Vec<&String> = pool.airports.iter().collect();
        Rng::stream(round as u64, &[8]).shuffle(&mut order);
        order.get(day % count).map(|id| id.as_str())
    }
}
