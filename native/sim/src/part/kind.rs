//! What each kind of part is by itself, wherever it stands.

use super::PartKind;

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
