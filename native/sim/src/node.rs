//! What a part remembers between ticks.

use serde::{Deserialize, Serialize};

use crate::bag::BagId;
use crate::units::seconds;

/// A scanner looks at a bag for this long, twice for long ones.
pub const SCAN_TICKS: u32 = 10;
pub const SECOND_LOOK_TICKS: u32 = seconds(4);
/// A lift takes a bag to the other floor in this time.
pub const LIFT_TICKS: u32 = 24;
/// Around once, and cut.
pub const WRAP_TICKS: u32 = seconds(2);
/// Extra time when the bag has to be opened.
pub const OPENING_TICKS: u32 = seconds(5);
/// A bag that a chute will never take is carried off by hand after this time.
pub const CARRY_OFF_TICKS: u32 = seconds(8);

/// An animal stands this long in the cold before it has enough, all stops together.
pub const PATIENCE_TICKS: u32 = seconds(15);
/// An arm may push a soft box this often. The next push goes through the cardboard.
pub const SOFT_PUSHES: u8 = 1;

/// Bags a tower has room for.
pub const TOWER_BAGS: usize = 100;
/// The crane takes a bag in this time, and hands one out in the same time.
pub const TOWER_TICKS: u32 = 4;
/// Bags on an express cart.
pub const CART_BAGS: usize = 10;
/// A cart that has a bag waits this long for more.
pub const CART_WAIT_TICKS: u32 = seconds(2);
/// The next cart is at the platform half a second after one left.
pub const CART_GAP_TICKS: u32 = 10;
/// Bags in one box, how long an open one waits for the next bag, and how long it takes to close.
pub const BOX_BAGS: usize = 12;
pub const BOX_WAIT_TICKS: u32 = seconds(6);
pub const BOX_TICKS: u32 = 10;
/// Bags on the platform of a goods lift, how long it waits for more and how long it travels.
pub const GOODS_BAGS: usize = 4;
pub const GOODS_WAIT_TICKS: u32 = 16;
pub const GOODS_TICKS: u32 = 30;

/// A way that stood this much longer than it moved is full, see [`NodeState::sees_jam`]. The sign forgets
/// it as fast as it learned it.
pub const FULL_TICKS: u32 = seconds(1);
pub const FULLEST_TICKS: u32 = seconds(2);

/// A bag inside a machine, and its place there.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Stowed {
    pub slot: u8,
    pub bag: BagId,
}

/// A cart under way.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Cart {
    /// Ticks since it left.
    pub gone: u32,
    pub load: Vec<Stowed>,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct NodeState {
    /// Lane that was used last: way in for merges, way out for splitters. Hold bars: 1 while open.
    /// Box machines: 1 when somebody of another flight waits.
    #[serde(default, skip_serializing_if = "is_zero")]
    pub turn: u8,
    /// Ticks the bag in the middle has been here. Signs that wait for a full way ahead: how much longer
    /// it stood than it moved of late.
    #[serde(default, skip_serializing_if = "is_zero_ticks")]
    pub wait: u32,
    /// Goods lifts: ticks since the platform left, 0 while it is at home. Carts: ticks until the
    /// next one is there. Towers: ticks until the crane can hand out the next bag. Hold bars: bags of a group that still go.
    /// Box machines: ticks until the box that closes is out.
    #[serde(default, skip_serializing_if = "is_zero_ticks")]
    pub away: u32,
    /// Bags inside, in the order they came.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub stock: Vec<Stowed>,
    /// Starts of a cart line: carts on their way, the first one in front.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub carts: Vec<Cart>,
}

impl NodeState {
    pub fn is_fresh(&self) -> bool {
        *self == Self::default()
    }

    /// The way ahead of this sign is full.
    pub fn sees_jam(&self) -> bool {
        self.wait >= FULL_TICKS
    }

    /// A hold bar lets bags through.
    pub fn is_open(&self) -> bool {
        self.turn > 0
    }

    pub(crate) fn forget_jam(&mut self) {
        self.wait = 0;
    }

    /// All bags inside, wherever they are.
    pub fn inside(&self) -> impl Iterator<Item = BagId> {
        let under_way = self.carts.iter().flat_map(|cart| &cart.load);
        self.stock.iter().chain(under_way).map(|stowed| stowed.bag)
    }

    /// Gives every bag inside another number, or says why that cannot be.
    pub fn renumber<E>(
        &mut self,
        mut number: impl FnMut(BagId) -> Result<BagId, E>,
    ) -> Result<(), E> {
        let under_way = self.carts.iter_mut().flat_map(|cart| &mut cart.load);
        for stowed in self.stock.iter_mut().chain(under_way) {
            stowed.bag = number(stowed.bag)?;
        }
        Ok(())
    }

    /// Takes a bag in, on the first free place.
    pub fn stow(&mut self, bag: BagId) {
        let is_taken = |slot: u8| self.stock.iter().any(|stowed| stowed.slot == slot);
        let slot = (0..=u8::MAX).find(|slot| !is_taken(*slot)).unwrap_or_default();
        self.stock.push(Stowed { slot, bag });
    }
}

fn is_zero(value: &u8) -> bool {
    *value == 0
}

fn is_zero_ticks(value: &u32) -> bool {
    *value == 0
}
