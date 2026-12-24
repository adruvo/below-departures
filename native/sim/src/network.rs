//! All lines and rings of a floor plan, rebuilt only around the cells that changed.
//!
//! What is built depends on the plan alone, never on the way it was edited: lines are identified
//! by where they start, and they move in an order that is computed from the plan.

use std::collections::{BTreeMap, HashMap};

use crate::bag::{BagId, Bags};
use crate::content::Content;
use crate::grid::Cell;
use crate::layout::Layout;
use crate::line::{LaneRef, Line, LineEnd, LineId, NO_LINE};
use crate::part::{PartId, PartKind, PartSpec, SLOTS, Slot};
use crate::ring::{self, Ring};
use crate::shape::{self, Lane};

#[derive(Clone, Debug, Default)]
pub struct Network {
    lines: Vec<Option<Line>>,
    free: Vec<LineId>,
    /// Lines in the order they move: whatever takes bags moves before whoever hands them over.
    pub order: Vec<LineId>,
    pub rings: Vec<Ring>,
    /// Machines with bags inside, sorted by cell.
    pub keepers: Vec<PartId>,
    /// Signs that look at the way ahead, sorted by cell.
    pub watchers: Vec<PartId>,
}

/// Everything taken apart around an edit, waiting to be put together again.
#[derive(Debug, Default)]
pub struct Loose {
    bags: Vec<LooseBag>,
    /// Parts whose lanes are not in a line now.
    cells: Vec<Cell>,
    /// Lines that may come back unchanged: length, moving, travel.
    known: HashMap<(Cell, Slot), (i32, bool, i64)>,
}

#[derive(Debug)]
struct LooseBag {
    bag: BagId,
    cell: Cell,
    slot: Slot,
    /// Position of the front inside the lane, and the length of that lane.
    at: i32,
    length: i32,
    /// Way through the part in thousandths: 0 at the way in, 2000 at the way out.
    progress: i32,
}

impl Network {
    pub fn line(&self, id: LineId) -> &Line {
        self.lines[id as usize].as_ref().expect("line ids in parts are alive")
    }

    pub fn line_mut(&mut self, id: LineId) -> &mut Line {
        self.lines[id as usize].as_mut().expect("line ids in parts are alive")
    }

    pub fn get(&self, id: LineId) -> Option<&Line> {
        self.lines.get(id as usize).and_then(Option::as_ref)
    }

    pub fn iter(&self) -> impl Iterator<Item = (LineId, &Line)> {
        self.lines
            .iter()
            .enumerate()
            .filter_map(|(id, line)| line.as_ref().map(|line| (id as LineId, line)))
    }

    /// Highest line id in use plus one.
    pub fn capacity(&self) -> usize {
        self.lines.len()
    }

    /// Takes the lines through `parts` apart. Call before and after the plan changes.
    pub fn dissolve(&mut self, layout: &mut Layout, parts: &[PartId], loose: &mut Loose) {
        for part in parts {
            loose.cells.push(layout.part(*part).spec.cell);
            for slot in 0..SLOTS {
                let id = layout.part(*part).lines[slot];
                if id != NO_LINE {
                    self.dissolve_line(layout, id, loose);
                }
            }
        }
    }

    fn dissolve_line(&mut self, layout: &mut Layout, id: LineId, loose: &mut Loose) {
        let line = self.lines[id as usize].take().expect("line ids in parts are alive");
        self.free.push(id);
        loose.known.insert(line.key(), (line.length, line.moving, line.travel));
        for (item, front) in line.fronts() {
            let lane = line.lane_at(front - 1);
            let at = front - lane.start;
            let (from, span) = progress_span(lane.enters, lane.leaves);
            loose.bags.push(LooseBag {
                bag: item.bag,
                cell: lane.cell,
                slot: lane.slot,
                at,
                length: lane.length,
                progress: (from + at * span / lane.length).max(1),
            });
        }
        for lane in &line.lanes {
            loose.cells.push(lane.cell);
            layout.part_mut(lane.part).lines[lane.slot] = NO_LINE;
        }
    }

    /// Builds the missing lines, puts the bags back and links everything up again.
    /// Returns the bags that have no belt under them any more.
    pub fn assemble(
        &mut self,
        layout: &mut Layout,
        bags: &Bags,
        content: &Content,
        mut loose: Loose,
    ) -> Vec<BagId> {
        loose.cells.sort_unstable();
        loose.cells.dedup();
        let parts: Vec<PartId> = loose
            .cells
            .iter()
            .filter_map(|cell| layout.at(*cell).filter(|id| layout.part(*id).spec.cell == *cell))
            .collect();
        self.trace(layout, content, &parts, &loose.known);
        let mut homeless = self.put_back(layout, bags, content, loose.bags);
        self.link(layout);
        self.sort(layout);
        homeless.extend(self.rebuild_rings(layout));
        let keepers = layout.iter().filter(|(_, part)| part.spec.kind.keeps_bags());
        self.keepers = keepers.map(|(id, _)| id).collect();
        self.keepers.sort_unstable_by_key(|id| layout.part(*id).spec.cell);
        self.look_for_watchers(layout);
        homeless
    }

    /// Finds the signs whose rule waits for a full way ahead. Call when a rule changes.
    pub fn look_for_watchers(&mut self, layout: &Layout) {
        let watches = |spec: &PartSpec| spec.rule().is_some_and(|rule| rule.full);
        let watchers = layout.iter().filter(|(_, part)| watches(&part.spec));
        self.watchers = watchers.map(|(id, _)| id).collect();
        self.watchers.sort_unstable_by_key(|id| layout.part(*id).spec.cell);
    }

    fn trace(
        &mut self,
        layout: &mut Layout,
        content: &Content,
        parts: &[PartId],
        known: &HashMap<(Cell, Slot), (i32, bool, i64)>,
    ) {
        let mut pieces: Vec<OpenLane> = Vec::new();
        let mut by_exit: HashMap<(PartId, Slot), usize> = HashMap::new();
        for part in parts {
            let speed = layout.speed(*part);
            for lane in shape::lanes(layout, *part) {
                if layout.part(*part).lines[lane.slot] == NO_LINE {
                    if let Some(exit) = lane.exit {
                        by_exit.insert((*part, exit.slot), pieces.len());
                    }
                    pieces.push(OpenLane { part: *part, lane, speed, before: None, after: None });
                }
            }
        }
        for index in 0..pieces.len() {
            let before = pieces[index]
                .lane
                .entry
                .and_then(|port| layout.feeder(port))
                .and_then(|(part, port)| by_exit.get(&(part, port.slot)).copied())
                .filter(|before| pieces[*before].speed == pieces[index].speed);
            pieces[index].before = before;
            if let Some(before) = before {
                pieces[before].after = Some(index);
            }
        }
        let mut used = vec![false; pieces.len()];
        let starts: Vec<usize> =
            (0..pieces.len()).filter(|index| pieces[*index].before.is_none()).collect();
        // Whatever is left after the open chains is a closed ring of belts. Pieces are sorted
        // by cell, so a ring starts at its first cell.
        for start in starts.into_iter().chain(0..pieces.len()) {
            if used[start] {
                continue;
            }
            let mut chain = Vec::new();
            let mut next = Some(start);
            while let Some(index) = next.filter(|index| !used[*index]) {
                used[index] = true;
                chain.push(index);
                next = pieces[index].after;
            }
            self.add_line(layout, content, &pieces, &chain, known);
        }
    }

    fn add_line(
        &mut self,
        layout: &mut Layout,
        content: &Content,
        pieces: &[OpenLane],
        chain: &[usize],
        known: &HashMap<(Cell, Slot), (i32, bool, i64)>,
    ) {
        let id = self.free.pop().unwrap_or_else(|| {
            self.lines.push(None);
            self.lines.len() as LineId - 1
        });
        let mut lanes = Vec::with_capacity(chain.len());
        let mut forms = Vec::with_capacity(chain.len());
        let mut start = 0;
        let (mut power, mut warmth) = (0, 0);
        for index in chain {
            let OpenLane { part, lane, .. } = &pieces[*index];
            let spec = &layout.part(*part).spec;
            let cell = spec.cell;
            // Machines that keep bags work even when their belt stands.
            if lane.entry.is_some() && !spec.kind.keeps_bags() {
                power += content.part(spec.kind).energy;
                if content.airport.cold && spec.kind == PartKind::Store {
                    warmth += content.part(spec.kind).energy;
                }
            }
            lanes.push(LaneRef {
                part: *part,
                cell,
                slot: lane.slot,
                start,
                length: lane.length(),
                enters: lane.entry.is_some(),
                leaves: lane.exit.is_some(),
            });
            layout.part_mut(*part).lines[lane.slot] = id;
            for piece in &lane.pieces {
                forms.push((start, *piece));
                start += piece.length;
            }
        }
        let curved = forms.iter().any(|(_, piece)| shape::is_curve(piece));
        let mut line = Line::new(lanes, forms, start, pieces[chain[0]].speed, curved);
        (line.power, line.warmth) = (power, warmth);
        let into_store =
            |lane: &&LaneRef| lane.enters && layout.part(lane.part).spec.kind == PartKind::Store;
        line.rack = line.lanes.iter().find(into_store).map(|lane| lane.start);
        if let Some((length, moving, travel)) = known.get(&line.key()) {
            line.travel = *travel;
            line.moving = *length != line.length || *moving;
        }
        self.lines[id as usize] = Some(line);
    }

    fn put_back(
        &mut self,
        layout: &Layout,
        bags: &Bags,
        content: &Content,
        loose: Vec<LooseBag>,
    ) -> Vec<BagId> {
        let mut homeless = Vec::new();
        let mut arrivals: BTreeMap<LineId, Vec<(i32, u32, BagId)>> = BTreeMap::new();
        for loose_bag in loose {
            match self.find_place(layout, &loose_bag) {
                Some((line, front)) => arrivals.entry(line).or_default().push((
                    front,
                    bags.get(loose_bag.bag).serial,
                    loose_bag.bag,
                )),
                None => homeless.push(loose_bag.bag),
            }
        }
        for (line, mut list) in arrivals {
            // Front bag first; of two bags in the same place the older one goes first.
            list.sort_unstable_by_key(|(front, serial, _)| (-front, *serial));
            let line = self.line_mut(line);
            for (front, _, bag) in list {
                if line.tail() < 0 {
                    homeless.push(bag);
                    continue;
                }
                let details = bags.get(bag);
                line.push(bag, details.length, front, content.bag(details.kind).nature);
            }
        }
        homeless
    }

    fn find_place(&self, layout: &Layout, bag: &LooseBag) -> Option<(LineId, i32)> {
        let part = layout.part(layout.at(bag.cell)?);
        if part.spec.cell != bag.cell {
            return None;
        }
        let lane_of = |slot: Slot| {
            let id = part.lines[slot];
            let line = self.get(id)?;
            let lane = line.lanes.iter().find(|lane| lane.cell == bag.cell && lane.slot == slot)?;
            Some((id, *lane))
        };
        if let Some((id, lane)) = lane_of(bag.slot).filter(|(_, lane)| lane.length == bag.length) {
            return Some((id, lane.start + bag.at));
        }
        (0..SLOTS).filter_map(lane_of).find_map(|(id, lane)| {
            let (from, span) = progress_span(lane.enters, lane.leaves);
            let inside = bag.progress > from && bag.progress <= from + span;
            inside.then(|| (id, lane.start + (bag.progress - from) * lane.length / span))
        })
    }

    fn link(&mut self, layout: &Layout) {
        let mut feeders: HashMap<LineId, LineId> = HashMap::new();
        for index in 0..self.lines.len() {
            let Some(line) = &self.lines[index] else { continue };
            let last = line.lanes[line.lanes.len() - 1];
            let end = if last.leaves {
                let spec = &layout.part(last.part).spec;
                spec.exits()
                    .into_iter()
                    .find(|port| last.enters || port.slot == last.slot)
                    .and_then(|port| layout.taker(port))
                    .map(|(taker, port)| layout.part(taker).lines[port.slot])
                    .filter(|next| *next != NO_LINE)
                    .map_or(LineEnd::Dead, LineEnd::Line)
            } else {
                LineEnd::Node(last.part)
            };
            for next in targets(layout, end) {
                feeders.entry(next).or_insert(index as LineId);
            }
            self.line_mut(index as LineId).end = end;
        }
        for index in 0..self.lines.len() {
            let Some(line) = &self.lines[index] else { continue };
            let from = self.get(line.from).map(|from| from.end);
            let linked = from.is_some_and(|end| targets(layout, end).any(|id| id == index as u32));
            if !linked {
                let feeder = feeders.get(&(index as LineId)).copied().unwrap_or(NO_LINE);
                self.line_mut(index as LineId).from = feeder;
            }
        }
    }

    /// Depth first over the way bags travel, from sorted starting points: takers come first.
    fn sort(&mut self, layout: &Layout) {
        let mut ids: Vec<LineId> = self.iter().map(|(id, _)| id).collect();
        ids.sort_unstable_by_key(|id| self.line(*id).key());
        let mut seen = vec![false; self.lines.len()];
        let mut order = Vec::with_capacity(ids.len());
        let mut stack: Vec<(LineId, usize)> = Vec::new();
        for root in ids {
            if !std::mem::replace(&mut seen[root as usize], true) {
                stack.push((root, 0));
            }
            while let Some((id, child)) = stack.last_mut() {
                match targets(layout, self.line(*id).end).nth(*child) {
                    Some(next) => {
                        *child += 1;
                        if !std::mem::replace(&mut seen[next as usize], true) {
                            stack.push((next, 0));
                        }
                    }
                    None => {
                        order.push(*id);
                        stack.pop();
                    }
                }
            }
        }
        self.order = order;
    }

    fn rebuild_rings(&mut self, layout: &Layout) -> Vec<BagId> {
        let mut trays = ring::trays_by_cell(&self.rings);
        self.rings = ring::find(layout);
        for ring in &mut self.rings {
            for (tile, tray) in ring.tiles.iter().zip(&mut ring.trays) {
                *tray = trays.remove(&tile.cell);
            }
        }
        trays.into_values().collect()
    }

    /// Every bag on a line or a tray.
    pub fn bags(&self) -> impl Iterator<Item = BagId> + '_ {
        let on_lines = self.iter().flat_map(|(_, line)| line.items().iter().map(|item| item.bag));
        on_lines.chain(self.rings.iter().flat_map(|ring| ring.trays.iter().flatten().copied()))
    }

    /// Takes every bag away. The belts stay.
    pub fn clear(&mut self) -> Vec<BagId> {
        let bags: Vec<BagId> = self.bags().collect();
        for line in self.lines.iter_mut().flatten() {
            while line.pop().is_some() {}
            line.moving = true;
        }
        for ring in &mut self.rings {
            ring.trays.iter_mut().for_each(|tray| *tray = None);
        }
        bags
    }
}

/// A lane that waits to become part of a line.
struct OpenLane {
    part: PartId,
    lane: Lane,
    speed: i32,
    before: Option<usize>,
    after: Option<usize>,
}

/// Lines that may take a bag from this line end.
pub fn targets(layout: &Layout, end: LineEnd) -> impl Iterator<Item = LineId> + use<> {
    let ids: [LineId; 3] = match end {
        LineEnd::Dead => [NO_LINE; 3],
        LineEnd::Line(next) => [next, NO_LINE, NO_LINE],
        LineEnd::Node(part) => {
            let lines = &layout.part(part).lines;
            [lines[3], lines[4], lines[5]]
        }
    };
    ids.into_iter().filter(|id| *id != NO_LINE)
}

/// Where a lane starts on the way through its part and how much of the way it covers.
fn progress_span(enters: bool, leaves: bool) -> (i32, i32) {
    match (enters, leaves) {
        (true, true) => (0, 2000),
        (true, false) => (0, 1000),
        (false, _) => (1000, 1000),
    }
}
