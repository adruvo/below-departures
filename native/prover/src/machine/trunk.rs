//! One main belt a hall past all gates, with a diverter for each of them.

use sim::grid::{Cell, Dir};
use sim::hold::Until;
use sim::part::{Config, PartKind, PartSpec};
use sim::planner;
use sim::rule::Rule;

use super::{End, Hatch, Pier, Plan, TRUNK_ROW, trains::Train};

/// Where a main belt starts to run past the gates, and which way.
struct Trunk {
    row: i16,
    dir: Dir,
    start: i16,
}

/// The warmest fuse a bar can be set to.
const WARMEST: u32 = 80;

impl Plan<'_> {
    pub(super) fn rule(&self, stand: u8) -> Rule {
        if self.by_gate {
            return Rule::gates(vec![stand]);
        }
        let flights = self.world.flights.active();
        Rule::flights(flights.filter(|(_, f)| f.stand == stand).map(|(id, _)| id).collect())
    }

    /// Main belts below the gates, one for each hall, the one of the northernmost hall on top.
    pub(super) fn trunks(&mut self, pier: &Pier, ends: &[End], top: i16, carts: bool) {
        let (first, last) = (pier.gates[0].1, pier.gates[pier.gates.len() - 1].1);
        let (belt, count) = (self.belt, ends.len() as i16);
        let bottom = top + count;
        let trunks = self.lead_in(ends, top, first, carts);
        // Halls in the south come up beside the gates and go back west below the main belts.
        let risers: Vec<i16> =
            ends.iter().filter(|end| end.dir == Dir::North).map(|end| end.cell.x).collect();
        let is_free = |x: &i16| !risers.contains(x) && !risers.contains(&(x - 1));
        let east = (last + count..).find(is_free).unwrap_or(last + count);
        let lost = if risers.is_empty() { bottom + 1 } else { bottom + count + 1 };
        for trunk in &trunks {
            let out = if trunk.dir == Dir::East { east } else { first - 1 };
            self.canvas.lay(belt, &[(trunk.start, trunk.row), (out, trunk.row)]);
            // The one on top goes down to the counter, the others join it on the way.
            let is_above = |other: &Trunk| other.dir == trunk.dir && other.row < trunk.row;
            if trunks.iter().any(is_above) {
                continue;
            }
            self.canvas.lay(belt, &[(out, trunk.row), (out, lost)]);
            self.canvas.put(PartSpec::new(PartKind::LostFound, Cell::new(out, lost), Dir::South));
        }
        if let Some(warm) = self.warm {
            self.bars(&trunks, first, warm);
        }
        for (stand, x) in &pier.gates {
            for (index, trunk) in trunks.iter().enumerate() {
                let column = x + index as i16;
                let door =
                    PartSpec::new(PartKind::Diverter, Cell::new(column, trunk.row), trunk.dir);
                self.canvas.put(door.mirrored(trunk.dir == Dir::East).with_rule(self.rule(*stand)));
                let into = x + self.train.map_or(0, Train::way_in);
                let way = [(column, trunk.row - 1), (column, top - 1), (into, top - 1)];
                self.canvas.lay(belt, &way);
            }
            if let Some(train) = self.train {
                self.train(*x, train);
            } else {
                self.canvas.lay(belt, &[(*x, top - 1), (*x, 0)]);
            }
        }
        for (index, hatch) in pier.hatches.iter().enumerate() {
            if carts && hatch.is_here {
                self.join(hatch, pier, &trunks);
            } else if carts {
                self.cart(hatch, ends, bottom, index as i16);
            } else if hatch.is_here {
                self.long_way_round(hatch, &trunks, bottom + 1 + index as i16);
            }
        }
    }

    /// In front of the first gate, where there is room to wait behind it. It takes what the label of a bar offers.
    fn bars(&mut self, trunks: &[Trunk], first: i16, warm: u32) {
        let east = trunks.iter().filter(|trunk| trunk.dir == Dir::East);
        let steps = (0..).map(|later| WARMEST.min(warm + 20 * later));
        for (trunk, warm) in east.zip(steps) {
            let cell = Cell::new(first - 1, trunk.row);
            let is_straight = trunk.start < cell.x;
            if is_straight {
                let bar = PartSpec::new(PartKind::HoldBar, cell, Dir::East);
                self.canvas.put(PartSpec { config: Config::Hold(Until::Fuse(warm)), ..bar });
            }
        }
    }

    /// From the yards to where the main belts start.
    fn lead_in(&mut self, ends: &[End], top: i16, first: i16, carts: bool) -> Vec<Trunk> {
        let (belt, count) = (self.belt, ends.len() as i16);
        let west = ends.iter().filter(|end| end.dir == Dir::East).map(|end| end.cell.x).max();
        let east = ends.iter().filter(|end| end.dir == Dir::West).map(|end| end.cell.x).min();
        let mut trunks = Vec::new();
        for (index, End { cell: end, dir, .. }) in ends.iter().enumerate() {
            let index = index as i16;
            let row = top + index;
            let (start, way) = match dir {
                // The yards reach past the first gate: up, back west, and up again.
                Dir::East if west.is_some_and(|west| west + count >= first) => {
                    let column = west.unwrap_or(end.x) + 1 + index;
                    let (start, around) = (first - count + index, top + count + 1 + index);
                    let way = [(end.x, end.y), (column, end.y), (column, around)];
                    (start, [&way[..], &[(start, around), (start, row)]].concat())
                }
                Dir::East => {
                    let column = west.unwrap_or(end.x) + 1 + index;
                    (column, vec![(end.x, end.y), (column, end.y), (column, row)])
                }
                Dir::West if carts => {
                    let column = east.unwrap_or(end.x) - 1 - index;
                    (column, vec![(end.x, end.y), (column, end.y), (column, row)])
                }
                // To the start of the main belt, wherever the hall is.
                Dir::West => {
                    let (column, around) = (first - 3 - index, top + count + 3);
                    let way = [(end.x, end.y), (end.x - 1, end.y), (end.x - 1, around)];
                    (column, [&way[..], &[(column, around), (column, row)]].concat())
                }
                _ => {
                    let (row, column) = (top + count - 1 - index, first - 1 - index);
                    let back = top + count + index;
                    let way = [(end.x, end.y), (end.x, back), (column, back), (column, row)];
                    self.canvas.lay(belt, &way);
                    trunks.push(Trunk { row, dir: Dir::East, start: column });
                    continue;
                }
            };
            self.canvas.lay(belt, &way);
            let dir = if carts { *dir } else { Dir::East };
            trunks.push(Trunk { row, dir, start });
        }
        trunks
    }

    /// Connecting bags get on the first belt that runs towards their gate.
    fn join(&mut self, hatch: &Hatch, pier: &Pier, trunks: &[Trunk]) {
        let belt = self.belt;
        self.canvas.put(PartSpec::new(PartKind::Reader, Cell::new(hatch.x, 1), Dir::South));
        let first = trunks.iter().find(|trunk| trunk.dir == Dir::East);
        let back = trunks.iter().rev().find(|trunk| trunk.dir == Dir::West);
        let (Some(first), Some(back)) = (first, back.or(first)) else { return };
        self.canvas.lay(belt, &[(hatch.x, 2), (hatch.x, back.row)]);
        if back.dir == Dir::East {
            return;
        }
        let gates = pier.gates.iter().filter(|(_, x)| *x > hatch.x);
        let stands: Vec<u8> = gates.map(|(stand, _)| *stand).collect();
        let rule = if self.by_gate {
            Rule::gates(stands)
        } else {
            let goes_east = |id: &&u8| stands.contains(&self.world.flights.get(**id).stand);
            Rule::flights(hatch.flights.iter().filter(goes_east).copied().collect())
        };
        let door = PartSpec::new(PartKind::Diverter, Cell::new(hatch.x, 2), Dir::South);
        self.canvas.put(door.mirrored(true).with_rule(rule));
        let way = [(hatch.x + 1, 2), (hatch.x + 1, first.row)];
        self.canvas.lay(belt, &way);
    }

    /// Connecting bags fly over everything to the start of the lowest main belt.
    fn cart(&mut self, hatch: &Hatch, ends: &[End], bottom: i16, index: i16) {
        let belt = self.belt;
        self.canvas.put(PartSpec::new(PartKind::Reader, Cell::new(hatch.x, 1), Dir::South));
        let is_south = ends.iter().all(|end| end.dir == Dir::North);
        let (goal, row) = if is_south {
            let last = ends.iter().map(|end| end.cell.x).max().unwrap_or(0);
            (last - 1 - index, bottom + ends.len() as i16)
        } else {
            let west = ends.iter().filter(|end| end.dir == Dir::East);
            let halls = west.clone().count() as i16;
            let last = west.map(|end| end.cell.x).max().unwrap_or(0);
            (last + halls + 1 + index, TRUNK_ROW + halls)
        };
        let start = if is_south { row + 1 } else { bottom + 1 };
        let to = Cell::new(goal, row + 1);
        if hatch.is_here {
            self.canvas.lay(belt, &[(hatch.x, 2), (hatch.x, start)]);
        }
        let from = Cell::new(hatch.x, start);
        let pair = planner::cart(from, to, 0).into_iter().map(|station| {
            let dir = if station.kind == PartKind::CartStart { Dir::South } else { Dir::North };
            PartSpec { dir, ..station }
        });
        self.canvas.extend(pair);
    }

    /// What a comb does with bags from the apron: back to the start on a belt of their own.
    fn long_way_round(&mut self, hatch: &Hatch, trunks: &[Trunk], row: i16) {
        let Some(trunk) = trunks.last() else { return };
        self.canvas.put(PartSpec::new(PartKind::Reader, Cell::new(hatch.x, 1), Dir::South));
        let before = trunk.start - 1;
        let way = [
            (hatch.x, 2),
            (hatch.x, row),
            (before, row),
            (before, trunk.row),
            (trunk.start, trunk.row),
        ];
        self.canvas.lay(self.belt, &way);
    }
}
