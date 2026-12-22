//! Cells and directions. +x is east, +y is south. North is the apron wall.
//!
//! The upper floor uses the same cells, [`UPSTAIRS`] rows further south. No belt ever gets there by
//! going on: only parts that stand on both floors lead from one to the other.

use serde::{Deserialize, Serialize};

/// Row of the first cell of the upper floor.
pub const UPSTAIRS: i16 = 1000;

#[derive(
    Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize, Deserialize, Default,
)]
#[serde(from = "(i16, i16)", into = "(i16, i16)")]
pub struct Cell {
    pub y: i16,
    pub x: i16,
}

impl Cell {
    pub const fn new(x: i16, y: i16) -> Self {
        Self { y, x }
    }

    pub const fn is_upstairs(self) -> bool {
        self.y >= UPSTAIRS
    }

    /// The cell of the lower floor below this one, or this one.
    pub const fn downstairs(self) -> Self {
        if self.is_upstairs() { Self::new(self.x, self.y - UPSTAIRS) } else { self }
    }

    /// The cell above or below this one.
    pub const fn other_floor(self) -> Self {
        if self.is_upstairs() { self.downstairs() } else { Self::new(self.x, self.y + UPSTAIRS) }
    }

    pub fn step(self, dir: Dir) -> Self {
        self.offset(dir, 1)
    }

    pub fn offset(self, dir: Dir, count: i16) -> Self {
        let (dx, dy) = dir.delta();
        Self::new(self.x + dx * count, self.y + dy * count)
    }

    /// Direction from this cell to a direct neighbour.
    pub fn dir_to(self, other: Cell) -> Option<Dir> {
        Dir::ALL.into_iter().find(|dir| self.step(*dir) == other)
    }
}

impl From<(i16, i16)> for Cell {
    fn from((x, y): (i16, i16)) -> Self {
        Self::new(x, y)
    }
}

impl From<Cell> for (i16, i16) {
    fn from(cell: Cell) -> Self {
        (cell.x, cell.y)
    }
}

#[derive(
    Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize, Deserialize, Default,
)]
#[serde(rename_all = "lowercase")]
pub enum Dir {
    #[default]
    East,
    South,
    West,
    North,
}

impl Dir {
    pub const ALL: [Dir; 4] = [Dir::East, Dir::South, Dir::West, Dir::North];

    pub const fn index(self) -> usize {
        self as usize
    }

    pub const fn from_index(index: usize) -> Self {
        Self::ALL[index % 4]
    }

    pub const fn delta(self) -> (i16, i16) {
        match self {
            Dir::East => (1, 0),
            Dir::South => (0, 1),
            Dir::West => (-1, 0),
            Dir::North => (0, -1),
        }
    }

    pub const fn right(self) -> Self {
        Self::from_index(self.index() + 1)
    }

    pub const fn back(self) -> Self {
        Self::from_index(self.index() + 2)
    }

    pub const fn left(self) -> Self {
        Self::from_index(self.index() + 3)
    }
}

/// A rectangle of cells, `x, y, width, height`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(from = "(i16, i16, i16, i16)", into = "(i16, i16, i16, i16)")]
pub struct Area {
    pub x: i16,
    pub y: i16,
    pub w: i16,
    pub h: i16,
}

impl Area {
    pub fn contains(&self, cell: Cell) -> bool {
        cell.x >= self.x && cell.y >= self.y && cell.x < self.x + self.w && cell.y < self.y + self.h
    }

    pub fn cells(self) -> impl Iterator<Item = Cell> {
        (self.y..self.y + self.h)
            .flat_map(move |y| (self.x..self.x + self.w).map(move |x| Cell::new(x, y)))
    }
}

impl From<(i16, i16, i16, i16)> for Area {
    fn from((x, y, w, h): (i16, i16, i16, i16)) -> Self {
        Self { x, y, w, h }
    }
}

impl From<Area> for (i16, i16, i16, i16) {
    fn from(area: Area) -> Self {
        (area.x, area.y, area.w, area.h)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn turning_right_goes_round_the_compass() {
        assert_eq!(Dir::East.right(), Dir::South);
        assert_eq!(Dir::East.left(), Dir::North);
        assert_eq!(Dir::North.back(), Dir::South);
        for dir in Dir::ALL {
            assert_eq!(dir.right().left(), dir);
        }
    }

    #[test]
    fn neighbours_know_their_direction() {
        let cell = Cell::new(4, 4);
        for dir in Dir::ALL {
            assert_eq!(cell.dir_to(cell.step(dir)), Some(dir));
        }
        assert_eq!(cell.dir_to(Cell::new(6, 4)), None);
    }

    #[test]
    fn floors_lie_above_each_other() {
        let below = Cell::new(3, 7);
        let above = below.other_floor();
        assert!(above.is_upstairs() && !below.is_upstairs());
        assert_eq!(
            (above.other_floor(), above.downstairs(), below.downstairs()),
            (below, below, below)
        );
        assert_eq!(above.step(Dir::East).downstairs(), below.step(Dir::East));
    }

    #[test]
    fn cells_are_written_as_pairs() {
        let text = serde_json::to_string(&Cell::new(3, 7)).unwrap();
        assert_eq!(text, "[3,7]");
        assert_eq!(serde_json::from_str::<Cell>(&text).unwrap(), Cell::new(3, 7));
    }
}
