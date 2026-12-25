//! The bag with the ribbon: one at a time, and it looks like no other.

use sim::bag::{Bag, BagKind};

use crate::geometry::Point;

/// The one bag somebody asks for, where it is now.
#[derive(Clone, Copy, Debug)]
pub struct Ribbon {
    pub kind: BagKind,
    pub flight: u8,
    pub at: [f32; 3],
    /// Unit vector along the bag.
    pub dir: [f32; 3],
}

impl Ribbon {
    pub(super) fn of(bag: &Bag, at: Point, dir: Point) -> Self {
        let list = |point: Point| [point.x, point.y, point.z];
        Self { kind: bag.kind, flight: bag.flight, at: list(at), dir: list(dir) }
    }
}
