//! Names and numbers. In files, saves and codes every flight, stand, hall, piece of land and unlock has a
//! name. In a running world it is a number, its place in the list. This is where one becomes the
//! other, so that a list can grow or be sorted and nothing old means something else.

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::content::Airport;

/// Names in the order of the numbers they stand for.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct Names {
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub flights: Vec<String>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub stands: Vec<String>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub halls: Vec<String>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub parcels: Vec<String>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub unlocks: Vec<String>,
}

/// Today's number for each number of another list, `None` for what is gone.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) struct Numbers {
    pub flights: Vec<Option<u8>>,
    pub stands: Vec<Option<u8>>,
    pub halls: Vec<Option<u8>>,
    pub parcels: Vec<Option<usize>>,
    pub unlocks: Vec<Option<usize>>,
}

impl Names {
    pub fn of(airport: &Airport) -> Self {
        Self {
            flights: airport.flights.iter().map(|flight| flight.code.clone()).collect(),
            stands: airport.stands.iter().map(|stand| stand.id.clone()).collect(),
            halls: airport.sources.iter().map(|hall| hall.id.clone()).collect(),
            parcels: airport.parcels.iter().map(|parcel| parcel.id.clone()).collect(),
            unlocks: airport.unlocks.iter().map(|unlock| unlock.id.clone()).collect(),
        }
    }

    /// What an airport file calls its things, before it is read any further.
    pub(crate) fn declared(airport: &Value) -> Result<Self, String> {
        let list = |list: &str, key: &str| {
            let things = airport.get(list).and_then(Value::as_array).into_iter().flatten();
            let names = things.map(|thing| thing.get(key).and_then(Value::as_str));
            let names: Option<Vec<String>> = names.map(|name| name.map(str::to_owned)).collect();
            let names = names.ok_or_else(|| format!("airport: {list} without a name"))?;
            let is_new = |seen: &mut BTreeSet<String>, name: &String| seen.insert(name.clone());
            let mut seen = BTreeSet::new();
            match names.iter().find(|name| !is_new(&mut seen, name)) {
                Some(twice) => Err(format!("airport: {list} has {twice} twice")),
                None => Ok(names),
            }
        };
        Ok(Self {
            flights: list("flights", "code")?,
            stands: list("stands", "id")?,
            halls: list("sources", "id")?,
            parcels: list("parcels", "id")?,
            unlocks: list("unlocks", "id")?,
        })
    }

    /// Writes numbers where a file speaks of a name. The word before it says what it is the name of,
    /// wherever that stands. Contracts keep the names of their flights.
    pub fn number(&self, file: &mut Value) -> Result<(), String> {
        match file {
            Value::Array(list) => list.iter_mut().try_for_each(|one| self.number(one)),
            Value::Object(table) => {
                let is_rule = table.contains_key("by");
                table.iter_mut().try_for_each(|(key, value)| match key.as_str() {
                    "flight" => replace(&self.flights, "flight", value),
                    "flights" if is_rule => replace(&self.flights, "flight", value),
                    "stand" | "gate" | "gates" | "piers" => replace(&self.stands, "stand", value),
                    "source" | "hall" => replace(&self.halls, "hall", value),
                    _ => self.number(value),
                })
            }
            _ => Ok(()),
        }
    }

    pub(crate) fn numbers_in(&self, today: &Self) -> Numbers {
        fn find<T: TryFrom<usize>>(names: &[String], today: &[String]) -> Vec<Option<T>> {
            let place = |name| today.iter().position(|other| other == name);
            names.iter().map(|name| place(name).and_then(|at| T::try_from(at).ok())).collect()
        }
        Numbers {
            flights: find(&self.flights, &today.flights),
            stands: find(&self.stands, &today.stands),
            halls: find(&self.halls, &today.halls),
            parcels: find(&self.parcels, &today.parcels),
            unlocks: find(&self.unlocks, &today.unlocks),
        }
    }
}

fn replace(names: &[String], what: &str, value: &mut Value) -> Result<(), String> {
    match value {
        Value::Array(list) => list.iter_mut().try_for_each(|one| replace(names, what, one)),
        Value::String(name) => {
            let place = names.iter().position(|other| other == name);
            *value = place.ok_or_else(|| format!("airport: no {what} is called {name}"))?.into();
            Ok(())
        }
        other => Err(format!("airport: {other} is no name of a {what}")),
    }
}
