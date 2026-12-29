//! What money buys besides belts: building works that stay.
//! Each of them changes what can be built or what the place looks like, never a number alone.

use std::sync::Arc;

use serde::{Deserialize, Serialize};

use crate::command::CommandError;
use crate::content::Content;
use crate::fuse::PATIENCE;
use crate::part::PartKind;
use crate::units::seconds;
use crate::world::{Time, World};

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct WorkDef {
    pub id: String,
    pub cost: u32,
    /// Nobody can pay for it: it is built by itself when so many airlines have been content once.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub given: Option<u32>,
    /// Another one that has to stand first.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub after: Option<String>,
    /// Of all works with the same word here money buys only one. Any other one takes
    /// [`RIVAL_STAMPS`] besides its price.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub choice: Option<String>,
    pub gives: Gives,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "what", rename_all = "snake_case", deny_unknown_fields)]
pub enum Gives {
    /// A second opening for a check-in hall. Its bags come down at both in turn.
    Wing { source: u8, hall: u8 },
    /// A stand no flight has in its timetable. Any flight can be sent there.
    Stand { stand: u8 },
    /// One more of a machine there are only a few of.
    Machine { part: PartKind },
    /// More power for the whole building.
    Power { power: u32 },
    /// The fuse holds too much for this many seconds longer.
    Batteries { seconds: u32 },
    /// The road through the hall goes below the floor: belts may cross it.
    Bridge { tunnel: u8 },
    /// The pipes over a piece of the hall get a house of their own: tall machines fit in below.
    Headroom { low: u8 },
    /// The tower knows the gates this many seconds sooner.
    Radar { seconds: u32 },
    /// Bags of connecting passengers are on the hatch this many seconds sooner.
    Crew { seconds: u32 },
    /// Readers give late bags the tag of the next plane of their airline.
    Rebooking,
    /// Only to be looked at.
    Look,
    /// Colours of the house. Each is paid once, afterwards they can be changed any night.
    Livery { livery: u8 },
}

impl Gives {
    /// Kinds of parts that can be built because of it. A cart needs both ends.
    pub(crate) fn parts(self) -> impl Iterator<Item = PartKind> {
        let part = if let Gives::Machine { part } = self { Some(part) } else { None };
        let other = part.filter(|part| *part == PartKind::CartStart).map(|_| PartKind::CartEnd);
        part.into_iter().chain(other)
    }
}

/// Stamps for a work whose site is taken: the airlines put in a good word.
pub const RIVAL_STAMPS: u32 = 2;

impl Content {
    pub fn work(&self, id: &str) -> Option<&WorkDef> {
        self.airport.works.iter().find(|work| work.id == id)
    }

    pub(crate) fn check_works(&self, problems: &mut Vec<String>) {
        let airport = &self.airport;
        for (index, work) in airport.works.iter().enumerate() {
            let id = &work.id;
            let is_rival = |other: &WorkDef| other.id != *id && other.choice == work.choice;
            if work.choice.is_some() && !airport.works.iter().any(is_rival) {
                problems.push(format!("work {id} is a choice without another one"));
            }
            if airport.works[..index].iter().any(|other| other.id == *id) {
                problems.push(format!("work {id} is there twice"));
            }
            let is_known = |name: &String| airport.works[..index].iter().any(|o| o.id == *name);
            if work.after.as_ref().is_some_and(|after| !is_known(after)) {
                problems.push(format!("work {id} waits for one that comes later"));
            }
            let fits = match work.gives {
                Gives::Wing { source, hall } => {
                    let is_hall = |id: u8| airport.sources.get(usize::from(id)).is_some();
                    let used = airport.flights.iter().any(|flight| flight.source == source);
                    is_hall(source) && is_hall(hall) && source != hall && !used
                }
                Gives::Stand { stand } => {
                    let mut others =
                        airport.contracts.iter().filter(|c| c.needs.as_ref() != Some(id));
                    let stands = |code: &String| airport.flights.iter().find(|f| f.code == *code);
                    let used = others.any(|contract| {
                        contract.flights.iter().filter_map(stands).any(|f| f.stand == stand)
                    });
                    usize::from(stand) < airport.stands.len() && !used
                }
                Gives::Machine { part } => airport.most.contains_key(&part),
                Gives::Bridge { tunnel } => usize::from(tunnel) < airport.tunnels.len(),
                Gives::Headroom { low } => usize::from(low) < airport.low.len(),
                Gives::Batteries { .. } => airport.power.is_some(),
                _ => true,
            };
            if !fits {
                problems.push(format!("work {id} gives something that is not there"));
            }
        }
        let named = airport.contracts.iter().filter_map(|contract| contract.needs.as_ref());
        for id in named.chain(&airport.head_start) {
            if self.work(id).is_none() {
                problems.push(format!("work {id} does not exist"));
            }
        }
    }
}

impl World {
    pub fn has_work(&self, id: &str) -> bool {
        self.books.works.iter().any(|built| built == id)
    }

    /// What was built instead of `id`, where only one of several can be had.
    pub fn chosen_instead(&self, id: &str) -> Option<&WorkDef> {
        let choice = self.content.work(id)?.choice.as_ref()?;
        let mut works = self.content.airport.works.iter();
        works.find(|work| {
            work.id != id && work.choice.as_ref() == Some(choice) && self.has_work(&work.id)
        })
    }

    /// Stamps that a work takes besides its price.
    pub fn stamps_for(&self, id: &str) -> u32 {
        let is_taken = !self.has_work(id) && self.chosen_instead(id).is_some();
        if is_taken { RIVAL_STAMPS } else { 0 }
    }

    fn built(&self) -> impl Iterator<Item = Gives> {
        let works = self.content.airport.works.iter();
        works.filter(|work| self.has_work(&work.id)).map(|work| work.gives)
    }

    pub(crate) fn check_parcel(&self, parcel: usize) -> Result<(), CommandError> {
        let info = self.content.airport.parcels.get(parcel).ok_or(CommandError::NothingThere)?;
        if self.layout.owns_parcel(parcel) {
            return Err(CommandError::NothingThere);
        }
        if info.cost > self.books.money { Err(CommandError::TooExpensive) } else { Ok(()) }
    }

    pub(crate) fn check_work(&self, id: &str) -> Result<(), CommandError> {
        let work = self.content.work(id).ok_or(CommandError::NothingThere)?;
        if self.has_work(id) {
            return Err(CommandError::NothingThere);
        }
        if self.time != Time::Night || !self.are_works_open() {
            return Err(CommandError::NotNow);
        }
        if work.given.is_some() || work.after.as_ref().is_some_and(|after| !self.has_work(after)) {
            return Err(CommandError::NotOffered);
        }
        if self.stamps_for(id) > self.books.stamps {
            return Err(CommandError::Chosen);
        }
        if work.cost > self.books.money { Err(CommandError::TooExpensive) } else { Ok(()) }
    }

    /// Whether anybody builds here yet: a calendar says from which evening on.
    pub fn are_works_open(&self) -> bool {
        let diary = self.books.diary.as_ref();
        let evening = diary.map(|diary| diary.played.len() + 1);
        let from = self.base.calendar.as_ref().map_or(0, |calendar| calendar.works);
        evening.is_none_or(|evening| evening >= from)
    }

    /// The evening on which the town comes with its plans: one of those that rule each other out is to be
    /// chosen, and saved for.
    pub fn is_works_evening(&self) -> bool {
        let Some((calendar, diary)) = self.base.calendar.as_ref().zip(self.books.diary.as_ref())
        else {
            return false;
        };
        let mut works = self.content.airport.works.iter().filter(|work| work.choice.is_some());
        calendar.works == diary.played.len() + 1
            && self.time == Time::Night
            && self.books.saving.is_none()
            && works.clone().next().is_some()
            && works.all(|work| !self.has_work(&work.id))
    }

    pub(crate) fn check_saving(&self, id: Option<&str>) -> Result<(), CommandError> {
        let Some(id) = id else { return Ok(()) };
        let work = self.content.work(id).ok_or(CommandError::NothingThere)?;
        if self.has_work(id) || work.given.is_some() {
            return Err(CommandError::NothingThere);
        }
        if self.are_works_open() { Ok(()) } else { Err(CommandError::NotNow) }
    }

    pub(crate) fn check_paint(&self, livery: u8) -> Result<(), CommandError> {
        if self.time != Time::Night {
            return Err(CommandError::NotNow);
        }
        let is_paid = |gives| matches!(gives, Gives::Livery { livery: own } if own + 1 == livery);
        let is_open = livery == 0 || self.built().any(is_paid);
        if is_open { Ok(()) } else { Err(CommandError::NotOffered) }
    }

    pub(crate) fn build_work(&mut self, id: &str) {
        let Some((cost, gives)) = self.content.work(id).map(|work| (work.cost, work.gives)) else {
            return;
        };
        self.books.money -= cost;
        self.books.stamps -= self.stamps_for(id);
        self.finish_work(id, gives);
    }

    /// What people build who are content.
    pub(crate) fn take_gifts(&mut self) {
        let content = Arc::clone(&self.content);
        let counted = self.books.counted(&self.base);
        for work in &content.airport.works {
            let is_due = work.given.is_some_and(|count| counted >= count as usize);
            if is_due && !self.has_work(&work.id) {
                self.finish_work(&work.id, work.gives);
            }
        }
    }

    pub(crate) fn finish_work(&mut self, id: &str, gives: Gives) {
        self.books.works.push(id.to_owned());
        self.books.saving.take_if(|saving| saving == id);
        self.books.call_airlines(&self.content, id);
        match gives {
            Gives::Machine { .. } => self.books.parts.extend(gives.parts()),
            Gives::Livery { livery } => self.books.livery = livery + 1,
            // Tomorrow's bags come from two openings, or sooner.
            Gives::Wing { .. } | Gives::Crew { .. } | Gives::Radar { .. } => self.schedule_all(),
            Gives::Bridge { tunnel } => {
                self.layout.cover_tunnel(&self.content.airport, usize::from(tunnel));
            }
            Gives::Headroom { low } => {
                self.layout.raise_ceiling(&self.content.airport, usize::from(low));
            }
            Gives::Stand { .. }
            | Gives::Power { .. }
            | Gives::Batteries { .. }
            | Gives::Rebooking
            | Gives::Look => {}
        }
    }

    /// How many parts of a kind the airport may have, `None` for as many as fit.
    pub fn most(&self, kind: PartKind) -> Option<u32> {
        let most = *self.content.airport.most.get(&kind)?;
        let bought = self.built().filter(|gives| *gives == Gives::Machine { part: kind }).count();
        Some(most + bought as u32)
    }

    /// Machines that came as a building work. Setting them up costs nothing more.
    fn paid(&self, kind: PartKind) -> usize {
        let is_same = |part: PartKind| {
            part == kind || (part == PartKind::CartStart && kind == PartKind::CartEnd)
        };
        self.built()
            .filter(|gives| matches!(gives, Gives::Machine { part } if is_same(*part)))
            .count()
    }

    /// What `count` parts of a kind cost together, the paid ones for nothing.
    pub(crate) fn worth(&self, kind: PartKind, count: usize) -> i64 {
        let priced = count.saturating_sub(self.paid(kind));
        i64::from(self.content.part(kind).cost) * priced as i64
    }

    /// What the next part of a kind costs.
    pub fn price_of(&self, kind: PartKind) -> u32 {
        let count = self.layout.count(kind) as usize;
        (self.worth(kind, count + 1) - self.worth(kind, count)) as u32
    }

    /// What the building can give, `None` where that does not matter.
    pub fn power_limit(&self) -> Option<u32> {
        let extra = |gives| if let Gives::Power { power } = gives { power } else { 0 };
        let airport = &self.content.airport;
        let whole = airport.power?;
        let first = airport.first_power.unwrap_or(whole).min(whole);
        let signed = (self.books.signed.len() as u32).saturating_sub(1).min(airport.goal - 1);
        let grown = first + (whole - first) * signed / (airport.goal - 1).max(1);
        Some(grown + self.built().map(extra).sum::<u32>())
    }

    /// Seconds for which the fuse holds twice of what it is made for.
    pub fn fuse_patience(&self) -> u32 {
        let longer = |gives| if let Gives::Batteries { seconds } = gives { seconds } else { 0 };
        PATIENCE + self.built().map(longer).sum::<u32>()
    }

    /// Whether late bags get another plane.
    pub fn rebooks(&self) -> bool {
        self.built().any(|gives| gives == Gives::Rebooking)
    }

    /// Whether the road through the hall runs below the floor.
    pub fn is_tunnel_covered(&self, tunnel: u8) -> bool {
        self.built().any(|gives| gives == Gives::Bridge { tunnel })
    }

    /// Whether the pipes over this piece of the hall are gone.
    pub fn is_ceiling_raised(&self, low: u8) -> bool {
        self.built().any(|gives| gives == Gives::Headroom { low })
    }

    /// Roads that go below the floor and pipes that are gone, for a layout that was just made.
    pub(crate) fn alter_building(&mut self) {
        for gives in self.built().collect::<Vec<_>>() {
            match gives {
                Gives::Bridge { tunnel } => {
                    self.layout.cover_tunnel(&self.content.airport, usize::from(tunnel));
                }
                Gives::Headroom { low } => {
                    self.layout.raise_ceiling(&self.content.airport, usize::from(low));
                }
                _ => {}
            }
        }
    }

    /// Whether a stand has its bridge already.
    pub fn is_stand_built(&self, stand: u8) -> bool {
        self.is_built(Gives::Stand { stand })
    }

    fn is_built(&self, gives: Gives) -> bool {
        let works = &self.content.airport.works;
        works.iter().all(|work| work.gives != gives || self.has_work(&work.id))
    }

    /// Changes the day of a flight by what was built.
    pub(crate) fn help_flight(&mut self, id: u8) {
        let hatches: Vec<bool> =
            self.content.airport.sources.iter().map(|opening| opening.hatch).collect();
        for gives in self.built().collect::<Vec<_>>() {
            let flight = self.flights.get_mut(id);
            match gives {
                Gives::Wing { source, hall } => {
                    let mine = flight.arrivals.iter_mut().filter(|bag| bag.source == hall);
                    mine.skip(1).step_by(2).for_each(|bag| bag.source = source);
                }
                // At 0 nobody has to be told.
                Gives::Radar { seconds: sooner } if flight.announced > 0 => {
                    flight.announced = flight.announced.saturating_sub(seconds(sooner)).max(1);
                }
                Gives::Crew { seconds: sooner } => {
                    let bags = flight.arrivals.iter_mut();
                    bags.filter(|bag| hatches[usize::from(bag.source)])
                        .for_each(|bag| bag.tick = bag.tick.saturating_sub(seconds(sooner)));
                    flight.arrivals.sort_by_key(|bag| bag.tick);
                }
                _ => {}
            }
        }
    }
}
