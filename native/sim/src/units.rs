//! Fixed-point units. One tile is [`TILE`] length units, one second is [`TICKS_PER_SECOND`] ticks.

/// Length of one tile. Divisible by every speed step used below.
pub const TILE: i32 = 1200;
pub const HALF: i32 = TILE / 2;
pub const TICKS_PER_SECOND: u32 = 20;

/// Belt speeds in units per tick: 2, 3.5 and 5.3 tiles per second.
pub const SPEED_BELT: i32 = 120;
pub const SPEED_FAST: i32 = 210;
pub const SPEED_EXPRESS: i32 = 320;
/// Sorter trays: 6.7 tiles per second, so a tray enters a new tile every third tick.
pub const SPEED_TRAY: i32 = 400;

/// The longest bag that may exist, spacing included. Bounds every look back along a line.
pub const LONGEST_BAG: i32 = 2 * TILE;
/// Arc through a quarter turn: pi / 4 of a tile, rounded to a whole number once.
pub const CURVE: i32 = 942;

pub const fn seconds(count: u32) -> u32 {
    count * TICKS_PER_SECOND
}
