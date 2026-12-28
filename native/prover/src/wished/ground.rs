//! A building with a strip less in front of some halls: whoever draws a machine there leaves room for signs.

use sim::content::{Content, Opening};
use sim::grid::{Area, Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;

/// Fields between a hall and the machine of the others: a reader, the sign that leads the wishful away,
/// and room for the belts that go on.
pub(super) const HEAD: i16 = 4;

/// The sides of the building where halls have been moved in.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(super) struct Strip {
    west: bool,
    east: bool,
    south: bool,
}

/// A way out of the building, seen as a hall in the same wall.
fn inward(stand: &Opening) -> Opening {
    Opening { dir: stand.dir.back(), ..stand.clone() }
}

impl Strip {
    pub(super) fn before<'a>(halls: impl Iterator<Item = &'a Opening>) -> Self {
        let mut strip = Self::default();
        for hall in halls {
            match hall.dir {
                Dir::East => strip.west = true,
                Dir::West => strip.east = true,
                _ => strip.south = true,
            }
        }
        strip
    }

    pub(super) fn covers(self, hall: &Opening) -> bool {
        match hall.dir {
            Dir::East => self.west,
            Dir::West => self.east,
            Dir::North => self.south,
            Dir::South => false,
        }
    }

    /// The same building without the strip.
    pub(super) fn cut(self, content: &mut Content) {
        let airport = &mut content.airport;
        airport.built.clear();
        for hall in airport.sources.iter_mut().filter(|hall| self.covers(hall)) {
            hall.cell = hall.cell.offset(hall.dir, HEAD);
        }
        // Families wait in the same walls.
        for family in airport.stands.iter_mut().filter(|stand| self.covers(&inward(stand))) {
            family.cell = family.cell.offset(family.dir.back(), HEAD);
        }
        airport.size.0 -= HEAD * (i16::from(self.west) + i16::from(self.east));
        airport.size.1 -= HEAD * i16::from(self.south);
        if !self.west {
            return;
        }
        let move_in = |area: &mut Area| {
            let end = (area.x + area.w - HEAD).max(0);
            area.x = (area.x - HEAD).max(0);
            area.w = end - area.x;
        };
        airport.parcels.iter_mut().for_each(|parcel| move_in(&mut parcel.area));
        let areas = [&mut airport.solid, &mut airport.tunnels, &mut airport.low, &mut airport.warm];
        areas.into_iter().flatten().chain(&mut airport.court).for_each(move_in);
        let openings = airport.sources.iter_mut().chain(&mut airport.stands);
        openings.for_each(|opening| opening.cell.x -= HEAD);
        airport.glass.retain(|cell| cell.x >= HEAD);
        airport.glass.iter_mut().for_each(|cell| cell.x -= HEAD);
    }

    /// Where the parts of a machine stand that was drawn without the strip.
    pub(super) fn put_back(self, place: &[PartSpec]) -> Vec<PartSpec> {
        let origin = Cell::new(0, 0);
        planner::moved(place, origin, origin.offset(Dir::East, HEAD * i16::from(self.west)), 0)
    }

    /// Belts over the strip to a family.
    pub(super) fn bridge_home(
        self,
        family: &Opening,
        belt: PartKind,
    ) -> impl Iterator<Item = PartSpec> {
        self.bridge(&inward(family), belt).map(|spec| PartSpec { dir: spec.dir.back(), ..spec })
    }

    /// Belts over the strip in front of a hall.
    pub(super) fn bridge(
        self,
        hall: &Opening,
        belt: PartKind,
    ) -> impl Iterator<Item = PartSpec> + use<> {
        let fields = if self.covers(hall) { HEAD } else { 0 };
        let (cell, dir) = (hall.cell, hall.dir);
        (1..=fields).map(move |step| PartSpec::new(belt, cell.offset(dir, step), dir))
    }
}
