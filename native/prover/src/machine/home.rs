//! The way back: bags of a plane that has landed leave the belt of their hatch at a cart, and that takes
//! them to the family.

use std::collections::BTreeMap;

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::Rule;

use super::Plan;
use super::ring::{LOOP_BOTTOM, LOOP_TOP};

impl Plan<'_> {
    pub(super) fn bring_home(&mut self, rings: bool) {
        let mut landed: BTreeMap<(u8, u8), Vec<u8>> = BTreeMap::new();
        for (id, flight) in self.world.flights.active().filter(|(_, flight)| flight.homeward) {
            landed.entry((flight.source, flight.stand)).or_default().push(id);
        }
        for ((source, stand), flights) in landed {
            self.way_home(source, stand, flights, rings);
        }
    }

    fn way_home(&mut self, source: u8, stand: u8, flights: Vec<u8>, rings: bool) {
        let airport = &self.world.content.airport;
        let x = airport.sources[usize::from(source)].cell.x;
        let family = &airport.stands[usize::from(stand)];
        let inward = family.dir.back();
        let last = family.cell.offset(inward, 2);
        // On the belt to the family, beside it, or one row over with a short belt of its own.
        // A station is two fields long, its front is at the belt.
        let sides = [Dir::North, Dir::South];
        let beside = sides.map(|side| (last.offset(side, 2), side.back(), None));
        let over = sides.map(|side| {
            let row = last.step(side);
            (row.offset(inward, 2), family.dir, Some(PartSpec::new(self.belt, row, side.back())))
        });
        let mut ends =
            [(last.offset(inward, 2), family.dir, None)].into_iter().chain(beside).chain(over);
        let has_room = |(cell, dir, corner): &(Cell, Dir, Option<PartSpec>)| {
            let corner = corner.as_ref().map(|belt| belt.cell);
            [*cell, cell.step(*dir)].into_iter().chain(corner).all(|cell| self.is_free(cell))
        };
        let Some((end, faces, corner)) = ends.find(has_room) else { return };
        let Some((start, dir)) = self.leave_hatch(x, flights, rings) else { return };
        let stations = planner::cart(start, end, 0).into_iter().map(|station| {
            let dir = if station.kind == PartKind::CartStart { dir } else { faces };
            PartSpec { dir, ..station }
        });
        self.canvas.extend(stations.collect::<Vec<_>>());
        self.canvas.extend(corner);
        let mut cell = last;
        while cell != family.cell {
            if self.canvas.at(cell).is_none() {
                self.canvas.put(PartSpec::new(self.belt, cell, family.dir));
            }
            cell = cell.step(family.dir);
        }
    }

    /// Where the cart starts. Bags of a hatch that also brings connecting ones leave the belt at a sign.
    fn leave_hatch(&mut self, x: i16, flights: Vec<u8>, rings: bool) -> Option<(Cell, Dir)> {
        if self.canvas.at(Cell::new(x, 1)).is_none() {
            let is_high = |y: &i16| !self.world.layout.is_low(Cell::new(x, *y));
            let row = (LOOP_TOP..LOOP_BOTTOM + 3).find(is_high)?;
            self.canvas.put(PartSpec::new(PartKind::Reader, Cell::new(x, 1), Dir::South));
            if self.canvas.at(Cell::new(x, LOOP_TOP)).is_none() {
                self.canvas.lay(self.belt, &[(x, 2), (x, row - 1)]);
                return Some((Cell::new(x, row), Dir::South));
            }
            let goal = if rings { LOOP_TOP } else { LOOP_BOTTOM };
            self.canvas.lay(self.belt, &[(x, 2), (x, goal)]);
        }
        let goes = |x: &i16| {
            let on_belt = self.canvas.at(Cell::new(*x, LOOP_BOTTOM));
            on_belt.is_some_and(|spec| !spec.kind.has_rule() && spec.dir == Dir::West)
                && [1, 2].into_iter().all(|y| self.is_free(Cell::new(*x, LOOP_BOTTOM + y)))
        };
        let at = (x - 12..x).rev().find(goes)?;
        let kind = if rings { PartKind::SorterExit } else { PartKind::Diverter };
        let door = PartSpec::new(kind, Cell::new(at, LOOP_BOTTOM), Dir::West);
        self.canvas.put(door.mirrored(true).with_rule(Rule::flights(flights)));
        Some((Cell::new(at, LOOP_BOTTOM + 1), Dir::South))
    }
}
