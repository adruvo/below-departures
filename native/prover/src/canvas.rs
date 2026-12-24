//! A floor plan while it is drawn. Belts that meet others at a right angle cross them.

use std::collections::BTreeMap;

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};

#[derive(Clone, Debug, Default)]
pub struct Canvas {
    parts: Vec<Option<PartSpec>>,
    cells: BTreeMap<Cell, usize>,
}

impl Canvas {
    pub fn at(&self, cell: Cell) -> Option<&PartSpec> {
        self.cells.get(&cell).and_then(|index| self.parts[*index].as_ref())
    }

    /// Replaces whatever stands where `spec` goes.
    pub fn put(&mut self, spec: PartSpec) {
        let index = self.parts.len();
        for cell in spec.cells() {
            if let Some(old) = self.cells.insert(cell, index)
                && let Some(gone) = self.parts[old].take()
            {
                for other in gone.cells().filter(|other| *other != cell) {
                    if self.cells.get(&other) == Some(&old) {
                        self.cells.remove(&other);
                    }
                }
            }
        }
        self.parts.push(Some(spec));
    }

    pub fn extend(&mut self, specs: impl IntoIterator<Item = PartSpec>) {
        specs.into_iter().for_each(|spec| self.put(spec));
    }

    /// Belts along straight legs between corners. The last cell is left out: it is where they
    /// lead to.
    pub fn lay(&mut self, kind: PartKind, corners: &[(i16, i16)]) {
        let first = corners.windows(2).next();
        let mut came = first.map(|pair| towards(Cell::from(pair[0]), Cell::from(pair[1])));
        for pair in corners.windows(2) {
            let (mut at, goal) = (Cell::from(pair[0]), Cell::from(pair[1]));
            while at != goal {
                let dir = towards(at, goal);
                self.put(self.belt_or_crossing(kind, at, came, dir));
                came = Some(dir);
                at = at.step(dir);
            }
        }
    }

    pub(crate) fn belt_or_crossing(
        &self,
        kind: PartKind,
        at: Cell,
        came: Option<Dir>,
        dir: Dir,
    ) -> PartSpec {
        let below = self.at(at).filter(|spec| spec.kind.is_belt());
        match below {
            Some(below) if came == Some(dir) && dir != below.dir && dir != below.dir.back() => {
                PartSpec::new(PartKind::Crossing, at, below.dir).mirrored(dir == below.dir.left())
            }
            _ => PartSpec::new(kind, at, dir),
        }
    }

    pub fn finish(self) -> Vec<PartSpec> {
        self.parts.into_iter().flatten().collect()
    }
}

fn towards(at: Cell, goal: Cell) -> Dir {
    match (goal.x - at.x, goal.y - at.y) {
        (dx, _) if dx > 0 => Dir::East,
        (dx, _) if dx < 0 => Dir::West,
        (_, dy) if dy > 0 => Dir::South,
        _ => Dir::North,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn belts_cross_and_new_parts_replace_old_ones() {
        let mut canvas = Canvas::default();
        canvas.lay(PartKind::Belt, &[(0, 2), (6, 2)]);
        canvas.lay(PartKind::Belt, &[(3, 4), (3, 0)]);
        let middle = canvas.at(Cell::new(3, 2)).unwrap();
        assert_eq!((middle.kind, middle.dir, middle.mirror), (PartKind::Crossing, Dir::East, true));
        canvas.put(PartSpec::new(PartKind::Store, Cell::new(1, 2), Dir::East));
        assert!(canvas.at(Cell::new(3, 1)).is_some());
        assert_eq!(canvas.finish().len(), 1 + 1 + 3);
    }
}
