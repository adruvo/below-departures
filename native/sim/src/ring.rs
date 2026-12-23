//! Sorter loops: a closed ring of track tiles with one tray per tile. Every second tick all trays
//! enter the next tile, which is one rotation of a queue, not one update per tray.

use std::collections::{BTreeMap, HashSet, VecDeque};

use crate::bag::BagId;
use crate::grid::{Cell, Dir};
use crate::layout::Layout;
use crate::part::PartId;
use crate::units::{SPEED_TRAY, TILE};

/// Ticks between two rotations.
pub const TRAY_TICKS: u32 = (TILE / SPEED_TRAY) as u32;

#[derive(Clone, Debug)]
pub struct Ring {
    pub tiles: Vec<Tile>,
    /// Bag on the tray that is on each tile.
    pub trays: VecDeque<Option<BagId>>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Tile {
    pub cell: Cell,
    pub part: PartId,
    /// Side where the trays come in.
    pub from: Dir,
    /// Bags get on or off here.
    pub station: bool,
}

impl Ring {
    pub fn rotate(&mut self) {
        self.trays.rotate_right(1);
    }

    /// What it draws right now when every tile takes `tile`. All of its trays run as soon as one of
    /// them carries a bag.
    pub fn draw(&self, tile: u32) -> u32 {
        let runs = self.trays.iter().any(Option::is_some);
        if runs { tile * self.tiles.len() as u32 } else { 0 }
    }

    pub fn load(&self) -> usize {
        self.trays.iter().flatten().count()
    }
}

/// Bags on trays by tile, to put them back after the rings were rebuilt.
pub fn trays_by_cell(rings: &[Ring]) -> BTreeMap<Cell, BagId> {
    rings
        .iter()
        .flat_map(|ring| ring.tiles.iter().zip(&ring.trays))
        .filter_map(|(tile, tray)| tray.map(|bag| (tile.cell, bag)))
        .collect()
}

/// Finds all closed rings. Track that does not close is not in any ring and does not move.
pub fn find(layout: &Layout) -> Vec<Ring> {
    let mut done: HashSet<Cell> = HashSet::new();
    let mut rings = Vec::new();
    for id in layout.sorted_ids() {
        let part = layout.part(id);
        if !part.spec.kind.is_track() || done.contains(&part.spec.cell) {
            continue;
        }
        let mut walked: Vec<Cell> = Vec::new();
        let mut on_walk: HashSet<Cell> = HashSet::new();
        let mut cell = part.spec.cell;
        let closed_at = loop {
            if on_walk.contains(&cell) {
                break Some(cell);
            }
            if done.contains(&cell) {
                break None;
            }
            walked.push(cell);
            on_walk.insert(cell);
            match next(layout, cell) {
                Some(ahead) => cell = ahead,
                None => break None,
            }
        };
        if let Some(start) = closed_at {
            let first = walked.iter().position(|cell| *cell == start).unwrap_or(0);
            rings.push(build(layout, &walked[first..]));
        }
        done.extend(walked);
    }
    rings.sort_by_key(|ring| ring.tiles[0].cell);
    rings
}

fn next(layout: &Layout, cell: Cell) -> Option<Cell> {
    let dir = layout.part_at(cell)?.spec.dir;
    let ahead = layout.part_at(cell.step(dir))?;
    let takes = ahead.spec.kind.is_track() && ahead.spec.dir != dir.back();
    takes.then_some(ahead.spec.cell)
}

fn build(layout: &Layout, cycle: &[Cell]) -> Ring {
    let smallest = cycle.iter().enumerate().min_by_key(|(_, cell)| **cell).map_or(0, |(i, _)| i);
    let count = cycle.len();
    let tiles: Vec<Tile> = (0..count)
        .map(|index| {
            let cell = cycle[(smallest + index) % count];
            let before = cycle[(smallest + index + count - 1) % count];
            let part = layout.at(cell).expect("rings run over parts");
            let spec = &layout.part(part).spec;
            let feeds = spec.entries().into_iter().any(|port| layout.feeder(port).is_some());
            Tile {
                cell,
                part,
                from: cell.dir_to(before).unwrap_or(spec.dir.back()),
                station: feeds || spec.kind.has_rule(),
            }
        })
        .collect();
    Ring { trays: VecDeque::from(vec![None; count]), tiles }
}
