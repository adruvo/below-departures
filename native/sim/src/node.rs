//! What a part remembers between ticks.

use serde::{Deserialize, Serialize};

use crate::units::seconds;

/// A scanner looks at a bag for this long, twice for long ones.
pub const SCAN_TICKS: u32 = 10;
pub const SECOND_LOOK_TICKS: u32 = seconds(4);
/// A lift takes a bag to the other floor in this time.
pub const LIFT_TICKS: u32 = 24;
/// Extra time when the bag has to be opened.
pub const OPENING_TICKS: u32 = seconds(5);
/// A bag that a chute will never take is carried off by hand after this time.
pub const CARRY_OFF_TICKS: u32 = seconds(8);

/// An animal stands this long in the cold before it has enough, all stops together.
pub const PATIENCE_TICKS: u32 = seconds(15);
/// An arm may push a soft box this often. The next push goes through the cardboard.
pub const SOFT_PUSHES: u8 = 1;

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
