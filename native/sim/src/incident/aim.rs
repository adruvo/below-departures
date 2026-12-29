//! Whom an effect hits. Everybody it could hit has to have a chance afterwards: a bag that checks in too
//! late for any machine is no riddle.

use crate::content::{Content, FlightDef};
use crate::flight::{GROUND_TICKS, Phase};
use crate::incident::effect::{CROWD_TICKS, Effect, EffectDef, RUSH_TICKS};
use crate::rng::Rng;
use crate::units::seconds;
use crate::world::World;

/// What has to be left until the door closes after all of a rush is checked in.
const FAIR_TICKS: u32 = seconds(25);

impl World {
    /// `at` is the tick of the day, or `None` the night before. `None` comes back when there is nobody.
    pub(super) fn aim(
        &self,
        wanted: &EffectDef,
        at: Option<u32>,
        rng: &mut Rng,
    ) -> Option<Vec<Effect>> {
        let mut found: Vec<Effect> = match wanted {
            EffectDef::Later { seconds: delay, flight: Some(flight) } => {
                return self.hold(*flight, at.unwrap_or(0), seconds(*delay));
            }
            EffectDef::Later { seconds: delay, flight: None } => {
                let from = at.or_else(|| Some(self.middle()?.saturating_sub(GROUND_TICKS)))?;
                vec![Effect::Later { flight: None, from, delay: seconds(*delay) }]
            }
            EffectDef::StopBelt { seconds: length, cell } => {
                if cell.is_some_and(|cell| self.line_at(cell).is_none()) {
                    return None;
                }
                let at = at.or_else(|| self.middle())?;
                vec![Effect::StopBelt { cell: *cell, at, until: at + seconds(*length) }]
            }
            EffectDef::OtherGate { flight, stand } => {
                let is_wanted = |effect: &Effect| {
                    let Effect::OtherGate { flight: moved, to, .. } = effect else { return false };
                    flight.is_none_or(|flight| flight == *moved)
                        && stand.is_none_or(|stand| stand == *to)
                };
                self.gate_changes(at.is_some()).into_iter().filter(is_wanted).collect()
            }
            EffectDef::CloseDesks { seconds: length, hall } => {
                self.closed_desks(at, seconds(*length), *hall)
            }
            EffectDef::Crowd { bags, share, flight } => self.crowds(at, *bags, *share, *flight),
            EffectDef::Fewer { bags, flight } => self.waiting(at, *flight, |flight, from, left| {
                (left >= *bags).then_some(Effect::Fewer { flight, from, bags: *bags })
            }),
            EffectDef::Sooner { seconds: by, flight } => {
                self.waiting(at, *flight, |flight, from, _| {
                    Some(Effect::Sooner { flight, from, by: seconds(*by) })
                })
            }
            EffectDef::Carry { bags, seconds: length, cell } => {
                let (cell, until) = ((*cell)?, at? + seconds(*length));
                let armful = self.armful(cell, *bags as usize, until)?;
                let most = armful.bags.len() as u32;
                let flight = armful.flight;
                vec![Effect::Carry { flight, cell, until, most, bags: Vec::new() }]
            }
            EffectDef::Rush { seconds: length, cell } => {
                let cell = (*cell)?;
                self.line_at(cell)?;
                vec![Effect::Rush { cell, until: at? + seconds(*length) }]
            }
            EffectDef::Sit { seconds: length, cell } => {
                let cell = (*cell)?;
                self.line_at(cell)?;
                vec![Effect::Sit { cell, until: at? + seconds(*length) }]
            }
            EffectDef::CloseRoad { road, from, until } => {
                let (from, until) = (seconds(*from), seconds(*until));
                let is_there = usize::from(*road) < self.content.airport.tunnels.len();
                let is_ahead = until > at.unwrap_or(0);
                let effect = Effect::CloseRoad { road: *road, from, until };
                (is_there && is_ahead).then_some(effect).into_iter().collect()
            }
            EffectDef::Spare { seconds: length, cell } => {
                let cell = (*cell)?;
                self.line_at(cell)?;
                vec![Effect::Spare { cell, until: at? + seconds(*length) }]
            }
            EffectDef::Power { seconds: length, percent } => {
                self.power_limit()?;
                vec![Effect::Power { percent: *percent, until: at? + seconds(*length) }]
            }
            EffectDef::Bring { flight, bag, later } => {
                let effect = Effect::Bring { flight: *flight, bag: *bag, later: *later };
                self.flights.get(*flight).active.then_some(effect).into_iter().collect()
            }
            EffectDef::Money { .. } | EffectDef::Stamps { .. } | EffectDef::Flag { .. } => {
                wanted.at_once().into_iter().collect()
            }
        };
        rng.shuffle(&mut found);
        found.pop().map(|effect| vec![effect])
    }

    /// When the flight in the middle of the day opens.
    fn middle(&self) -> Option<u32> {
        let mut opens: Vec<u32> = self.flights.active().map(|(_, flight)| flight.open).collect();
        opens.sort_unstable();
        opens.get(opens.len() / 2).copied()
    }

    /// One flight and everybody behind it at the gate for whom there is no room any more.
    fn hold(&self, id: u8, from: u32, delay: u32) -> Option<Vec<Effect>> {
        let (_, first) = self.flights.active().find(|(other, _)| *other == id)?;
        if first.close <= from {
            return None;
        }
        let same = |flight: &crate::flight::Flight| flight.stand == first.stand;
        let mut behind: Vec<_> = self.flights.active().collect();
        behind.retain(|(_, flight)| same(flight) && flight.open >= first.close);
        behind.sort_by_key(|(_, flight)| flight.open);
        let mut held = vec![Effect::Later { flight: Some(id), from, delay }];
        let mut free = first.close + delay;
        for (id, flight) in behind {
            if flight.open >= free {
                break;
            }
            let delay = free - flight.open;
            free = flight.close + delay;
            held.push(Effect::Later { flight: Some(id), from, delay });
        }
        Some(held)
    }

    /// Every flight with every stand it could go to: one the player can reach, where no other
    /// flight of the day is in the way. If a contract signed later tonight brings one, the change
    /// is called off, see [`World::deal_gates`].
    fn gate_changes(&self, is_day: bool) -> Vec<Effect> {
        let is_free = |id: u8, stand: u8| self.is_reachable(stand) && self.flights.fits(id, stand);
        self.flights
            .active()
            .filter(|(id, flight)| {
                let is_there = is_day && self.flights.phase(*id) != Phase::Expected;
                flight.announced == 0 && !is_there
            })
            .flat_map(|(id, flight)| {
                let pier = self.content.pier_of(flight.stand).into_iter();
                let others = pier.filter(move |stand| *stand != flight.stand);
                others.map(move |stand| (id, flight.stand, stand))
            })
            .filter(|(id, _, stand)| is_free(*id, *stand))
            .map(|(flight, from, to)| Effect::OtherGate { flight, from, to })
            .collect()
    }

    /// Flights of which somebody has not checked in yet, with how many.
    fn waiting(
        &self,
        at: Option<u32>,
        wanted: Option<u8>,
        make: impl Fn(u8, u32, u32) -> Option<Effect>,
    ) -> Vec<Effect> {
        let from = at.unwrap_or(0);
        let flights = self.flights.checked_in_here();
        let flights = flights.filter(|(id, _)| wanted.is_none_or(|wanted| wanted == *id));
        flights
            .filter_map(|(id, flight)| {
                let left = flight.arrivals.iter().filter(|bag| bag.tick >= from).count() as u32;
                if left == 0 { None } else { make(id, from, left) }
            })
            .collect()
    }

    fn closed_desks(&self, at: Option<u32>, length: u32, hall: Option<u8>) -> Vec<Effect> {
        let defs = &self.content.airport.flights;
        let starts = self.flights.checked_in_here().flat_map(|(id, flight)| {
            let (first, last) = desk_ticks(&defs[usize::from(id)]);
            let starts = match at {
                Some(now) => vec![now],
                None => (0..4).map(|part| first + (last - first) * part / 6).collect(),
            };
            starts.into_iter().map(|from| (flight.source, from))
        });
        starts
            .filter(|(source, _)| hall.is_none_or(|hall| hall == *source))
            .filter(|(hall, from)| is_fair_strike(&self.content, *hall, *from, from + length))
            .map(|(hall, from)| Effect::CloseDesks { hall, from, until: from + length })
            .collect()
    }

    fn crowds(
        &self,
        at: Option<u32>,
        least: u32,
        share: Option<u32>,
        wanted: Option<u8>,
    ) -> Vec<Effect> {
        let flights = self.flights.checked_in_here();
        let flights = flights.filter(|(id, _)| wanted.is_none_or(|wanted| wanted == *id));
        flights
            .filter_map(|(id, flight)| {
                let def = &self.content.airport.flights[usize::from(id)];
                let (first, last) = desk_ticks(def);
                let bags = share.map_or(least, |share| least.max(def.bags / share));
                let at = at.unwrap_or(first + (last - first) / 2);
                let is_fair = at + bags * CROWD_TICKS + FAIR_TICKS <= flight.close;
                is_fair.then_some(Effect::Crowd { flight: id, at, bags })
            })
            .collect()
    }
}

fn desk_ticks(def: &FlightDef) -> (u32, u32) {
    (seconds(def.checkin.0), seconds(def.checkin.1))
}

/// Every flight of the hall, signed or not, gets its bags in time after the desks open again.
fn is_fair_strike(content: &Content, hall: u8, from: u32, until: u32) -> bool {
    content.airport.flights.iter().filter(|def| def.source == hall).all(|def| {
        let (first, last) = desk_ticks(def);
        let is_hit = first < until && from < last;
        // Bags do not come evenly, there may be some more than the average.
        let waiting = def.bags * (until - from) * 13 / 10 / (last - first);
        !is_hit || until + waiting * RUSH_TICKS + FAIR_TICKS <= seconds(def.close)
    })
}
