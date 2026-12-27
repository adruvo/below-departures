//! The people on shift. Two or three stand in the hall by day, chosen the night before, and each of them does
//! one thing once a day, when the player calls. What that is stands in `content/incidents.json` like
//! everything else that can be asked: a question that waits `all_day`.

use serde::{Deserialize, Serialize};

use crate::command::{CommandError, OrderKind};
use crate::grid::Cell;
use crate::incident::question::{About, Target};
use crate::incident::{Effect, Incident, When};
use crate::world::{Time, World};

/// Who works at an airport.
#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Shift {
    /// So many of them stand in the hall on one day.
    pub seats: usize,
    pub people: Vec<Colleague>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Colleague {
    pub id: String,
    /// When they join.
    #[serde(default)]
    pub since: When,
}

/// What would happen if the player pointed at a field.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
pub struct Pointed {
    #[serde(flatten)]
    pub on: Target,
    /// The flight it would help, when it is about one.
    pub helps: Option<u8>,
    /// Bags that would be carried.
    pub bags: u32,
}

impl World {
    /// Everybody who works here by now, in the order in which they came.
    pub fn colleagues(&self) -> Vec<&str> {
        let people = self.content.airport.shift.iter().flat_map(|shift| &shift.people);
        let here = people.filter(|one| one.since.holds(&self.books));
        here.map(|one| one.id.as_str()).collect()
    }

    /// Who stands in the hall tomorrow, or today. While nobody was chosen the first ones do.
    pub fn on_shift(&self) -> Vec<String> {
        let here = self.colleagues();
        let seats = self.content.airport.shift.as_ref().map_or(0, |shift| shift.seats);
        match &self.books.shift {
            Some(chosen) => {
                chosen.iter().filter(|id| here.contains(&id.as_str())).cloned().collect()
            }
            None => here.into_iter().take(seats).map(str::to_owned).collect(),
        }
    }

    pub(crate) fn check_shift(&self, people: &[String]) -> Result<(), CommandError> {
        if self.time != Time::Night {
            return Err(CommandError::NotNow);
        }
        let seats = self.content.airport.shift.as_ref().map_or(0, |shift| shift.seats);
        let here = self.colleagues();
        let is_known =
            |(at, id): (usize, &String)| here.contains(&id.as_str()) && !people[..at].contains(id);
        let is_possible = people.len() <= seats && people.iter().enumerate().all(is_known);
        if is_possible { Ok(()) } else { Err(CommandError::NothingThere) }
    }

    /// The airport opens and they wait for a word.
    pub(super) fn begin_shift(&mut self) {
        if self.check_rules(OrderKind::Decide).is_err() {
            return;
        }
        for id in self.on_shift() {
            self.incidents.push(Incident { id, ..Incident::default() });
        }
    }

    /// Whom somebody on shift would help if the player pointed at a field, `None` when nothing would come of it.
    pub fn pointed(&self, id: &str, cell: Cell) -> Option<Pointed> {
        let asks = self.question(id)?;
        let airport = &self.content.airport;
        let on = match asks.about? {
            About::Belt => Target { cell: Some(cell), ..Target::default() },
            About::Gate => {
                let stand = Self::opening_near(&airport.stands, cell)?;
                let flight = self.flights.open_at(stand).or_else(|| self.flights.next_at(stand))?;
                Target { flight: Some(flight), ..Target::default() }
            }
            About::Hall => {
                let hall = Self::opening_near(&airport.sources, cell)?;
                Target { hall: Some(hall), ..Target::default() }
            }
        };
        let effects = &asks.choices.first()?.effects;
        let found: Option<Vec<Vec<Effect>>> =
            self.outcome(id, effects, on, Some(self.flights.now)).into_iter().collect();
        let mut pointed = Pointed { on, helps: on.flight, bags: 0 };
        for effect in found?.iter().flatten() {
            if let Effect::Carry { flight, most, .. } = effect {
                (pointed.helps, pointed.bags) = (Some(*flight), *most);
            }
        }
        Some(pointed)
    }
}
