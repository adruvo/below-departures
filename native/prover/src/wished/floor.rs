//! A floor on which a machine stands already, and the ways that are still open on it: past what is there,
//! straight over belts, and by cart where no belt gets through.

use std::cmp::Reverse;
use std::collections::{BTreeMap, BTreeSet, BinaryHeap};

use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};
use sim::planner;
use sim::world::World;

use crate::canvas::Canvas;

/// A bag that comes to a cell, and the way it is going.
pub(super) type Step = (Cell, Dir);

/// Cells a way may end in, and in which directions bags may come in there.
pub(super) type Goals = BTreeMap<Cell, Vec<Dir>>;

/// What a field of belt costs a way that looks for the shortest, what a turn and a crossing are worth
/// going round, and a cart with its two stations.
const FIELD: u32 = 10;
const TURN: u32 = 1;
const CROSSING: u32 = 25;
const CART: u32 = 400;
/// Fields from one station of a cart to the other.
const HOPS: std::ops::RangeInclusive<i16> = 4..=24;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Piece {
    Belt,
    /// The cart starts here and comes down so many fields further on.
    Cart(i16),
}

/// Fields and stations from where a way starts to in front of its goal.
#[derive(Clone, Debug, Default)]
pub(super) struct Way {
    pieces: Vec<(Step, Piece)>,
    /// Where it goes on behind the last piece.
    end: Option<Dir>,
}

impl Way {
    pub(super) fn cells(&self) -> impl Iterator<Item = Cell> {
        self.pieces.iter().map(|((cell, _), _)| *cell)
    }

    /// How a bag comes to the goal at its end.
    pub(super) fn arrives(&self) -> Option<Dir> {
        self.end
    }
}

#[derive(Clone)]
pub(super) struct Floor<'a> {
    pub world: &'a World,
    pub canvas: Canvas,
    /// Free fields into which a machine would push bags if a belt lay there.
    shut: BTreeSet<Cell>,
}

impl<'a> Floor<'a> {
    pub(super) fn new(world: &'a World, place: Vec<PartSpec>) -> Self {
        let mut floor = Self { world, canvas: Canvas::default(), shut: BTreeSet::new() };
        floor.put(place);
        floor
    }

    pub(super) fn put(&mut self, parts: impl IntoIterator<Item = PartSpec>) {
        for part in parts {
            self.shut.extend(exits(&part));
            self.canvas.put(part);
        }
    }

    /// Nothing stands here and nothing would come here by mistake.
    pub(super) fn is_free(&self, cell: Cell) -> bool {
        self.is_empty(cell) && !self.shut.contains(&cell)
    }

    pub(super) fn is_empty(&self, cell: Cell) -> bool {
        self.world.layout.is_usable(cell)
            && self.world.layout.at(cell).is_none()
            && self.canvas.at(cell).is_none()
    }

    /// Whether `parts` can stand here and nothing but their own `outs` leads out of them. The field
    /// `start` is kept free for them.
    pub(super) fn has_room_for(&self, parts: &[PartSpec], outs: &[Step], start: Cell) -> bool {
        let is_mine = |cell: Cell| parts.iter().any(|part| part.cells().any(|own| own == cell));
        let fits = |part: &PartSpec| {
            let is_low = |cell: Cell| part.kind.is_tall() && self.world.layout.is_low(cell);
            let is_mine = |cell: Cell| cell == start && self.is_empty(cell);
            part.cells().all(|cell| (self.is_free(cell) || is_mine(cell)) && !is_low(cell))
        };
        let is_quiet = |part: &PartSpec| {
            exits(part).all(|cell| {
                is_mine(cell) || outs.iter().any(|out| out.0 == cell) || !self.takes(cell)
            })
        };
        parts.iter().all(fits) && parts.iter().all(is_quiet)
    }

    fn takes(&self, cell: Cell) -> bool {
        self.canvas.at(cell).is_some() || self.world.layout.at(cell).is_some()
    }

    /// A belt here runs straight on and nothing else joins it, so another one may cross it.
    fn is_crossable(&self, cell: Cell, dir: Dir) -> bool {
        let Some(belt) = self.canvas.at(cell).filter(|part| part.kind.is_belt()) else {
            return false;
        };
        let comes_from = |side: Dir| {
            let feeder = self.canvas.at(cell.step(side));
            feeder.is_some_and(|part| exits(part).any(|out| out == cell))
        };
        let is_across = belt.dir != dir && belt.dir != dir.back();
        let has_sides = comes_from(belt.dir.left()) || comes_from(belt.dir.right());
        is_across
            && belt.config == Config::None
            && comes_from(belt.dir.back())
            && !has_sides
            && self.takes(cell.step(belt.dir))
    }

    /// The shortest way from `start` to one of the goals. The first field may be one a machine pushes
    /// bags into: that is what it is for.
    pub(super) fn way(&self, start: Step, goals: &Goals) -> Option<Way> {
        let is_open = |(cell, dir): Step| {
            self.is_free(cell)
                || self.is_crossable(cell, dir)
                || cell == start.0 && self.is_empty(cell)
        };
        if goals.get(&start.0).is_some_and(|dirs| dirs.contains(&start.1)) {
            return Some(Way { pieces: Vec::new(), end: Some(start.1) });
        }
        if !is_open(start) {
            return None;
        }
        let key = |(cell, dir): Step| (cell, dir.index());
        let mut from: BTreeMap<(Cell, usize), (Step, Piece)> = BTreeMap::new();
        let mut best: BTreeMap<(Cell, usize), u32> = BTreeMap::from([(key(start), 0)]);
        let mut queue = BinaryHeap::from([Reverse((0, key(start)))]);
        while let Some(Reverse((cost, (cell, came)))) = queue.pop() {
            if best.get(&(cell, came)).is_some_and(|known| *known < cost) {
                continue;
            }
            let came = Dir::from_index(came);
            let is_belt_below = self.canvas.at(cell).is_some();
            let mut next: Vec<(Step, Piece, u32)> = Vec::new();
            for dir in [came, came.left(), came.right()] {
                if is_belt_below && dir != came {
                    continue;
                }
                let there = (cell.step(dir), dir);
                if goals.get(&there.0).is_some_and(|dirs| dirs.contains(&dir)) {
                    let mut pieces = vec![((cell, came), Piece::Belt)];
                    let mut at = key((cell, came));
                    while let Some((step, piece)) = from.get(&at) {
                        pieces.push((*step, *piece));
                        at = key(*step);
                    }
                    pieces.reverse();
                    return is_simple(&pieces).then_some(Way { pieces, end: Some(dir) });
                }
                if is_open(there) {
                    let crossing = if self.is_free(there.0) { 0 } else { CROSSING };
                    let turn = if dir == came { 0 } else { TURN };
                    next.push((there, Piece::Belt, FIELD + turn + crossing));
                }
            }
            for hop in self.hops((cell, came)) {
                let there = (cell.offset(came, hop + 2), came);
                if is_open(there) {
                    next.push((there, Piece::Cart(hop), CART + FIELD * hop as u32));
                }
            }
            for (there, piece, more) in next {
                let cost = cost + more;
                if best.get(&key(there)).is_none_or(|known| cost < *known) {
                    best.insert(key(there), cost);
                    from.insert(key(there), ((cell, came), piece));
                    queue.push(Reverse((cost, key(there))));
                }
            }
        }
        None
    }

    /// How far a cart may go that starts here.
    fn hops(&self, (cell, dir): Step) -> Vec<i16> {
        let has_carts = self.world.books.parts.contains(&PartKind::CartStart);
        let is_ground = |cell: Cell| self.is_free(cell) && !self.world.layout.is_low(cell);
        let is_station = |cell: Cell| is_ground(cell) && is_ground(cell.step(dir));
        if !has_carts || !is_station(cell) {
            return Vec::new();
        }
        HOPS.filter(|hop| is_station(cell.offset(dir, *hop))).collect()
    }

    pub(super) fn lay(&mut self, belt: PartKind, way: &Way) {
        for (index, ((cell, came), piece)) in way.pieces.iter().enumerate() {
            let dir = match way.pieces.get(index + 1) {
                Some(((_, dir), _)) => *dir,
                None => way.end.unwrap_or(*came),
            };
            match piece {
                Piece::Belt => {
                    let part = self.canvas.belt_or_crossing(belt, *cell, Some(*came), dir);
                    self.put([part]);
                }
                Piece::Cart(hop) => self.put(planner::cart(*cell, cell.offset(*came, *hop), 0)),
            }
        }
    }
}

/// No field twice: a way must not cross itself.
fn is_simple(pieces: &[(Step, Piece)]) -> bool {
    let cells: BTreeSet<Cell> = pieces.iter().map(|((cell, _), _)| *cell).collect();
    cells.len() == pieces.len()
}

/// The fields a part hands bags to.
pub(super) fn exits(part: &PartSpec) -> impl Iterator<Item = Cell> + use<> {
    part.exits().into_iter().map(|port| port.cell.step(port.side))
}
