//! What travels in crates and does not like to stand in the cold.

use crate::bag::{Harm, Nature};
use crate::event::{Event, Loss, Motion, MotionKind};
use crate::heat::SAMPLE_TICKS;
use crate::node::PATIENCE_TICKS;
use crate::world::World;

impl World {
    /// Animals that stand where the floor is cold lose their patience. Every line is looked at
    /// once in [`SAMPLE_TICKS`], like for the heat map.
    pub(crate) fn watch_animals(&mut self) {
        let first = self.clock as usize % SAMPLE_TICKS;
        for id in self.network.order.iter().skip(first).step_by(SAMPLE_TICKS) {
            let line = self.network.line(*id);
            if line.animals == 0 {
                continue;
            }
            for (item, front) in line.fronts().take(line.standing) {
                let cell = line.lane_at(front - 1).cell;
                if item.nature != Nature::Alive || self.layout.is_warm(cell) {
                    continue;
                }
                let bag = self.bags.get_mut(item.bag);
                bag.cold += SAMPLE_TICKS as u32;
                if bag.cold >= PATIENCE_TICKS && bag.harm.is_none() {
                    let at = self.flights.now;
                    bag.harm = Some(Harm { reason: Loss::Upset, cell, at });
                    let (flight, reason) = (bag.flight, Loss::Upset);
                    self.events.push(Event::Harmed { flight, reason, cell });
                    self.motions.push(Motion { cell, what: MotionKind::Harmed });
                }
            }
        }
    }
}
