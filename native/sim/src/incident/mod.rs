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
mod hands;
mod question;
mod roads;
mod run;
mod shift;
mod timetable;
mod when;

use serde::{Deserialize, Serialize};

use crate::rng::Rng;
use crate::world::{Time, World};

pub use effect::{Active, Effect, EffectDef, End};
pub use question::{About, Choice, Question, Ring, SILENCE, Target};
pub use shift::{Colleague, Pointed, Shift};
pub use when::When;

/// So many a day come because their time has come, besides the one whose turn it is.
const MOST_A_DAY: usize = 2;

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
    /// On every day on which `when` holds, not only on the first.
    #[serde(default)]
    pub again: bool,
    /// What the board announces the night before.
    #[serde(default)]
    pub effects: Vec<EffectDef>,
    /// What somebody wants to know while the airport is open.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub asks: Option<Question>,
    /// The story it is a step of, see [`crate::content::Content::read`].
    #[serde(default, skip_deserializing, skip_serializing_if = "Option::is_none")]
    pub story: Option<String>,
}

/// An incident of the day that is on the board.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct Incident {
    pub id: String,
    /// Ticks of the day between which somebody waits for an answer.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rings: Option<(u32, u32)>,
    /// What was chosen, or [`SILENCE`].
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub answer: Option<String>,
    /// Whom a call is about. Decided when it rings.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub on: Option<Target>,
}

impl IncidentDef {
    pub(crate) fn problems(&self, day: u32) -> Vec<&'static str> {
        let mut problems = Vec::new();
        if self.effects.is_empty() && self.asks.is_none() {
            problems.push("does nothing");
        }
        if self.again && self.when.is_none() {
            problems.push("comes again and nobody knows when");
        }
        problems.extend(self.asks.iter().flat_map(|asks| asks.problems(day)));
        problems
    }

    /// Whether it comes back on no other day.
    fn is_once(&self) -> bool {
        self.when.is_some() && !self.again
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
        let (once, again): (Vec<_>, Vec<_>) = self.due().into_iter().partition(|(_, once)| *once);
        let due = once.into_iter().take(MOST_A_DAY).chain(again);
        for (at, (id, _)) in due.enumerate() {
            let parts = [10, u64::from(self.books.day), at as u64];
            self.announce_incident(&id, &mut Rng::stream(self.seed, &parts));
        }
    }

    /// Somebody has signed: a step of a story that waited for one of these flights happens after all.
    pub(crate) fn go_on_with_stories(&mut self) {
        let has_stories = self.content.play.rules.stories && self.books.diary.is_some();
        for (id, _) in if has_stories { self.due() } else { Vec::new() } {
            let is_new = self.incident(&id).is_none();
            let parts = [10, u64::from(self.books.day), MOST_A_DAY as u64];
            if is_new && self.announce_incident(&id, &mut Rng::stream(self.seed, &parts)) {
                self.schedule_all();
            }
        }
    }

    /// What wants to happen on the coming day, and whether only once.
    fn due(&self) -> Vec<(String, bool)> {
        let memory = &self.books.memory;
        let own = self.content.airport.incidents.iter();
        let is_due = own.filter(|(id, def)| {
            let is_over = def.is_once() && memory.seen.contains(*id);
            !is_over && def.when.as_ref().is_some_and(|when| when.holds(&self.books))
        });
        is_due.map(|(id, def)| (id.clone(), def.is_once())).collect()
    }

    /// The day begins: what happens only once has happened now, and everybody is paid.
    pub(crate) fn begin_incidents(&mut self) {
        self.close_pages();
        for incident in &self.incidents {
            let is_once = self.content.incident(&incident.id).is_some_and(IncidentDef::is_once);
            // A call has happened when somebody has heard it.
            if is_once && incident.rings.is_none() {
                self.books.memory.seen.insert(incident.id.clone());
            }
        }
        for active in &self.effects {
            self.books.settle(&active.effect);
        }
        self.begin_shift();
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

    /// Somebody it was meant for is gone. It looks for others.
    pub(crate) fn announce_again(&mut self, id: &str) {
        self.effects.retain(|active| active.by != id);
        self.incidents.retain(|incident| incident.id != id);
        self.announce_incident(id, &mut Rng::stream(self.seed, &[4, u64::from(self.books.day), 1]));
    }

    /// Puts an incident on the board. False when it finds nobody.
    fn announce_incident(&mut self, id: &str, rng: &mut Rng) -> bool {
        let Some(def) = self.content.incident(id).cloned() else { return false };
        let mut effects = Vec::new();
        for wanted in &def.effects {
            let Some(found) = self.aim(wanted, None, rng) else { return false };
            effects.extend(found);
        }
        let rings = def.asks.and_then(|asks| asks.hours());
        self.incidents.push(Incident { id: id.to_owned(), rings, ..Incident::default() });
        effects.into_iter().for_each(|effect| self.add_effect(id, effect));
        true
    }

    /// Whether nothing more comes of it, so that nobody has to be warned.
    pub fn is_incident_over(&self, id: &str) -> bool {
        let mut effects = self.effects.iter().filter(|active| active.by == id);
        effects.all(|active| self.is_effect_over(&active.effect))
    }

    /// Whether anybody knows of it yet: a call says nothing before it rings.
    pub fn is_incident_known(&self, id: &str) -> bool {
        let is_secret = self.content.incident(id).is_some_and(IncidentDef::is_secret);
        let has_rung = |incident: &Incident| {
            let rang = incident.rings.is_some_and(|(from, _)| self.flights.now >= from);
            self.time == Time::Day && rang
        };
        self.incident(id).is_some_and(|incident| !is_secret || has_rung(incident))
    }
}
