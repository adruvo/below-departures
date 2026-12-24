//! The floor plan: which part stands on which cell, and who can hand bags to whom.

use std::collections::HashSet;

use crate::content::Airport;
use crate::grid::{Cell, Dir};
use crate::line::NO_LINE;
use crate::node::NodeState;
use crate::part::{PartId, PartKind, PartSpec, Port, SLOTS};
use crate::units::{SPEED_BELT, SPEED_EXPRESS, SPEED_FAST};

/// How far a machine looks for the belt whose speed it takes over.
const SPEED_LOOKUP: usize = 64;

#[derive(Clone, Debug)]
pub struct Part {
    pub spec: PartSpec,
    /// Lines that run through each lane of the part, [`NO_LINE`] where there is none.
    pub lines: [u32; SLOTS],
    pub node: NodeState,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Ground {
    /// Rock and columns, never usable.
    Solid,
    /// Usable once parcel `.0` is bought.
    Parcel(u8),
}

#[derive(Clone, Debug)]
pub struct Layout {
    width: i16,
    height: i16,
    floors: u8,
    ground: Vec<Ground>,
    owned: Vec<bool>,
    warm: Vec<bool>,
    low: Vec<bool>,
    tunnel: Vec<bool>,
    /// Ground behind tape and machines with a day off, see [`Layout::is_still`].
    taped: Vec<bool>,
    rests: Vec<PartKind>,
    cells: Vec<Option<PartId>>,
    parts: Vec<Option<Part>>,
    free: Vec<PartId>,
}

impl Layout {
    pub fn new(airport: &Airport) -> Self {
        let (width, height) = airport.size;
        let size = width as usize * height as usize * airport.floors as usize;
        let mut layout = Self {
            width,
            height,
            floors: airport.floors,
            ground: vec![Ground::Solid; size],
            owned: airport.parcels.iter().map(|parcel| parcel.cost == 0).collect(),
            warm: vec![false; size],
            low: vec![false; size],
            tunnel: vec![false; size],
            taped: Vec::new(),
            rests: Vec::new(),
            cells: vec![None; size],
            parts: Vec::new(),
            free: Vec::new(),
        };
        for (id, parcel) in airport.parcels.iter().enumerate() {
            for cell in parcel.area.cells() {
                if let Some(index) = layout.index(cell) {
                    layout.ground[index] = Ground::Parcel(id as u8);
                }
            }
        }
        for cell in airport.solid.iter().chain(&airport.tunnels).flat_map(|area| area.cells()) {
            if let Some(index) = layout.index(cell) {
                layout.ground[index] = Ground::Solid;
            }
        }
        for cell in airport.low.iter().flat_map(|area| area.cells()) {
            if let Some(index) = layout.index(cell) {
                layout.low[index] = true;
            }
        }
        for cell in airport.tunnels.iter().flat_map(|area| area.cells()) {
            if let Some(index) = layout.index(cell) {
                layout.tunnel[index] = true;
            }
        }
        for cell in airport.warm.iter().flat_map(|area| area.cells()) {
            if let Some(index) = layout.index(cell) {
                layout.warm[index] = true;
            }
        }
        layout.take_a_day_off(airport);
        layout
    }

    /// Puts up the tape of tomorrow and takes down that of today.
    pub(crate) fn take_a_day_off(&mut self, airport: &Airport) {
        self.taped = vec![false; if airport.tape.is_empty() { 0 } else { self.ground.len() }];
        for cell in airport.tape.iter().flat_map(|area| area.cells()) {
            if let Some(index) = self.index(cell) {
                self.taped[index] = true;
            }
        }
        self.rests.clone_from(&airport.rests);
    }

    /// The road at `index` goes below the floor: its fields belong to the land around them.
    pub(crate) fn cover_tunnel(&mut self, airport: &Airport, index: usize) {
        for cell in airport.tunnels[index].cells() {
            let parcel = airport.parcels.iter().rposition(|parcel| parcel.area.contains(cell));
            let Some((index, parcel)) = self.index(cell).zip(parcel) else { continue };
            self.tunnel[index] = false;
            let is_rock = airport.solid.iter().any(|area| area.contains(cell));
            self.ground[index] = if is_rock { Ground::Solid } else { Ground::Parcel(parcel as u8) };
        }
    }

    /// The pipes at `index` are gone.
    pub(crate) fn raise_ceiling(&mut self, airport: &Airport, index: usize) {
        for cell in airport.low[index].cells() {
            if let Some(index) = self.index(cell) {
                self.low[index] = false;
            }
        }
    }

    pub fn size(&self) -> (i16, i16) {
        (self.width, self.height)
    }

    pub fn floors(&self) -> u8 {
        self.floors
    }

    /// Place of a cell in lists over all cells: the lower floor row by row, then the upper one.
    pub fn index(&self, cell: Cell) -> Option<usize> {
        let (x, y) = (cell.x, cell.downstairs().y);
        let inside = x >= 0 && y >= 0 && x < self.width && y < self.height;
        let exists = !cell.is_upstairs() || self.floors > 1;
        let above = if cell.is_upstairs() { self.height as usize } else { 0 };
        (inside && exists).then(|| (above + y as usize) * self.width as usize + x as usize)
    }

    /// The cell at a place of such a list.
    pub fn cell_at(&self, index: usize) -> Cell {
        let (width, height) = (self.width as usize, self.height as usize);
        let cell = Cell::new((index % width) as i16, (index / width % height) as i16);
        if index < width * height { cell } else { cell.other_floor() }
    }

    /// How many cells there are on all floors.
    pub fn cell_count(&self) -> usize {
        self.cells.len()
    }

    /// The player owns the ground here, it is not solid, and nobody has taped it off.
    pub fn is_usable(&self, cell: Cell) -> bool {
        self.is_ground(cell) && !self.is_taped(cell)
    }

    /// Nothing new is built here today. What stands here stands still.
    pub fn is_taped(&self, cell: Cell) -> bool {
        !self.taped.is_empty() && self.index(cell).is_some_and(|index| self.taped[index])
    }

    /// Whether every machine runs today.
    pub(crate) fn is_all_running(&self) -> bool {
        self.taped.is_empty() && self.rests.is_empty()
    }

    /// Whether the part on a cell stands still for the whole day.
    pub fn is_still(&self, cell: Cell) -> bool {
        if self.is_all_running() {
            return false;
        }
        let rests = |part: &Part| {
            self.rests.contains(&part.spec.kind)
                || part.spec.cells().any(|cell| self.is_taped(cell))
        };
        self.part_at(cell).is_some_and(rests)
    }

    /// The player owns the ground here and it is not solid.
    pub fn is_ground(&self, cell: Cell) -> bool {
        self.index(cell).is_some_and(|index| match self.ground[index] {
            Ground::Solid => false,
            Ground::Parcel(id) => self.owned[id as usize],
        })
    }

    /// A pillar or a wall stands here.
    pub fn is_solid(&self, cell: Cell) -> bool {
        self.index(cell).is_some_and(|index| matches!(self.ground[index], Ground::Solid))
    }

    /// Tractors drive here.
    pub fn is_tunnel(&self, cell: Cell) -> bool {
        self.index(cell).is_some_and(|index| self.tunnel[index])
    }

    /// A heated grate is in the floor here.
    pub fn is_warm(&self, cell: Cell) -> bool {
        self.index(cell).is_some_and(|index| self.warm[index])
    }

    /// Pipes hang so low here that nothing high fits.
    pub fn is_low(&self, cell: Cell) -> bool {
        self.index(cell).is_some_and(|index| self.low[index])
    }

    /// Per cell: 1 where pipes hang low.
    pub fn low_codes(&self) -> Vec<u8> {
        self.low.iter().map(|low| u8::from(*low)).collect()
    }

    /// How many parts of a kind there are.
    pub fn count(&self, kind: PartKind) -> u32 {
        self.iter().filter(|(_, part)| part.spec.kind == kind).count() as u32
    }

    /// Per cell: 1 with a heated grate.
    pub fn warm_codes(&self) -> Vec<u8> {
        self.warm.iter().map(|warm| u8::from(*warm)).collect()
    }

    /// Per cell: 0 solid, 1 for sale, 2 usable.
    pub fn ground_codes(&self) -> Vec<u8> {
        self.ground
            .iter()
            .map(|ground| match ground {
                Ground::Solid => 0,
                Ground::Parcel(id) => 1 + u8::from(self.owned[*id as usize]),
            })
            .collect()
    }

    pub fn owns_parcel(&self, id: usize) -> bool {
        self.owned.get(id).copied().unwrap_or(false)
    }

    pub fn own_parcel(&mut self, id: usize) {
        self.owned[id] = true;
    }

    pub fn owned_parcels(&self) -> &[bool] {
        &self.owned
    }

    pub fn at(&self, cell: Cell) -> Option<PartId> {
        self.index(cell).and_then(|index| self.cells[index])
    }

    pub fn part(&self, id: PartId) -> &Part {
        self.parts[id as usize].as_ref().expect("part ids in the grid are alive")
    }

    pub fn part_mut(&mut self, id: PartId) -> &mut Part {
        self.parts[id as usize].as_mut().expect("part ids in the grid are alive")
    }

    pub fn part_at(&self, cell: Cell) -> Option<&Part> {
        self.at(cell).map(|id| self.part(id))
    }

    pub fn kind_at(&self, cell: Cell) -> Option<PartKind> {
        self.part_at(cell).map(|part| part.spec.kind)
    }

    pub fn part_count(&self) -> usize {
        self.iter().count()
    }

    pub fn iter(&self) -> impl Iterator<Item = (PartId, &Part)> {
        self.parts
            .iter()
            .enumerate()
            .filter_map(|(id, part)| part.as_ref().map(|part| (id as PartId, part)))
    }

    /// First cell and the cell behind the last one of everything the player built, seen from
    /// above: both floors in one.
    pub fn built_bounds(&self) -> (Cell, Cell) {
        let built = self.iter().filter(|(_, part)| !part.spec.kind.is_fixed());
        let mut cells = built.flat_map(|(_, part)| part.spec.cells()).map(Cell::downstairs);
        let Some(first) = cells.next() else { return Default::default() };
        let (from, to) = cells.fold((first, first), |(from, to), cell| {
            let low = Cell::new(from.x.min(cell.x), from.y.min(cell.y));
            (low, Cell::new(to.x.max(cell.x), to.y.max(cell.y)))
        });
        (from, Cell::new(to.x + 1, to.y + 1))
    }

    /// Parts sorted by cell: the same order for the same plan, however it was built.
    pub fn sorted_ids(&self) -> Vec<PartId> {
        let mut ids: Vec<PartId> = self.iter().map(|(id, _)| id).collect();
        ids.sort_unstable_by_key(|id| self.part(*id).spec.cell);
        ids
    }

    pub fn place(&mut self, spec: PartSpec) -> PartId {
        let part = Part { spec, lines: [NO_LINE; SLOTS], node: NodeState::default() };
        let id = self.free.pop().unwrap_or_else(|| {
            self.parts.push(None);
            self.parts.len() as PartId - 1
        });
        for cell in part.spec.cells() {
            let index = self.index(cell).expect("placement was checked");
            debug_assert!(self.cells[index].is_none());
            self.cells[index] = Some(id);
        }
        self.parts[id as usize] = Some(part);
        id
    }

    pub fn remove(&mut self, id: PartId) -> Part {
        let part = self.parts[id as usize].take().expect("part ids in the grid are alive");
        for cell in part.spec.cells() {
            let index = self.index(cell).expect("placed parts are inside");
            self.cells[index] = None;
        }
        self.free.push(id);
        part
    }

    /// The part that hands bags to `port`, with the lane they come from.
    pub fn feeder(&self, port: Port) -> Option<(PartId, Port)> {
        self.partner(port, |spec| spec.exits())
    }

    /// The part that takes bags from `port`, with the lane they go to.
    pub fn taker(&self, port: Port) -> Option<(PartId, Port)> {
        self.partner(port, |spec| spec.entries())
    }

    fn partner(&self, port: Port, ports: fn(&PartSpec) -> Vec<Port>) -> Option<(PartId, Port)> {
        let cell = port.cell.step(port.side);
        let id = self.at(cell)?;
        ports(&self.part(id).spec)
            .into_iter()
            .find(|other| other.cell == cell && other.side == port.side.back())
            .map(|other| (id, other))
    }

    /// Speed of the lanes of a part. Belts have their own, machines run with the belt that
    /// feeds them, and machines at the start of everything run with the belt they feed.
    pub fn speed(&self, id: PartId) -> i32 {
        let mut current = id;
        let mut upstream = true;
        for _ in 0..SPEED_LOOKUP {
            let spec = &self.part(current).spec;
            match spec.kind {
                PartKind::Belt => return SPEED_BELT,
                PartKind::FastBelt => return SPEED_FAST,
                PartKind::ExpressBelt => return SPEED_EXPRESS,
                PartKind::Source | PartKind::Hatch | PartKind::SorterExit | PartKind::CartEnd => {
                    upstream = false;
                }
                _ => {}
            }
            let next = if upstream {
                spec.entries().first().and_then(|port| self.feeder(*port))
            } else {
                spec.exits().first().and_then(|port| self.taker(*port))
            };
            match next {
                Some((next, _)) => current = next,
                None => return SPEED_BELT,
            }
        }
        SPEED_BELT
    }

    /// Parts whose lanes may change when something on `cells` changed: whatever touches them,
    /// and the groups of machines behind that share one speed.
    pub fn affected(&self, cells: &[Cell]) -> Vec<PartId> {
        let mut found: Vec<PartId> = Vec::new();
        for cell in cells {
            let around = Dir::ALL.into_iter().map(|dir| cell.step(dir));
            for near in std::iter::once(*cell).chain(around) {
                found.extend(self.at(near));
            }
        }
        found.sort_unstable();
        found.dedup();
        let mut seen: HashSet<PartId> = found.iter().copied().collect();
        let mut next = 0;
        while next < found.len() {
            let spec = &self.part(found[next]).spec;
            next += 1;
            if spec.kind.is_belt() {
                continue;
            }
            let before = spec.entries().into_iter().filter_map(|port| self.feeder(port));
            let after = spec.exits().into_iter().filter_map(|port| self.taker(port));
            for (near, _) in before.chain(after) {
                if seen.insert(near) {
                    found.push(near);
                }
            }
        }
        found
    }
}
