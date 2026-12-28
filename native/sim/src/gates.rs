//! Which gate every flight leaves from. A flight keeps the gate it once had, and nobody ever moves one
//! that the player sent somewhere. A new flight goes where a belt from its hall leads already.

use std::cmp::Reverse;
use std::sync::Arc;

use serde::{Deserialize, Serialize};

use crate::command::CommandError;
use crate::content::Opening;
use crate::flight::{Flight, Phase};
use crate::grid::Dir;
use crate::rng::Rng;
use crate::world::World;

/// Who gave a flight its gate.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum Berth {
    /// Nobody: it was never on the board.
    New,
    /// The airport.
    #[default]
    Dealt,
    /// The player.
    Chosen,
}

/// So often one flight that has to move may push the next one on.
const PUSHES: u32 = 2;

impl World {
    pub(crate) fn check_move(&self, flight: u8, stand: u8) -> Result<(), CommandError> {
        let known = (flight as usize) < self.flights.list.len()
            && (stand as usize) < self.content.airport.stands.len();
        if !known {
            return Err(CommandError::NothingThere);
        }
        if !matches!(self.flights.phase(flight), Phase::Off | Phase::Expected) {
            return Err(CommandError::NotNow);
        }
        if self.is_gate_fixed(flight) || self.flights.get(flight).announced > 0 {
            return Err(CommandError::GateFixed);
        }
        if self.content.airport.stands[usize::from(stand)].reclaim
            != self.content.comes_home(flight)
        {
            return Err(CommandError::WrongDoor);
        }
        if !self.is_stand_built(stand) {
            return Err(CommandError::NothingThere);
        }
        if !self.is_reachable(stand) {
            return Err(CommandError::NoGround);
        }
        if self.flights.fits(flight, stand) { Ok(()) } else { Err(CommandError::StandTaken) }
    }

    /// Finds a gate for everybody on the board who has none, or whose gate is taken or closed.
    pub(crate) fn deal_gates(&mut self) {
        // Whoever is new takes no place before it got one.
        let new = self.flights.active().filter(|(_, flight)| flight.berth == Berth::New);
        let new: Vec<u8> = new.map(|(id, _)| id).collect();
        new.iter().for_each(|id| self.flights.get_mut(*id).active = false);
        let old = self.flights.active().map(|(id, _)| id).filter(|id| !self.can_stay(*id));
        let mut lost: Vec<u8> = old.chain(new.iter().copied()).collect();
        // Those with the fewest other choices last: they push nobody out. The player goes first.
        lost.sort_by_key(|id| {
            let flight = self.flights.get(*id);
            (Reverse(flight.berth), flight.open, *id)
        });
        for id in lost {
            let is_new = self.flights.get(id).berth == Berth::New;
            if !is_new && self.can_stay(id) {
                continue;
            }
            self.flights.get_mut(id).active = true;
            if self.is_gate_fixed(id) {
                self.call_off_moves(Some(id));
            }
            match self.gate_for(id) {
                Some(stand) => self.seat(id, stand),
                None if self.make_room(id, PUSHES, false) || self.make_room(id, 0, true) => {}
                None => {
                    new.iter().for_each(|id| self.flights.get_mut(*id).active = true);
                    return self.send_all_home();
                }
            }
        }
    }

    fn seat(&mut self, id: u8, stand: u8) {
        let flight = self.flights.get_mut(id);
        flight.stand = stand;
        flight.berth = flight.berth.max(Berth::Dealt);
    }

    /// Nobody else is there at that time, and the player can get there.
    fn can_stay(&self, id: u8) -> bool {
        let stand = self.flights.get(id).stand;
        self.flights.fits(id, stand)
            && (self.is_offered(id, stand) || self.open_gates(id).is_empty())
    }

    /// Whether a flight may be sent there. The player can reach the gate or has to buy its land anyway,
    /// for the hall of the flight. One with a late call keeps its pier, whoever owns that.
    fn is_offered(&self, id: u8, stand: u8) -> bool {
        let airport = &self.content.airport;
        if airport.stands[usize::from(stand)].reclaim != self.flights.get(id).homeward {
            return false;
        }
        let parcel = |opening: &Opening, dir: Dir| {
            let below = opening.cell.step(dir);
            airport.parcels.iter().position(|parcel| parcel.area.contains(below))
        };
        let gate = &airport.stands[usize::from(stand)];
        let hall = &airport.sources[usize::from(self.flights.get(id).source)];
        if self.flights.get(id).announced > 0 {
            let home = airport.flights[usize::from(id)].stand;
            return self.is_stand_built(stand) && self.content.pier_of(home).contains(&stand);
        }
        let is_with_hall = || parcel(gate, gate.dir.back()) == parcel(hall, hall.dir);
        self.is_reachable(stand) || self.is_stand_built(stand) && is_with_hall()
    }

    /// Gates that suit a flight and where nobody else is at that time, see [`Self::near_home`].
    fn open_gates(&self, id: u8) -> Vec<u8> {
        self.near_home(id).into_iter().filter(|stand| self.flights.fits(id, *stand)).collect()
    }

    /// Gates that suit a flight, the one of the timetable first, then its pier, then the others.
    fn near_home(&self, id: u8) -> Vec<u8> {
        let airport = &self.content.airport;
        let home = airport.flights[usize::from(id)].stand;
        let pier = self.content.pier_of(home);
        let cell = |stand: u8| airport.stands[usize::from(stand)].cell;
        let far = |stand: u8| {
            let (from, to) = (cell(home), cell(stand));
            from.x.abs_diff(to.x) + from.y.abs_diff(to.y)
        };
        let all = 0..airport.stands.len() as u8;
        let mut stands: Vec<u8> = all.filter(|stand| self.is_offered(id, *stand)).collect();
        stands.sort_by_key(|stand| (!pier.contains(stand), far(*stand), *stand));
        stands
    }

    /// The best gate that is free: one of its pier with a belt from the right hall, then the one of
    /// the timetable, then the nearest to that. Another pier is another task, so no belt leads there
    /// unasked. Without a free one the timetable counts, also when its
    /// gate is not bought yet.
    fn gate_for(&self, id: u8) -> Option<u8> {
        let is_late = self.flights.get(id).announced > 0;
        let led = if is_late { Vec::new() } else { self.led_gates(id) };
        let mut open = self.open_gates(id);
        // Animals that have to wait go where the floor is warm.
        if self.waits_with_animals(id) {
            let warm = self.warm_gates();
            if open.iter().any(|gate| warm.contains(gate)) {
                open.retain(|gate| warm.contains(gate));
            }
        }
        let pier = self.content.pier_of(self.content.airport.flights[usize::from(id)].stand);
        let is_led = |stand: &&u8| led.contains(stand) && pier.contains(stand);
        let is_ready = |stand: &&u8| is_late && self.is_reachable(**stand);
        open.iter().find(is_led).or(open.iter().find(is_ready)).or(open.first()).copied().or_else(
            || {
                let home = self.content.airport.flights[usize::from(id)].stand;
                let is_closed = self.flights.fits(id, home) && !self.is_reachable(home);
                is_closed.then_some(home)
            },
        )
    }

    /// Seats `id` where others are and finds them another gate, who may push others on `depth` times.
    /// Flights whose gate the player chose stay out of it unless `any` may move.
    fn make_room(&mut self, id: u8, depth: u32, any: bool) -> bool {
        let before = self.flights.list.clone();
        for stand in self.near_home(id) {
            let in_way = |(other, flight): &(u8, &Flight)| {
                *other != id && flight.stand == stand && !self.flights.fits_beside(id, *other)
            };
            let others: Vec<u8> =
                self.flights.active().filter(in_way).map(|(other, _)| other).collect();
            let must_stay = |other: &u8| {
                self.is_gate_fixed(*other)
                    || (!any && self.flights.get(*other).berth == Berth::Chosen)
            };
            if others.iter().any(must_stay) {
                continue;
            }
            self.seat(id, stand);
            others.iter().for_each(|other| self.flights.get_mut(*other).active = false);
            let all_found = others.iter().all(|other| {
                self.flights.get_mut(*other).active = true;
                if let Some(free) = self.open_gates(*other).first().copied() {
                    self.seat(*other, free);
                    return true;
                }
                depth > 0 && self.make_room(*other, depth - 1, any)
            });
            if all_found {
                return true;
            }
            self.flights.list.clone_from(&before);
        }
        false
    }

    /// The last resort. In the timetable everything fits.
    fn send_all_home(&mut self) {
        let content = Arc::clone(&self.content);
        self.call_off_moves(None);
        for (flight, def) in self.flights.list.iter_mut().zip(&content.airport.flights) {
            flight.stand = def.stand;
            flight.berth =
                if flight.active { Berth::Dealt } else { flight.berth.min(Berth::Dealt) };
        }
    }

    /// Decides in the morning where the flights with a late call leave from. They were on the board
    /// with a stand of their own, so one that suits is always left. The board does not show it
    /// before the call.
    pub(crate) fn draw_gates(&mut self) {
        let mut rng = Rng::stream(self.seed, &[7, u64::from(self.books.day)]);
        let mut late: Vec<u8> = self
            .flights
            .active()
            .filter(|(_, flight)| flight.announced > 0)
            .map(|(id, _)| id)
            .collect();
        self.line_up(&late);
        rng.shuffle(&mut late);
        for id in late {
            let mut free = self.pier_gates(id);
            rng.shuffle(&mut free);
            if let Some(stand) = free.pop() {
                self.flights.get_mut(id).stand = stand;
            }
        }
    }

    /// Forgets where the last draw sent these flights: the same morning draws the same gates.
    fn line_up(&mut self, late: &[u8]) {
        let before = self.flights.list.clone();
        late.iter().for_each(|id| self.flights.get_mut(*id).active = false);
        for id in late {
            self.flights.get_mut(*id).active = true;
            let Some(stand) = self.pier_gates(*id).first().copied() else {
                self.flights.list = before;
                return;
            };
            self.flights.get_mut(*id).stand = stand;
        }
    }

    /// Gates one of which the tower will name for a flight, none once it is known.
    pub fn maybe_gates(&self, id: u8) -> Vec<u8> {
        if self.flights.known_gate(id).is_some() {
            return Vec::new();
        }
        let pier = self.content.pier_of(self.flights.get(id).stand).into_iter();
        pier.filter(|stand| self.is_reachable(*stand)).collect()
    }

    /// Gates of the same pier where the flight could leave from.
    fn pier_gates(&self, id: u8) -> Vec<u8> {
        let pier = self.content.pier_of(self.flights.get(id).stand).into_iter();
        pier.filter(|stand| self.is_reachable(*stand) && self.flights.fits(id, *stand)).collect()
    }

    /// Whether the ground below a stand belongs to the player.
    pub(crate) fn is_reachable(&self, stand: u8) -> bool {
        let opening = &self.content.airport.stands[usize::from(stand)];
        self.is_stand_built(stand) && self.layout.is_ground(opening.cell.step(opening.dir.back()))
    }
}
