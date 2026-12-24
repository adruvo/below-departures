//! Somebody wants to know something: on the telephone in the middle of a day, on a page at night, or a
//! person on shift who waits for a word all day long.

use serde::{Deserialize, Serialize};

use crate::command::CommandError;
use crate::event::Event;
use crate::grid::Cell;
use crate::incident::effect::{Effect, EffectDef};
use crate::incident::{Incident, IncidentDef};
use crate::rng::Rng;
use crate::units::seconds;
use crate::world::{Time, World};

/// More than so many are no choice, they are a list.
const MOST_CHOICES: usize = 3;
/// The answer of somebody who did not pick up.
pub const SILENCE: &str = "silence";

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Question {
    /// When it rings. Without hours it is a page: it is asked at night, until the airport opens.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rings: Option<Ring>,
    pub choices: Vec<Choice>,
    /// What happens when nobody answers. That is always allowed.
    #[serde(default)]
    pub silence: Vec<EffectDef>,
}

#[derive(Clone, Copy, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Ring {
    /// Second of the day, and for how long.
    pub at: u32,
    pub seconds: u32,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Choice {
    pub id: String,
    #[serde(default)]
    pub effects: Vec<EffectDef>,
}

/// Whom the player points at with an answer. It is for every effect that does not name somebody itself.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct Target {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub flight: Option<u8>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub hall: Option<u8>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub cell: Option<Cell>,
}

impl Question {
    pub(super) fn problems(&self, day: u32) -> Vec<&'static str> {
        let mut problems = Vec::new();
        let choices = &self.choices;
        let is_same = |(at, choice): (usize, &Choice)| {
            choice.id == SILENCE || choices[..at].iter().any(|other| other.id == choice.id)
        };
        if self.rings.is_some_and(|ring| ring.seconds == 0 || ring.at + ring.seconds > day) {
            problems.push("rings when nobody is there");
        }
        if choices.is_empty() || choices.len() > MOST_CHOICES {
            problems.push("asks without a choice or with too many");
        }
        if choices.iter().enumerate().any(is_same) {
            problems.push("has two choices with one name");
        }
        problems
    }

    /// Ticks of the day between which it can be answered.
    pub(super) fn hours(&self) -> Option<(u32, u32)> {
        self.rings.map(|ring| (seconds(ring.at), seconds(ring.at + ring.seconds)))
    }
}

impl World {
    /// What somebody would like to know right now.
    pub fn question(&self, id: &str) -> Option<&Question> {
        let incident = self.incident(id).filter(|incident| incident.answer.is_none())?;
        let is_open = match incident.rings {
            Some((from, until)) => {
                self.time == Time::Day && (from..until).contains(&self.flights.now)
            }
            None => self.time == Time::Night,
        };
        self.content.incident(id)?.asks.as_ref().filter(|_| is_open)
    }

    pub(crate) fn check_decision(
        &self,
        id: &str,
        choice: &str,
        on: Target,
    ) -> Result<(), CommandError> {
        self.incident(id).ok_or(CommandError::NothingThere)?;
        let choices = &self.question(id).ok_or(CommandError::NotNow)?.choices;
        let choice = choices.iter().find(|one| one.id == choice);
        let effects = &choice.ok_or(CommandError::NothingThere)?.effects;
        // Whoever points at somebody wants something to come of it.
        if on != Target::default() && self.outcome(id, effects, on).contains(&None) {
            return Err(CommandError::NothingThere);
        }
        let price = effects.iter().map(EffectDef::price).sum::<u32>();
        if price > self.books.money { Err(CommandError::TooExpensive) } else { Ok(()) }
    }

    /// Somebody has answered. From now on it is as if the day had been planned like that.
    pub(crate) fn decide(&mut self, id: &str, choice: &str, on: Target) {
        let choices = self.question(id).map(|asks| asks.choices.clone()).unwrap_or_default();
        let chosen = choices.into_iter().find(|one| one.id == choice);
        self.answer(id, choice, &chosen.map(|one| one.effects).unwrap_or_default(), on);
    }

    /// For each thing that is wanted whom it hits, `None` when that is nobody. An answer in the middle of
    /// a day may come too late for somebody.
    fn outcome(&self, id: &str, wanted: &[EffectDef], on: Target) -> Vec<Option<Vec<Effect>>> {
        let place = self.incidents.iter().position(|incident| incident.id == id);
        let parts = [11, u64::from(self.books.day), place.unwrap_or(0) as u64];
        let mut rng = Rng::stream(self.seed, &parts);
        let now = (self.time == Time::Day).then_some(self.flights.now);
        wanted.iter().map(|wanted| self.aim(&wanted.clone().on(on), now, &mut rng)).collect()
    }

    fn answer(&mut self, id: &str, answer: &str, effects: &[EffectDef], on: Target) {
        let found = self.outcome(id, effects, on).into_iter().flatten().flatten();
        for effect in found.collect::<Vec<_>>() {
            self.start_effect(id, effect);
        }
        if let Some(incident) = self.incidents.iter_mut().find(|incident| incident.id == id) {
            incident.answer = Some(answer.to_owned());
        }
        self.events.push(Event::Answered { incident: id.to_owned(), choice: answer.to_owned() });
    }

    /// Nobody picked up.
    fn hang_up(&mut self, id: &str) {
        let asks = self.content.incident(id).and_then(|def| def.asks.as_ref());
        let silence = asks.map(|asks| asks.silence.clone()).unwrap_or_default();
        self.answer(id, SILENCE, &silence, Target::default());
    }

    /// The airport opens: pages nobody has answered are put away.
    pub(crate) fn close_pages(&mut self) {
        let has_page = |incident: &&Incident| {
            incident.rings.is_none() && self.question(&incident.id).is_some()
        };
        let pages = self.incidents.iter().filter(has_page).map(|incident| incident.id.clone());
        for id in pages.collect::<Vec<_>>() {
            self.hang_up(&id);
        }
    }

    /// Somebody rings, or gives up.
    pub(super) fn watch_questions(&mut self) {
        let now = self.flights.now;
        for at in 0..self.incidents.len() {
            let incident = &self.incidents[at];
            let Some((from, until)) = incident.rings.filter(|_| incident.answer.is_none()) else {
                continue;
            };
            let id = incident.id.clone();
            if now == from {
                self.events.push(Event::Rings { incident: id });
            } else if now >= until {
                self.hang_up(&id);
            }
        }
    }
}

impl IncidentDef {
    /// Whether it says nothing at all before somebody rings.
    pub(super) fn is_secret(&self) -> bool {
        self.effects.is_empty() && self.asks.as_ref().is_some_and(|asks| asks.rings.is_some())
    }
}
