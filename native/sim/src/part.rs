//! Parts: what a player can place, where it lets bags in and where it lets them out.

use serde::{Deserialize, Serialize};

use crate::grid::{Cell, Dir};
use crate::hold::Until;
use crate::order::Order;
use crate::rule::Rule;

pub type PartId = u32;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum PartKind {
    Belt,
    FastBelt,
    ExpressBelt,
    /// Two belts crossing on one tile, taking turns. Made by dragging a belt over another.
    Crossing,
    Splitter,
    Reader,
    Diverter,
    Scanner,
    SecondLook,
    Store,
    SorterTrack,
    SorterExit,
    LostFound,
    /// Carries one bag after the other to the other floor, slowly and without a bump.
    Lift,
    /// A slide from the upper floor to the lower one, down only.
    Spiral,
    /// Fixed: the hole in the apron wall below a stand.
    Chute,
    /// Fixed: where bags come down from a check-in hall.
    Source,
    /// A glazed high rack with a crane. It takes any bag, keeps it warm and hands it out when its
    /// gate opens, whatever stands behind it.
    Tower,
    /// Stations of an express cart. Both are placed together and point at each other.
    CartStart,
    CartEnd,
    /// Looks into bags while they ride through.
    BigScanner,
    /// Takes several bags at once to the other floor.
    GoodsLift,
    /// Fixed: where bags of connecting passengers come in from the apron.
    Hatch,
    /// Lies across a belt until something happens, see [`crate::hold`].
    HoldBar,
    /// Wraps what breaks or bursts, see [`crate::bag::Bag::wrapped`].
    FoilWrapper,
    /// Puts bags of one flight into one box, see [`crate::flow::pack`].
    BoxMachine,
}

/// A side of a part, seen from a bag that travels through it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Side {
    Back,
    Left,
    Right,
    Front,
}

/// Index of a lane inside a part: three ways in, three ways out.
pub type Slot = usize;
pub const IN_BACK: Slot = 0;
pub const IN_LEFT: Slot = 1;
pub const IN_RIGHT: Slot = 2;
pub const OUT_FRONT: Slot = 3;
pub const OUT_LEFT: Slot = 4;
pub const OUT_RIGHT: Slot = 5;
pub const SLOTS: usize = 6;

/// A side of a cell where a lane of a part starts or ends.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Port {
    pub slot: Slot,
    pub cell: Cell,
    pub side: Dir,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum Config {
    #[default]
    None,
    /// Merges: which side goes first. `None` in here means they take turns.
    First(Option<Side>),
    Rule(Rule),
    /// Chutes: the stand above. Sources: the check-in hall.
    Fixed(u8),
    /// Racks and towers: they let bags go this many seconds before their gate opens.
    Lead(u32),
    /// Stations of a cart: where the other one stands.
    Partner(Cell),
    /// Hold bars: what they wait for.
    Hold(Until),
    /// Towers: a lead as above, and which bag of a flight the crane fetches next.
    Order {
        lead: u32,
        order: Order,
    },
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct PartSpec {
    pub kind: PartKind,
    /// The cell where bags enter. Longer parts extend from here in `dir`, wider ones to the right.
    pub cell: Cell,
    pub dir: Dir,
    /// Side exits and the crossing lane use the left side instead of the right one.
    #[serde(default)]
    pub mirror: bool,
    #[serde(default)]
    pub config: Config,
}

/// The longest time a store may let bags go before their gate opens.
pub const LONGEST_LEAD: u32 = 60;
/// From here on a longer lead is not what a machine needs.
pub const LONG_LEAD: u32 = 30;

impl PartKind {
    pub const ALL: [PartKind; 26] = [
        PartKind::Belt,
        PartKind::FastBelt,
        PartKind::ExpressBelt,
        PartKind::Crossing,
        PartKind::Splitter,
        PartKind::Reader,
        PartKind::Diverter,
        PartKind::Scanner,
        PartKind::SecondLook,
        PartKind::Store,
        PartKind::SorterTrack,
        PartKind::SorterExit,
        PartKind::LostFound,
        PartKind::Lift,
        PartKind::Spiral,
        PartKind::Chute,
        PartKind::Source,
        PartKind::Tower,
        PartKind::CartStart,
        PartKind::CartEnd,
        PartKind::BigScanner,
        PartKind::GoodsLift,
        PartKind::Hatch,
        PartKind::HoldBar,
        PartKind::FoilWrapper,
        PartKind::BoxMachine,
    ];

    pub const fn is_belt(self) -> bool {
        matches!(self, PartKind::Belt | PartKind::FastBelt | PartKind::ExpressBelt)
    }

    pub const fn is_track(self) -> bool {
        matches!(self, PartKind::SorterTrack | PartKind::SorterExit)
    }

    /// Belongs to the building. Players cannot place or remove it.
    pub const fn is_fixed(self) -> bool {
        matches!(self, PartKind::Chute | PartKind::Source | PartKind::Hatch)
    }

    /// Stands on both floors. Bags come in on the floor of its cell and leave on the other.
    pub const fn joins_floors(self) -> bool {
        matches!(self, PartKind::Lift | PartKind::Spiral | PartKind::GoodsLift)
    }

    pub const fn is_station(self) -> bool {
        matches!(self, PartKind::CartStart | PartKind::CartEnd)
    }

    /// Has bags inside that are on no belt: towers, stations, the goods lift and the box machine.
    pub const fn keeps_bags(self) -> bool {
        matches!(self, PartKind::Tower | PartKind::GoodsLift | PartKind::BoxMachine)
            || self.is_station()
    }

    /// Bags wait in it for their gate.
    pub const fn is_store(self) -> bool {
        matches!(self, PartKind::Store | PartKind::Tower)
    }

    /// Too high for a place with a low ceiling.
    pub const fn is_tall(self) -> bool {
        matches!(
            self,
            PartKind::Store | PartKind::Tower | PartKind::BigScanner | PartKind::GoodsLift
        ) || self.is_station()
    }

    pub const fn has_rule(self) -> bool {
        matches!(self, PartKind::Diverter | PartKind::SorterExit)
    }

    /// Tiles along the travel direction and across it.
    pub const fn size(self) -> (i16, i16) {
        match self {
            PartKind::Scanner | PartKind::FoilWrapper => (3, 1),
            PartKind::SecondLook => (2, 2),
            PartKind::Store => (5, 1),
            PartKind::Tower => (4, 4),
            PartKind::CartStart | PartKind::CartEnd | PartKind::GoodsLift => (2, 1),
            PartKind::BigScanner | PartKind::BoxMachine => (3, 2),
            PartKind::LostFound | PartKind::Spiral => (2, 2),
            _ => (1, 1),
        }
    }
}

impl PartSpec {
    pub fn new(kind: PartKind, cell: Cell, dir: Dir) -> Self {
        Self { kind, cell, dir, mirror: false, config: Config::None }
    }

    pub fn mirrored(mut self, mirror: bool) -> Self {
        self.mirror = mirror;
        self
    }

    pub fn with_rule(mut self, rule: Rule) -> Self {
        self.config = Config::Rule(rule);
        self
    }

    pub fn rule(&self) -> Option<&Rule> {
        match &self.config {
            Config::Rule(rule) => Some(rule),
            _ => None,
        }
    }

    /// A sign that looks at the way ahead, see [`Rule::full`].
    pub fn is_watching(&self) -> bool {
        self.rule().is_some_and(|rule| rule.full)
    }

    /// Has something to look at in every tick, whether a bag stands in front of it or not.
    pub fn looks_around(&self) -> bool {
        self.is_watching() || self.kind == PartKind::HoldBar
    }

    /// Whether `config` may be put on this kind of part.
    pub fn accepts(&self, config: &Config) -> bool {
        match config {
            Config::None => true,
            Config::First(_) => {
                self.kind.is_belt() || matches!(self.kind, PartKind::Splitter | PartKind::Crossing)
            }
            Config::Rule(_) => self.kind.has_rule(),
            Config::Fixed(_) => self.kind.is_fixed(),
            Config::Lead(seconds) => self.kind.is_store() && *seconds <= LONGEST_LEAD,
            Config::Order { lead, .. } => self.kind == PartKind::Tower && *lead <= LONGEST_LEAD,
            Config::Partner(_) => self.kind.is_station(),
            Config::Hold(_) => self.kind == PartKind::HoldBar,
        }
    }

    /// All cells the part stands on, those of the floor where bags come in first.
    pub fn cells(&self) -> impl Iterator<Item = Cell> + use<> {
        let (long, wide) = self.kind.size();
        let dir = self.dir;
        let floors = if self.kind.joins_floors() { 2 } else { 1 };
        let beside = if self.has_body_left() { dir.left() } else { dir.right() };
        [self.cell, self.cell.other_floor()].into_iter().take(floors).flat_map(move |cell| {
            (0..wide).flat_map(move |across| {
                (0..long).map(move |along| cell.offset(dir, along).offset(beside, across))
            })
        })
    }

    /// Whether the part can work on this floor at all: nothing slides upwards.
    pub fn is_on_its_floor(&self) -> bool {
        self.kind != PartKind::Spiral || self.cell.is_upstairs()
    }

    /// How long before its gate opens a store lets a bag go, in seconds.
    pub fn lead(&self) -> u32 {
        match self.config {
            Config::Lead(lead) | Config::Order { lead, .. } => lead,
            _ => 0,
        }
    }

    /// The other station of a cart.
    pub fn partner(&self) -> Option<Cell> {
        match self.config {
            Config::Partner(cell) => Some(cell),
            _ => None,
        }
    }

    /// The body of a big scanner stands on the side away from its side exit.
    fn has_body_left(&self) -> bool {
        self.mirror && self.kind == PartKind::BigScanner
    }

    /// The side that side exits use.
    pub fn exit_side(&self) -> (Slot, Dir) {
        if self.mirror != (self.kind == PartKind::BigScanner) {
            (OUT_LEFT, self.dir.left())
        } else {
            (OUT_RIGHT, self.dir.right())
        }
    }

    /// Places where bags may come in. Whether one is used depends on the neighbour.
    pub fn entries(&self) -> Vec<Port> {
        let back = Port { slot: IN_BACK, cell: self.cell, side: self.dir.back() };
        let left = Port { slot: IN_LEFT, cell: self.cell, side: self.dir.left() };
        let right = Port { slot: IN_RIGHT, cell: self.cell, side: self.dir.right() };
        match self.kind {
            kind if kind.is_belt() || kind.is_track() => vec![back, left, right],
            PartKind::Crossing => vec![back, if self.mirror { right } else { left }],
            PartKind::Source | PartKind::Hatch | PartKind::CartEnd => Vec::new(),
            _ => vec![back],
        }
    }

    /// Places where bags may go out. Whether one is used depends on the neighbour.
    pub fn exits(&self) -> Vec<Port> {
        let (long, _) = self.kind.size();
        let first = if self.kind.joins_floors() { self.cell.other_floor() } else { self.cell };
        let last = first.offset(self.dir, long - 1);
        let front = Port { slot: OUT_FRONT, cell: last, side: self.dir };
        let (slot, side) = self.exit_side();
        match self.kind {
            PartKind::Splitter => vec![
                front,
                Port { slot: OUT_LEFT, cell: self.cell, side: self.dir.left() },
                Port { slot: OUT_RIGHT, cell: self.cell, side: self.dir.right() },
            ],
            PartKind::Diverter | PartKind::Crossing => {
                vec![front, Port { slot, cell: self.cell, side }]
            }
            PartKind::Scanner | PartKind::BigScanner => {
                vec![front, Port { slot, cell: self.cell.step(self.dir), side }]
            }
            PartKind::SorterExit => vec![Port { slot, cell: self.cell, side }],
            PartKind::SorterTrack | PartKind::LostFound | PartKind::Chute | PartKind::CartStart => {
                Vec::new()
            }
            _ => vec![front],
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn long_and_wide_parts_cover_their_cells() {
        let store = PartSpec::new(PartKind::Store, Cell::new(4, 4), Dir::North);
        assert_eq!(store.cells().last(), Some(Cell::new(4, 0)));
        let table = PartSpec::new(PartKind::SecondLook, Cell::new(4, 4), Dir::East);
        let cells: Vec<Cell> = table.cells().collect();
        assert_eq!(cells, [Cell::new(4, 4), Cell::new(5, 4), Cell::new(4, 5), Cell::new(5, 5)]);
    }

    #[test]
    fn scanner_lets_suspicious_bags_out_in_the_middle() {
        let scanner = PartSpec::new(PartKind::Scanner, Cell::new(2, 2), Dir::East);
        let side = scanner.exits()[1];
        assert_eq!((side.cell, side.side), (Cell::new(3, 2), Dir::South));
        let side = scanner.mirrored(true).exits()[1];
        assert_eq!((side.cell, side.side), (Cell::new(3, 2), Dir::North));
    }

    #[test]
    fn lift_and_spiral_stand_on_both_floors() {
        let lift = PartSpec::new(PartKind::Lift, Cell::new(3, 3), Dir::East);
        assert_eq!(lift.cells().count(), 2);
        assert_eq!(lift.exits()[0].cell, Cell::new(3, 3).other_floor());
        let spiral = PartSpec::new(PartKind::Spiral, Cell::new(3, 3).other_floor(), Dir::East);
        assert_eq!(spiral.cells().filter(|cell| cell.is_upstairs()).count(), 4);
        assert_eq!(spiral.exits()[0].cell, Cell::new(4, 3));
        assert!(spiral.is_on_its_floor());
        assert!(!PartSpec::new(PartKind::Spiral, Cell::new(3, 3), Dir::East).is_on_its_floor());
    }

    #[test]
    fn a_belt_never_takes_bags_from_its_front() {
        let belt = PartSpec::new(PartKind::Belt, Cell::new(0, 0), Dir::South);
        assert!(belt.entries().iter().all(|port| port.side != Dir::South));
        assert_eq!(belt.exits()[0].side, Dir::South);
    }

    #[test]
    fn configs_only_fit_parts_that_use_them() {
        let belt = PartSpec::new(PartKind::Belt, Cell::new(0, 0), Dir::East);
        assert!(belt.accepts(&Config::First(Some(Side::Left))));
        assert!(!belt.accepts(&Config::Rule(Rule::default())));
        let diverter = PartSpec::new(PartKind::Diverter, Cell::new(0, 0), Dir::East);
        assert!(diverter.accepts(&Config::Rule(Rule::default())));
        assert!(!diverter.accepts(&Config::Fixed(1)));
    }
}
