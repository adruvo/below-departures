//! The plan of a baggage hall without a sorter loop: one belt that passes below all gates, with
//! a diverter at each of them. Bags that come before their gate opens wait in a fan of racks.
//!
//! ```text
//!        gate            gate
//!   +->->-^-<-<-+   +->->-^-<-<-+     gather
//!   # # # # # # #   # # # # # # #     racks
//!   +-S-S-S-S-S-+   +-S-S-S-S-S-+     splitters share the bags out
//!         |               |
//!  A-R-L--D---------------D-------- lost and found
//!      |
//!      lost and found (late bags)
//! ```

use std::cmp::Ordering;

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::rule::{Rule, Status};
use sim::world::World;

use crate::bot;

/// Row of the main belt: far enough down for a fan of racks between it and a gate.
pub const MAIN_ROW: i16 = 9;
/// Rows of a fan: where bags are shared out, where the racks start, where they meet again.
const SHARE: i16 = MAIN_ROW - 2;
const RACKS: i16 = SHARE - 1;
const GATHER: i16 = 1;
/// Racks of a fan on each side of the one in the middle.
const MOST_ON_A_SIDE: i16 = 3;
/// Bags that surely fit into one rack.
pub const RACK: usize = 18;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Style {
    /// Belt that passes all gates, and the belts that lead from it to them.
    pub main: PartKind,
    pub branch: PartKind,
    /// Racks for bags that come before their gate opens.
    pub racks: bool,
}

/// Flights that share the racks of a gate because they never wait at the same time.
#[derive(Clone, Debug, Default)]
pub struct Group {
    pub flights: Vec<u8>,
    /// Most bags of one flight that are here before it opens.
    pub early: usize,
}

/// A gate that is used today. With two groups each of them has its own half of the fan, so that
/// bags for the next flight never stand in front of bags for this one.
#[derive(Clone, Debug)]
pub struct Gate {
    pub x: i16,
    pub groups: Vec<Group>,
}

impl Gate {
    pub fn flights(&self) -> impl Iterator<Item = u8> {
        self.groups.iter().flat_map(|group| group.flights.iter().copied())
    }

    /// Column where the main belt lets the bags of a group go.
    fn column(&self, group: usize) -> i16 {
        self.x + group as i16
    }

    fn last_column(&self) -> i16 {
        self.column(self.groups.len() - 1)
    }
}

pub fn gates(world: &World) -> Vec<Gate> {
    let stands = world.content.airport.stands.iter().enumerate();
    stands
        .map(|(stand, opening)| Gate { x: opening.cell.x, groups: groups_at(world, stand as u8) })
        .filter(|gate| !gate.groups.is_empty())
        .collect()
}

fn groups_at(world: &World, stand: u8) -> Vec<Group> {
    let on_stand = world.flights.active().filter(|(_, flight)| flight.stand == stand);
    let mut flights: Vec<u8> = on_stand.map(|(id, _)| id).collect();
    flights.sort_by_key(|id| world.flights.get(*id).open);
    let wait_together = flights.windows(2).any(|pair| {
        let next = world.flights.get(pair[1]);
        let first = next.arrivals.first().map_or(next.open, |arrival| arrival.tick);
        first < world.flights.get(pair[0]).close
    });
    let halves = if wait_together { 2 } else { 1 };
    let mut groups = vec![Group::default(); halves.min(flights.len())];
    for (turn, id) in flights.into_iter().enumerate() {
        let group = &mut groups[turn % halves];
        group.flights.push(id);
        group.early = group.early.max(early_bags(world, id));
    }
    groups
}

pub fn early_bags(world: &World, flight: u8) -> usize {
    let flight = world.flights.get(flight);
    flight.arrivals.iter().filter(|arrival| arrival.tick < flight.open).count()
}

/// Belts along straight legs between corners, the last cell left out.
pub fn leg(kind: PartKind, corners: &[(i16, i16)]) -> Vec<PartSpec> {
    let mut place = Vec::new();
    for pair in corners.windows(2) {
        let (mut at, goal) = (Cell::from(pair[0]), Cell::from(pair[1]));
        while at != goal {
            let dir = match (goal.x - at.x, goal.y - at.y) {
                (dx, _) if dx > 0 => Dir::East,
                (dx, _) if dx < 0 => Dir::West,
                (_, dy) if dy > 0 => Dir::South,
                _ => Dir::North,
            };
            place.push(PartSpec::new(kind, at, dir));
            at = at.step(dir);
        }
    }
    place
}

/// Replaces whatever stands where `spec` goes.
pub fn put(place: &mut Vec<PartSpec>, spec: PartSpec) {
    let cells: Vec<Cell> = spec.cells().collect();
    place.retain(|other| other.cells().all(|cell| !cells.contains(&cell)));
    place.push(spec);
}

pub fn draw(world: &World, style: Style) -> Vec<PartSpec> {
    let mut place = branches(world, style, 3);
    let halls = world.content.airport.sources.iter().enumerate();
    let used = |hall: usize| world.flights.active().any(|(_, f)| f.source as usize == hall);
    for (_, opening) in halls.filter(|(hall, _)| used(*hall)) {
        let y = opening.cell.y;
        for spec in leg(style.main, &[(1, y), (2, y), (2, MAIN_ROW)]) {
            put(&mut place, spec);
        }
    }
    place.push(PartSpec::new(style.main, Cell::new(2, MAIN_ROW), Dir::East));
    if style.racks { with_fans(world, place, style.branch) } else { place }
}

/// Column behind the last diverter of the main belt.
pub fn end_of_main(gates: &[Gate]) -> i16 {
    gates.iter().map(|gate| gate.last_column() + 1).max().unwrap_or(0)
}

/// The main belt from column `start` on, with a reader first, the way out for late bags, and
/// a branch below each gate that is used today.
pub fn branches(world: &World, style: Style, start: i16) -> Vec<PartSpec> {
    let gates = gates(world);
    let Some(first) = gates.iter().map(|gate| gate.x).min() else { return Vec::new() };
    let end = end_of_main(&gates);
    let mut place = leg(style.main, &[(start, MAIN_ROW), (end, MAIN_ROW)]);
    put(&mut place, PartSpec::new(PartKind::Reader, Cell::new(start, MAIN_ROW), Dir::East));
    if start + 1 < first {
        let late = Rule::status(Status::Late);
        let way_out = PartSpec::new(PartKind::Diverter, Cell::new(start + 1, MAIN_ROW), Dir::East);
        put(&mut place, way_out.with_rule(late));
        let lost = Cell::new(start + 1, MAIN_ROW + 1);
        place.push(PartSpec::new(PartKind::LostFound, lost, Dir::South));
    }
    place.push(PartSpec::new(PartKind::LostFound, Cell::new(end, MAIN_ROW), Dir::East));
    for gate in gates {
        place.extend(leg(style.branch, &[(gate.x, MAIN_ROW - 1), (gate.x, 0)]));
        for (index, group) in gate.groups.iter().enumerate() {
            let x = gate.column(index);
            if index > 0 {
                let way = [(x, MAIN_ROW - 1), (x, GATHER), (gate.x, GATHER)];
                place.extend(leg(style.branch, &way));
            }
            let turn_off = PartSpec::new(PartKind::Diverter, Cell::new(x, MAIN_ROW), Dir::East);
            let rule = Rule::flights(group.flights.clone());
            put(&mut place, turn_off.mirrored(true).with_rule(rule));
        }
    }
    place
}

/// Racks beside each other that share the bags which come up in column `feed`.
#[derive(Clone, Debug)]
struct Fan {
    gate: i16,
    feed: i16,
    early: usize,
    /// Columns in the order they are built.
    columns: Vec<i16>,
    built: usize,
}

impl Fan {
    fn shortage(&self) -> usize {
        self.early.saturating_sub(self.built * RACK)
    }
}

fn fans(world: &World) -> Vec<Fan> {
    let can_share = world.books.parts.contains(&PartKind::Splitter);
    let most = if can_share { MOST_ON_A_SIDE } else { 0 };
    let mut fans = Vec::new();
    for gate in gates(world) {
        for (index, group) in gate.groups.iter().enumerate() {
            let feed = gate.column(index);
            let steps = 1..=most;
            let columns: Vec<i16> = match (gate.groups.len(), index) {
                (1, _) => steps.flat_map(|step| [feed - step, feed + step]).collect(),
                (_, 0) => steps.map(|step| feed - step).collect(),
                _ => steps.map(|step| feed + step).collect(),
            };
            let is_land = |x: &i16| world.layout.is_usable(Cell::new(*x, RACKS));
            let columns = std::iter::once(feed).chain(columns.into_iter().take_while(is_land));
            fans.push(Fan {
                gate: gate.x,
                feed,
                early: group.early,
                columns: columns.collect(),
                built: 0,
            });
        }
    }
    fans
}

/// Adds racks where most bags have to wait, as many as there is money for.
pub fn with_fans(world: &World, place: Vec<PartSpec>, belt: PartKind) -> Vec<PartSpec> {
    let mut fans = fans(world);
    let mut best = place.clone();
    loop {
        let open = fans.iter_mut().filter(|fan| fan.built < fan.columns.len());
        let Some(neediest) = open.filter(|fan| fan.shortage() > 0).max_by_key(|fan| fan.shortage())
        else {
            return best;
        };
        neediest.built += 1;
        let mut wider = place.clone();
        for fan in &fans {
            add_fan(&mut wider, fan, belt);
        }
        if world.check(&bot::rebuild(world, wider.clone())).is_err() {
            return best;
        }
        best = wider;
    }
}

fn add_fan(place: &mut Vec<PartSpec>, fan: &Fan, belt: PartKind) {
    let columns = &fan.columns[..fan.built];
    for x in columns {
        let x = *x;
        put(place, PartSpec::new(PartKind::Store, Cell::new(x, RACKS), Dir::North));
        let outwards = match x.cmp(&fan.feed) {
            Ordering::Less => Dir::West,
            Ordering::Equal => Dir::North,
            Ordering::Greater => Dir::East,
        };
        let goes_on = match outwards {
            Dir::North => columns.len() > 1,
            _ => columns.contains(&(x + outwards.delta().0)),
        };
        let share = if goes_on {
            PartSpec::new(PartKind::Splitter, Cell::new(x, SHARE), outwards)
        } else {
            PartSpec::new(belt, Cell::new(x, SHARE), Dir::North)
        };
        put(place, share);
        let inwards = match x.cmp(&fan.gate) {
            Ordering::Less => Dir::East,
            Ordering::Equal => Dir::North,
            Ordering::Greater => Dir::West,
        };
        put(place, PartSpec::new(belt, Cell::new(x, GATHER), inwards));
    }
}
