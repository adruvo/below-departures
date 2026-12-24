//! What goes wrong at this very moment, for the boards and the note in the corner: queues with what
//! holds them up, and bags that cannot get to their plane any more. Only looks, changes nothing
//! but what the world knows about its plan.

use super::{Damage, Wait};
use crate::bag::Screening;
use crate::geometry::{Spot, middle};
use crate::jam::FEW;
use crate::units::{SPEED_FAST, TILE};
use crate::world::World;

/// A gate takes bags that stand this close to it.
const NEARBY: i32 = TILE * 3 / 2;

impl World {
    /// Every queue with its reason, the longest first. Queues with the same reason are one.
    pub fn holdups_now(&mut self) -> Vec<Damage> {
        self.know();
        let now = self.flights.now;
        let mut all: Vec<Damage> = Vec::new();
        for (first, bags) in self.queues_by_front() {
            let line = self.network.line(first);
            let Some(head) = line.head().map(|head| head.bag) else { continue };
            let ticks = line.stuck;
            let since = now.saturating_sub(ticks);
            let spot = self.blame(first);
            let wait = Wait { spot, since, until: now, ticks, upstairs: false };
            let why = self.by_wait(self.bags.get(head), wait);
            let same = all
                .iter_mut()
                .find(|known| (known.why.cause, known.why.place) == (why.cause, why.place));
            match same {
                Some(known) => {
                    known.bags += bags as u32;
                    known.why.since = known.why.since.min(why.since);
                }
                None => all.push(Damage { why, bags: bags as u32, cost: 0 }),
            }
        }
        all.retain(|damage| damage.bags >= FEW as u32);
        all.sort_by_key(|damage| (std::cmp::Reverse(damage.bags), damage.why.place));
        all
    }

    /// Bags below, by flight, that are too far away from their gate for the time that is left. The
    /// late view paints the same ones. Those a scanner holds back are not on their way.
    pub fn doomed(&self) -> Vec<u32> {
        let mut doomed = vec![0; self.flights.list.len()];
        for (id, cell) in self.places() {
            let bag = self.bags.get(id);
            if bag.screening == Screening::Suspicious {
                continue;
            }
            let way = self.ticks_to_gate(bag.flight, middle(cell));
            if self.flights.is_lost_cause(bag.flight, way) {
                doomed[usize::from(bag.flight)] += 1;
            }
        }
        doomed
    }

    /// The least time a bag needs from here to its gate: on fast belts, without a detour. Nobody can
    /// say that of a gate that is not on the board yet.
    pub fn ticks_to_gate(&self, flight: u8, at: Spot) -> u32 {
        let Some(stand) = self.flights.known_gate(flight) else { return 0 };
        let gate = middle(self.content.airport.stands[usize::from(stand)].cell);
        let way = (at.x - gate.x).abs() + (at.z - gate.z).abs();
        ((way - NEARBY).max(0) / SPEED_FAST) as u32
    }
}
