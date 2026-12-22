//! What a part remembers between ticks.

use serde::{Deserialize, Serialize};

use crate::units::seconds;

/// Seconds a scanner looks at a bag, twice for long ones.
pub const SCAN_TICKS: u32 = seconds(1) + 4;
pub const SECOND_LOOK_TICKS: u32 = seconds(4);
/// Extra time when the bag has to be opened.
pub const OPENING_TICKS: u32 = seconds(5);
/// A bag that a chute will never take is carried off by hand after this time.
pub const CARRY_OFF_TICKS: u32 = seconds(8);

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct NodeState {
    /// Lane that was used last: way in for merges, way out for splitters.
    #[serde(default, skip_serializing_if = "is_zero")]
    pub turn: u8,
    /// Ticks the bag in the middle has been here.
    #[serde(default, skip_serializing_if = "is_zero_ticks")]
    pub wait: u32,
}

impl NodeState {
    pub fn is_fresh(&self) -> bool {
        *self == Self::default()
    }
}

fn is_zero(value: &u8) -> bool {
    *value == 0
}

fn is_zero_ticks(value: &u32) -> bool {
    *value == 0
}
