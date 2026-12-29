//! The real content and a small bare airport for the tests to build on.

use std::path::Path;
use std::sync::{Arc, LazyLock};

use sim::arrival::{Novelty, Setting};
use sim::content::index::Index;
use sim::content::{Content, FlightDef};
use sim::grid::{Area, Cell, Dir};
use sim::line::NO_LINE;
use sim::part::{PartKind, PartSpec};
use sim::rule::Rule;
use sim::world::{Time, World};
use sim::{Command, Event};

pub fn read(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    std::fs::read_to_string(root.join(path)).expect("content files exist")
}

/// Every airport of the career, in the order of `content/index.json`.
pub fn airports() -> impl Iterator<Item = &'static str> {
    static ALL: LazyLock<Vec<String>> = LazyLock::new(|| {
        let index = Index::read(&read("index.json")).expect("the index is valid");
        index.airports.into_iter().map(|airport| airport.id).collect()
    });
    ALL.iter().map(String::as_str)
}

pub fn content(airport: &str) -> Content {
    Content::read(airport, read).expect("content is valid")
}

/// Puddleton without its first belts, all parts unlocked, plenty of money, all land.
/// Two flights: PH with 26 bags at stand 0 (x 8), GG with 24 at stand 1 (x 16). Both come down
/// at (0, 5).
pub fn bare() -> Content {
    let mut content = content("puddleton");
    let airport = &mut content.airport;
    airport.built.clear();
    airport.most.clear();
    airport.solid.clear();
    airport.parcels[0].area = Area { x: 0, y: 0, w: airport.size.0, h: airport.size.1 };
    airport.parcels.truncate(1);
    airport.money = 1_000_000;
    airport.arrives = Setting::ALL.map(|setting| (Novelty::Setting(setting), 1)).into();
    airport.parts = PartKind::ALL.into_iter().filter(|kind| !kind.is_fixed()).collect();
    flight(&mut content, "PH").bags = 26;
    flight(&mut content, "GG").bags = 24;
    content
}

pub fn flight<'a>(content: &'a mut Content, code: &str) -> &'a mut FlightDef {
    let id = content.flight_id(code).expect("flight exists");
    &mut content.airport.flights[id as usize]
}

pub struct Table {
    pub world: World,
    pub events: Vec<Event>,
}

impl Table {
    pub fn new(content: Content) -> Self {
        Self { world: World::new(Arc::new(content), 1), events: Vec::new() }
    }

    pub fn place(&mut self, place: Vec<PartSpec>) {
        self.world.apply(Command::Edit { remove: Vec::new(), place }).expect("the plan is fine");
    }

    /// Belts from cell to cell in straight legs. The last cell is included.
    pub fn belts(&mut self, kind: PartKind, corners: &[(i16, i16)]) {
        self.place(belts(kind, corners));
    }

    pub fn open(&mut self) {
        self.world.apply(Command::OpenDay).expect("it is night");
    }

    pub fn run(&mut self, ticks: u32) {
        for _ in 0..ticks {
            self.world.step();
            self.world.audit().expect("every bag is accounted for");
        }
        self.events.extend(self.world.drain_events());
    }

    pub fn run_until(&mut self, done: impl Fn(&World) -> bool) {
        while !done(&self.world) {
            assert_eq!(self.world.time, Time::Day, "the day ended first");
            self.run(1);
        }
    }

    pub fn run_day(&mut self) {
        while self.world.time == Time::Day {
            self.world.step();
        }
        self.events.extend(self.world.drain_events());
    }

    /// Bags on the lanes of the part at a cell, front first.
    pub fn bags_at(&self, x: i16, y: i16) -> Vec<sim::bag::Bag> {
        let part = self.world.layout.part_at(Cell::new(x, y)).expect("a part is here");
        let mut bags = Vec::new();
        for id in part.lines.iter().filter(|id| **id != NO_LINE) {
            let line = self.world.network.line(*id);
            for (item, front) in line.fronts() {
                if line.lane_at(front - 1).cell == part.spec.cell {
                    bags.push(self.world.bags.get(item.bag).clone());
                }
            }
        }
        bags
    }

    pub fn delivered(&self, code: &str) -> usize {
        let id = self.world.content.flight_id(code).expect("flight exists");
        self.events
            .iter()
            .filter(|event| matches!(event, Event::Delivered { flight, .. } if *flight == id))
            .count()
    }

    pub fn lost(&self) -> Vec<sim::event::Loss> {
        self.events
            .iter()
            .filter_map(|event| match event {
                Event::Lost { reason, .. } => Some(*reason),
                _ => None,
            })
            .collect()
    }
}

pub fn belts(kind: PartKind, corners: &[(i16, i16)]) -> Vec<PartSpec> {
    let mut path = vec![Cell::from(corners[0])];
    for corner in &corners[1..] {
        let goal = Cell::from(*corner);
        while path[path.len() - 1] != goal {
            let at = path[path.len() - 1];
            let dir = match (goal.x - at.x, goal.y - at.y) {
                (dx, 0) if dx > 0 => Dir::East,
                (_, 0) => Dir::West,
                (_, dy) if dy > 0 => Dir::South,
                _ => Dir::North,
            };
            path.push(at.step(dir));
        }
    }
    (0..path.len())
        .map(|index| {
            let near = if index + 1 < path.len() { index } else { index - 1 };
            let dir = path[near].dir_to(path[near + 1]).expect("legs are straight");
            PartSpec::new(kind, path[index], dir)
        })
        .collect()
}

pub fn at(kind: PartKind, x: i16, y: i16, dir: Dir) -> PartSpec {
    PartSpec::new(kind, Cell::new(x, y), dir)
}

pub fn to_flight(content: &Content, code: &str) -> Rule {
    Rule::flights(vec![content.flight_id(code).expect("flight exists")])
}
