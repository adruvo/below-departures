//! Belts from one place to another, and what is left of a machine without the parts nobody needs.

use std::cmp::Reverse;
use std::collections::{BTreeMap, BTreeSet, BinaryHeap};

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::rng::Rng;

use super::{DIRS, Plan};
use crate::boards::table::Machine;

impl Plan<'_> {
    /// Belts from somewhere on the machine to somewhere else.
    pub(super) fn lay_a_way(&mut self, rng: &mut Rng) {
        let layout = &self.world().layout;
        let fixed: Vec<PartSpec> = layout
            .iter()
            .filter(|(_, part)| part.spec.kind.is_fixed())
            .map(|(_, part)| part.spec.clone())
            .collect();
        let mut starts: Vec<(Cell, Dir)> = Vec::new();
        let mut goals: Vec<Cell> = Vec::new();
        for spec in self.parts.values().cloned().chain(fixed.clone()) {
            starts.extend(spec.exits().iter().map(|port| (port.cell.step(port.side), port.side)));
            if spec.kind.is_belt() {
                goals.push(spec.cell);
            } else {
                goals.extend(spec.entries().iter().map(|port| port.cell));
            }
        }
        if starts.is_empty() || goals.is_empty() {
            return;
        }
        let is_whole = rng.percent(40);
        let halls = |spec: &&PartSpec| spec.kind.is_fixed() && spec.kind != PartKind::Chute;
        let gates = |spec: &&PartSpec| spec.kind == PartKind::Chute;
        let (start, dir) = if is_whole {
            let spec = pick(&fixed.iter().filter(halls).collect::<Vec<_>>(), rng);
            (spec.cell.step(spec.dir), spec.dir)
        } else {
            starts[rng.below(starts.len() as u32) as usize]
        };
        let goal = if is_whole {
            pick(&fixed.iter().filter(gates).collect::<Vec<_>>(), rng).cell
        } else {
            goals[rng.below(goals.len() as u32) as usize]
        };
        let kinds = self.belts();
        if kinds.is_empty() {
            return;
        }
        let kind = kinds[rng.below(kinds.len() as u32) as usize];
        let has_crossing = self.table.content().airport.parts.contains(&PartKind::Crossing);
        let Some(way) = self.way(start, dir, goal, has_crossing, rng) else { return };
        for (index, (cell, dir)) in way.iter().enumerate() {
            let below = self.parts.get(cell).filter(|part| part.kind.is_belt()).cloned();
            let came = if index > 0 { way[index - 1].1 } else { *dir };
            let crossed = below.filter(|below| {
                came == *dir && below.dir != *dir && below.dir != dir.back() && has_crossing
            });
            match crossed {
                Some(below) if rng.percent(80) => {
                    let spec = PartSpec::new(PartKind::Crossing, *cell, below.dir);
                    self.put(spec.mirrored(*dir == below.dir.left()));
                }
                _ => self.put(PartSpec::new(kind, *cell, *dir)),
            }
        }
    }

    /// The cheapest way that ends before `goal`, on a map where every field costs a little of what chance says.
    fn way(
        &self,
        start: Cell,
        came: Dir,
        goal: Cell,
        may_cross: bool,
        rng: &mut Rng,
    ) -> Option<Vec<(Cell, Dir)>> {
        let layout = &self.world().layout;
        let wild = [1, 6, 25][rng.below(3) as usize];
        let detour = [30, 30, 400][rng.below(3) as usize];
        let mut price: BTreeMap<Cell, u32> = BTreeMap::new();
        let mut from: BTreeMap<Cell, (Cell, Dir)> = BTreeMap::new();
        let mut open = BinaryHeap::from([(Reverse(0_u32), start, came)]);
        let mut spent: BTreeMap<Cell, u32> = BTreeMap::from([(start, 0)]);
        while let Some((Reverse(cost), cell, came)) = open.pop() {
            if cell == goal {
                break;
            }
            let is_mine = self.over(cell).is_some();
            let is_ground = layout.is_usable(cell)
                && !layout.is_tunnel(cell)
                && layout.kind_at(cell).is_none_or(|kind| !kind.is_fixed());
            if !is_ground {
                continue;
            }
            for dir in DIRS.into_iter().filter(|dir| *dir != came.back()) {
                // Straight on is the only way over a belt.
                if is_mine && may_cross && dir != came && cell != start {
                    continue;
                }
                let next = cell.step(dir);
                let toll = *price.entry(next).or_insert_with(|| 10 + rng.below(10 * wild));
                let over = if self.over(next).is_some() && next != goal { detour } else { 0 };
                let sum = cost + toll + over;
                if spent.get(&next).is_none_or(|known| sum < *known) {
                    spent.insert(next, sum);
                    from.insert(next, (cell, dir));
                    open.push((Reverse(sum), next, dir));
                }
            }
        }
        let mut way = Vec::new();
        let mut cell = goal;
        while cell != start {
            let (before, dir) = *from.get(&cell)?;
            way.push((before, dir));
            cell = before;
            if way.len() > 400 {
                return None;
            }
        }
        way.reverse();
        Some(way)
    }

    /// Without what no bag comes to, or never gets away from.
    pub(super) fn prune(&mut self) {
        let machine = Machine { parts: self.parts.values().cloned().collect(), gates: Vec::new() };
        let Ok(world) = self.table.with(&machine) else { return };
        let layout = &world.layout;
        let ids = layout.sorted_ids();
        let fixed = |id: &u32| layout.part(*id).spec.kind.is_fixed();
        let mut takers: BTreeMap<u32, Vec<u32>> = BTreeMap::new();
        let mut feeders: BTreeMap<u32, Vec<u32>> = BTreeMap::new();
        for id in &ids {
            let spec = &layout.part(*id).spec;
            let mut next: Vec<u32> =
                spec.exits().into_iter().filter_map(|port| Some(layout.taker(port)?.0)).collect();
            if spec.kind == PartKind::CartStart {
                next.extend(spec.partner().and_then(|cell| layout.at(cell)));
            }
            // Trays go round, wherever they are entered.
            for other in next {
                takers.entry(*id).or_default().push(other);
                feeders.entry(other).or_default().push(*id);
            }
        }
        let has_ring = ids.iter().any(|id| layout.part(*id).spec.kind.is_track());
        if has_ring {
            return;
        }
        let begins = |id: &u32| fixed(id) && layout.part(*id).spec.kind != PartKind::Chute;
        let seen = spread(ids.iter().copied().filter(begins).collect(), &takers);
        let ends = |id: &u32| layout.part(*id).spec.kind == PartKind::Chute;
        let useful = spread(ids.iter().copied().filter(ends).collect(), &feeders);
        for id in
            ids.into_iter().filter(|id| !fixed(id) && !(seen.contains(id) && useful.contains(id)))
        {
            self.parts.remove(&layout.part(id).spec.cell);
        }
    }
}

fn pick<'a>(from: &[&'a PartSpec], rng: &mut Rng) -> &'a PartSpec {
    from[rng.below(from.len() as u32) as usize]
}

fn spread(first: Vec<u32>, links: &BTreeMap<u32, Vec<u32>>) -> BTreeSet<u32> {
    let mut seen: BTreeSet<u32> = first.iter().copied().collect();
    let mut todo = first;
    while let Some(id) = todo.pop() {
        for next in links.get(&id).into_iter().flatten() {
            if seen.insert(*next) {
                todo.push(*next);
            }
        }
    }
    seen
}
