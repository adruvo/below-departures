//! What an incident does to the timetable of one flight: when its bags come, how many there are, when its
//! door opens and at which gate.

use crate::bag::BagKind;
use crate::flight::{Arrival, FLAGGED_PERCENT, Flight};
use crate::incident::effect::{CROWD_TICKS, Effect, RUSH_TICKS};
use crate::rng::Rng;
use crate::units::seconds;

impl Effect {
    /// Changes the day of a flight. `rng` belongs to this flight, day and effect.
    pub(super) fn change(&self, id: u8, flight: &mut Flight, security: bool, rng: &mut Rng) {
        match *self {
            Effect::Later { flight: None, from, delay } if flight.open >= from => {
                flight.open += delay;
                flight.close += delay;
                if flight.announced > 0 {
                    flight.announced += delay;
                }
                flight.land_later(delay);
            }
            // Its door may be open already.
            Effect::Later { flight: Some(late), from, delay } if late == id => {
                flight.close += delay;
                if flight.open >= from {
                    flight.open += delay;
                    flight.land_later(delay);
                }
                if flight.announced > from {
                    flight.announced += delay;
                }
            }
            Effect::OtherGate { flight: moved, to, .. } if moved == id => flight.stand = to,
            Effect::CloseDesks { hall, from, until } if hall == flight.source => {
                let waiting = flight
                    .arrivals
                    .iter_mut()
                    .filter(|bag| bag.source == hall && (from..until).contains(&bag.tick));
                for (bag, tick) in waiting.zip((until..).step_by(RUSH_TICKS as usize)) {
                    bag.tick = tick;
                }
                flight.arrivals.sort_by_key(|bag| bag.tick);
            }
            Effect::Crowd { flight: theirs, at, bags } if theirs == id => {
                let ticks = (at..).step_by(CROWD_TICKS as usize).take(bags as usize);
                flight.arrivals.extend(ticks.map(|tick| Arrival {
                    tick,
                    kind: BagKind::Duffel,
                    priority: false,
                    flagged: security && rng.percent(FLAGGED_PERCENT),
                    team: true,
                    marked: false,
                    source: flight.source,
                }));
                flight.arrivals.sort_by_key(|bag| bag.tick);
            }
            Effect::Fewer { flight: theirs, from, bags } if theirs == id => {
                let first = flight.arrivals.partition_point(|bag| bag.tick < from);
                let left = flight.arrivals.len().saturating_sub(bags as usize).max(first);
                flight.arrivals.truncate(left);
            }
            Effect::Sooner { flight: theirs, from, by } if theirs == id => {
                let mut free = from;
                for bag in flight.arrivals.iter_mut().filter(|bag| bag.tick >= from) {
                    bag.tick = (bag.tick.saturating_sub(by)).max(free);
                    free = bag.tick + RUSH_TICKS;
                }
            }
            Effect::Bring { flight: theirs, bag, later } if theirs == id => {
                let last = flight.arrivals.last().map_or(0, |last| last.tick);
                let behind = later.map_or(CROWD_TICKS, seconds);
                flight.arrivals.push(Arrival {
                    tick: last + behind,
                    kind: bag,
                    priority: false,
                    flagged: false,
                    team: false,
                    marked: true,
                    source: flight.source,
                });
            }
            _ => {}
        }
    }
}
