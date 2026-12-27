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
/// When the hall is not quiet a call tries again after so long.
const CALL_AGAIN: u32 = seconds(5);
/// Nobody rings so shortly before the end.
const LAST_CALL: u32 = seconds(60);
/// The answer of somebody who did not pick up.
pub const SILENCE: &str = "silence";

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Question {
    /// When it rings. Without hours it is a page: it is asked at night, until the airport opens.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rings: Option<Ring>,
    /// Somebody on shift: waits as long as the airport is open, and says nothing on their own.
    #[serde(default, skip_serializing_if = "is_not")]
    pub all_day: bool,
    /// What it is about: whom a call means, or where the player has to point.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub about: Option<About>,
    pub choices: Vec<Choice>,
    /// What happens when nobody answers. That is always allowed.
    #[serde(default)]
    pub silence: Vec<EffectDef>,
}

const fn is_not(flag: &bool) -> bool {
    !*flag
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum About {
    Belt,
    /// The flight whose door is open there, or the next one.
    Gate,
    Hall,
}

#[derive(Clone, Copy, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Ring {
    /// The first second of the day at which it may be, and for how long. It waits until the hall is quiet.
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
                // In the first tick it is still open whether the hall is quiet enough.
                self.time == Time::Day && (from + 1..until).contains(&self.flights.now)
            }
            None if self.content.incident(id)?.asks.as_ref()?.all_day => self.time == Time::Day,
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
        let asks = self.question(id).ok_or(CommandError::NotNow)?;
        let choice = asks.choices.iter().find(|one| one.id == choice);
        let effects = &choice.ok_or(CommandError::NothingThere)?.effects;
        // Whoever points at somebody wants something to come of it.
        let is_pointed = on != Target::default() || asks.all_day;
        if is_pointed && self.outcome(id, effects, on, self.now()).contains(&None) {
            return Err(CommandError::NothingThere);
        }
        let price = effects.iter().map(EffectDef::price).sum::<u32>();
        if price > self.books.money { Err(CommandError::TooExpensive) } else { Ok(()) }
    }

    /// The tick of the day, while there is one.
    fn now(&self) -> Option<u32> {
        (self.time == Time::Day).then_some(self.flights.now)
    }

    /// Somebody has answered. From now on it is as if the day had been planned like that.
    pub(crate) fn decide(&mut self, id: &str, choice: &str, on: Target) {
        let choices = self.question(id).map(|asks| asks.choices.clone()).unwrap_or_default();
        let chosen = choices.into_iter().find(|one| one.id == choice);
        self.answer(id, choice, &chosen.map(|one| one.effects).unwrap_or_default(), on);
    }

    /// For each thing that is wanted whom it hits, `None` when that is nobody. An answer in the middle of
    /// a day may come too late for somebody.
    pub(super) fn outcome(
        &self,
        id: &str,
        wanted: &[EffectDef],
        on: Target,
        now: Option<u32>,
    ) -> Vec<Option<Vec<Effect>>> {
        let place = self.incidents.iter().position(|incident| incident.id == id);
        let parts = [11, u64::from(self.books.day), place.unwrap_or(0) as u64];
        let mut rng = Rng::stream(self.seed, &parts);
        wanted.iter().map(|wanted| self.aim(&wanted.clone().on(on), now, &mut rng)).collect()
    }

    fn answer(&mut self, id: &str, answer: &str, effects: &[EffectDef], on: Target) {
        // Whoever answers a call means the one it is about.
        let whom = self.incident(id).and_then(|incident| incident.on);
        let on = if on == Target::default() { whom.unwrap_or_default() } else { on };
        let found = self.outcome(id, effects, on, self.now()).into_iter().flatten().flatten();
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
        let open = self.incidents.iter().filter(|incident| incident.answer.is_none());
        let rings = open.filter_map(|one| Some((one.id.clone(), one.rings?)));
        for (id, (from, until)) in rings.collect::<Vec<_>>() {
            if now == from {
                self.ring(&id, until);
            } else if now >= until {
                self.hang_up(&id);
            }
        }
    }

    /// Nobody rings in the middle of a jam: then a little later, or on another day.
    fn ring(&mut self, id: &str, until: u32) {
        let whom = if self.is_calm(id, until) { self.whom(id, until) } else { None };
        let last = self.content.day_ticks().saturating_sub(LAST_CALL);
        let Some(incident) = self.incidents.iter_mut().find(|incident| incident.id == id) else {
            return;
        };
        if let Some(whom) = whom {
            incident.on = Some(whom).filter(|whom| *whom != Target::default());
            self.books.memory.seen.insert(id.to_owned());
            self.events.push(Event::Rings { incident: id.to_owned() });
        } else if until + CALL_AGAIN > last {
            self.incidents.retain(|incident| incident.id != id);
        } else if let Some((from, until)) = &mut incident.rings {
            *from += CALL_AGAIN;
            *until += CALL_AGAIN;
        }
    }

    /// The player has little to do: no belt is jammed, nobody else has called today and no door closes
    /// meanwhile.
    fn is_calm(&self, id: &str, until: u32) -> bool {
        let now = self.flights.now;
        let is_other = |incident: &&Incident| {
            let rings = incident.rings.is_some_and(|(from, until)| (from..until).contains(&now));
            let has_rung = incident.rings.is_some() && incident.answer.is_some();
            incident.id != id && (has_rung || rings)
        };
        let closes = |flight: &crate::flight::Flight| (now..until).contains(&flight.close);
        self.jams().is_empty()
            && !self.incidents.iter().any(|incident| is_other(&incident))
            && !self.flights.active().any(|(_, flight)| closes(flight))
    }

    /// Whom a call is about: the first plane to leave for which every answer still means something.
    fn whom(&self, id: &str, until: u32) -> Option<Target> {
        let asks = self.content.incident(id)?.asks.as_ref()?;
        if asks.about.is_none() {
            return Some(Target::default());
        }
        let mut flights: Vec<_> = self.flights.active().collect();
        flights.retain(|(_, flight)| flight.close > until);
        flights.sort_by_key(|(_, flight)| flight.close);
        let is_belt = asks.about == Some(About::Belt);
        let ons = flights.into_iter().map(|(id, flight)| {
            // The first belt behind the desks.
            let desk = &self.content.airport.sources[usize::from(flight.source)];
            let cell = is_belt.then(|| desk.cell.step(desk.dir));
            Target { flight: Some(id), hall: Some(flight.source), cell }
        });
        ons.into_iter().find(|on| {
            asks.choices
                .iter()
                .all(|choice| !self.outcome(id, &choice.effects, *on, Some(until)).contains(&None))
        })
    }
}

impl IncidentDef {
    /// Whether it says nothing at all before somebody rings.
    pub(super) fn is_secret(&self) -> bool {
        self.effects.is_empty() && self.asks.as_ref().is_some_and(|asks| asks.rings.is_some())
    }
}
