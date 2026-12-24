//! Medals for a day, and the star of an airport.

use crate::books::Books;
use crate::content::{Content, Medals};

impl Books {
    /// Whether the great contract was on target once: the one that needs something built for it.
    pub fn has_star(&self, content: &Content) -> bool {
        let mut great = content.airport.contracts.iter().filter(|c| c.needs.is_some());
        great.any(|contract| self.has_fulfilled(&contract.id))
    }
}

/// `is_working` is false on a day when many bags stayed below: saving power is no merit then.
pub fn medals(
    limits: &Medals,
    on_time: u32,
    compact: u32,
    energy: u32,
    is_working: bool,
) -> [u8; 3] {
    let rising = |value: u32, steps: [u32; 3]| steps.iter().filter(|step| value >= **step).count();
    let falling = |value: u32, steps: [u32; 3]| steps.iter().filter(|step| value <= **step).count();
    [
        rising(on_time, limits.on_time) as u8,
        rising(compact, limits.compact) as u8,
        if is_working { falling(energy, limits.energy) as u8 } else { 0 },
    ]
}
