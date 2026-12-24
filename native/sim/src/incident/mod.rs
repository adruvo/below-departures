//! What happens to an airport that nobody built: fog, a strike, a telephone call. It is data in
//! `content/incidents.json` or in the airport file: when it comes, what it does, what it asks.
//!
//! What it does is a list of [`Effect`]s, a closed list that everybody shares who changes a day. An
//! [`EffectDef`] says what is wanted (`{"do": "later", "seconds": 24}`), [`aim`] looks for whom it can
//! hit so that the day stays fair, and [`run`] lets it begin and end.
//!
//! | Known the night before | What happens | The answer |
//! | --- | --- | --- |
//! | fog | planes come and leave later, bags do not | room to wait: racks, long branches |
//! | gate change | a flight leaves from another stand | a new rule and a way to that stand |
//! | motor | a belt smokes from the morning and stops later | replace it, or a way around it |
//! | strike | no desk works for a while, then all bags come at once | a second way, racks |
//! | team | a football team checks in all at once | a splitter, a faster belt |

mod aim;
mod effect;
mod run;
mod when;

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

use crate::command::CommandError;
use crate::event::Event;
use crate::rng::Rng;
use crate::units::seconds;
use crate::world::{Time, World};

pub use effect::{Active, Effect, EffectDef};
pub use when::When;

/// More than so many are no choice, they are a list.
const MOST_CHOICES: usize = 3;
/// So many a day come because their time has come, besides the one whose turn it is.
const MOST_A_DAY: usize = 2;
/// The answer of somebody who did not pick up.
pub const SILENCE: &str = "silence";

/// When an airport has trouble, and which.
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Troubles {
    pub from_day: u32,
    /// Days from one to the next.
    pub every: u32,
    /// Names of incidents. They take turns in this order.
    pub kinds: Vec<String>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct IncidentDef {
    /// Once in a career, on the first day this holds. Without it, when it is its turn, see [`Troubles`].
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub when: Option<When>,
    /// What the board announces the night before.
    #[serde(default)]
    pub effects: Vec<EffectDef>,
    /// What somebody wants to know while the airport is open.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub asks: Option<Question>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Question {
    /// Second of the day at which it rings, and for how long.
    pub at: u32,
    pub seconds: u32,
    pub choices: Vec<Choice>,
    /// What happens when nobody picks up. That is always allowed.
    #[serde(default)]
    pub silence: Vec<EffectDef>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Choice {
    pub id: String,
    #[serde(default)]
    pub effects: Vec<EffectDef>,
}

/// An incident of the day that is on the board.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Incident {
    pub id: String,
    /// Ticks of the day between which somebody waits for an answer.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rings: Option<(u32, u32)>,
    /// What was chosen, or [`SILENCE`].
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub answer: Option<String>,
}

impl IncidentDef {
    pub(crate) fn problems(&self) -> Vec<&'static str> {
        let mut problems = Vec::new();
        if self.effects.is_empty() && self.asks.is_none() {
            problems.push("does nothing");
        }
        if let Some(Question { seconds, choices, .. }) = &self.asks {
            let is_same = |(at, choice): (usize, &Choice)| {
                choice.id == SILENCE || choices[..at].iter().any(|other| other.id == choice.id)
            };
            if *seconds == 0 || choices.is_empty() || choices.len() > MOST_CHOICES {
                problems.push("asks without a choice or too many of them");
            }
            if choices.iter().enumerate().any(is_same) {
                problems.push("has two choices with one name");
            }
        }
        problems
    }
}

impl World {
    pub fn incident(&self, id: &str) -> Option<&Incident> {
        self.incidents.iter().find(|incident| incident.id == id)
    }

    /// Draws what goes wrong on the coming day. All its flights have to be on the board already.
    pub(crate) fn draw_incidents(&mut self) {
        let mut turn = Rng::stream(self.seed, &[4, u64::from(self.books.day)]);
        // A kind that finds nobody to trouble today leaves its turn to the next.
        let _ = self.whose_turn().into_iter().any(|id| self.announce_incident(&id, &mut turn));
        if !self.content.play.rules.stories {
            return;
        }
        let own: BTreeMap<String, IncidentDef> = self.content.airport.incidents.clone();
        let is_due = |(id, def): &(&String, &IncidentDef)| {
            let is_new = !self.books.seen.contains(*id);
            is_new && def.when.as_ref().is_some_and(|when| when.holds(&self.books))
        };
        let due: Vec<&String> = own.iter().filter(is_due).map(|(id, _)| id).collect();
        for (at, id) in due.into_iter().take(MOST_A_DAY).enumerate() {
            let parts = [10, u64::from(self.books.day), at as u64];
            self.announce_incident(id, &mut Rng::stream(self.seed, &parts));
        }
    }

    fn whose_turn(&self) -> Vec<String> {
        let Some(troubles) = &self.content.airport.troubles else { return Vec::new() };
        let since = self.books.day.checked_sub(troubles.from_day);
        let Some(since) = since.filter(|since| since.is_multiple_of(troubles.every)) else {
            return Vec::new();
        };
        let turn = (since / troubles.every) as usize % troubles.kinds.len();
        let (before, after) = troubles.kinds.split_at(turn);
        after.iter().chain(before).cloned().collect()
    }

    /// Puts an incident on the board. False when it finds nobody.
    fn announce_incident(&mut self, id: &str, rng: &mut Rng) -> bool {
        let Some(def) = self.content.incident(id).cloned() else { return false };
        let mut effects = Vec::new();
        for wanted in &def.effects {
            let Some(found) = self.aim(wanted, None, rng) else { return false };
            effects.extend(found);
        }
        let rings = def.asks.map(|asks| (seconds(asks.at), seconds(asks.at + asks.seconds)));
        self.incidents.push(Incident { id: id.to_owned(), rings, answer: None });
        effects.into_iter().for_each(|effect| self.add_effect(id, effect));
        true
    }

    pub(crate) fn check_decision(&self, id: &str, choice: &str) -> Result<(), CommandError> {
        let incident = self.incident(id).ok_or(CommandError::NothingThere)?;
        let now = self.flights.now;
        let is_ringing = incident.rings.is_some_and(|(from, until)| (from..until).contains(&now));
        if self.time != Time::Day || !is_ringing || incident.answer.is_some() {
            return Err(CommandError::NotNow);
        }
        let choice = self.choice(id, choice).ok_or(CommandError::NothingThere)?;
        let price = choice.effects.iter().map(EffectDef::price).sum::<u32>();
        if price > self.books.money { Err(CommandError::TooExpensive) } else { Ok(()) }
    }

    fn choice(&self, id: &str, choice: &str) -> Option<&Choice> {
        let asks = self.content.incident(id)?.asks.as_ref()?;
        asks.choices.iter().find(|one| one.id == choice)
    }

    /// Somebody has answered. From now on it is as if the day had been planned like that.
    pub(crate) fn decide(&mut self, id: &str, choice: &str) {
        let effects = self.choice(id, choice).map(|choice| choice.effects.clone());
        self.answer(id, choice, &effects.unwrap_or_default());
    }

    fn answer(&mut self, id: &str, answer: &str, effects: &[EffectDef]) {
        let Some(at) = self.incidents.iter().position(|incident| incident.id == id) else { return };
        self.incidents[at].answer = Some(answer.to_owned());
        let parts = [11, u64::from(self.books.day), at as u64];
        let mut rng = Rng::stream(self.seed, &parts);
        for wanted in effects {
            // Whom it was meant for may be gone by now. Then nothing comes of it.
            let found = self.aim(wanted, Some(self.flights.now), &mut rng).unwrap_or_default();
            found.into_iter().for_each(|effect| self.start_effect(id, effect));
        }
        self.events.push(Event::Answered { incident: id.to_owned(), choice: answer.to_owned() });
    }

    /// Somebody rings, or gives up.
    fn watch_questions(&mut self) {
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
                let asks = self.content.incident(&id).and_then(|def| def.asks.as_ref());
                let silence = asks.map(|asks| asks.silence.clone()).unwrap_or_default();
                self.answer(&id, SILENCE, &silence);
            }
        }
    }

    /// Whether nothing more comes of it, so that nobody has to be warned.
    pub fn is_incident_over(&self, id: &str) -> bool {
        let mut effects = self.effects.iter().filter(|active| active.by == id);
        effects.all(|active| self.is_effect_over(&active.effect))
    }

    /// Whether it comes back on no other day.
    pub(crate) fn is_once(&self, id: &str) -> bool {
        self.content.incident(id).is_some_and(|def| def.when.is_some())
    }

    /// Whether anybody knows of it yet: a call says nothing before it rings.
    pub fn is_incident_known(&self, id: &str) -> bool {
        let is_ringing = |incident: &Incident| {
            let rang = incident.rings.is_some_and(|(from, _)| self.flights.now >= from);
            self.time == Time::Day && rang
        };
        let is_announced = self.effects.iter().any(|active| active.by == id);
        is_announced || self.incident(id).is_some_and(is_ringing)
    }
}
