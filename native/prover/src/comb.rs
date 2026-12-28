//! The plan of a baggage hall without a sorter loop: a main belt that passes below all gates,
//! with a diverter at each of them. Bags that come before their gate opens wait in a fan of racks,
//! several racks deep where the floor is large. Busy airports have a main belt for each check-in
//! hall, one below the other; the ways up to the gates cross those above.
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
use std::collections::BTreeSet;

use sim::bag::Nature;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::rule::{Rule, Status};
use sim::world::World;

use crate::bot;

/// Row where the bags of a fan meet again below their gate.
const GATHER: i16 = 1;
/// Fields a rack is long.
const RACK_LENGTH: i16 = 5;
/// Rows from one main belt to the next: the lost and found for late bags stands between them.
const NEXT_MAIN: i16 = 3;
/// Column where the bags of the halls turn to their main belt.
const START: i16 = 2;
/// Racks of a fan on each side of the one in the middle.
const MOST_ON_A_SIDE: i16 = 3;
/// Bags that surely fit into one rack.
pub const RACK: usize = 18;
/// Rows of an airport that a fan of one rack and everything below it need.
const SHALLOW: i16 = 13;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Style {
    /// Belt that passes all gates, and the belts that lead from it to them.
    pub main: PartKind,
    pub branch: PartKind,
    /// Racks for bags that come before their gate opens.
    pub racks: bool,
    /// How many racks stand one behind the other in a column of a fan.
    pub depth: i16,
    /// A main belt for each check-in hall instead of one for all.
    pub split: bool,
}

impl Style {
    /// Row of the first main belt: far enough down for a fan between it and a gate.
    pub fn main_row(self) -> i16 {
        GATHER + self.depth * RACK_LENGTH + 3
    }

    /// Row of a main belt, counted from the north.
    pub fn row_of(self, main: usize) -> i16 {
        self.main_row() + main as i16 * NEXT_MAIN
    }

    /// Row of a fan where bags are shared out. The racks start right above it.
    fn share_row(self) -> i16 {
        self.main_row() - 2
    }

    fn rack_rows(self) -> impl Iterator<Item = i16> {
        (0..self.depth).map(move |step| self.share_row() - 1 - step * RACK_LENGTH)
    }
}

/// The deepest fan that leaves room for the rest of the machine.
pub fn deepest(world: &World) -> i16 {
    let (_, height) = world.layout.size();
    ((height - SHALLOW) / RACK_LENGTH).max(1)
}

/// Flights that share the racks of a gate because they never wait at the same time.
#[derive(Clone, Debug, Default)]
pub struct Group {
    pub flights: Vec<u8>,
    /// The main belt they come on.
    pub main: usize,
    /// Some of its bags do not fit into a rack.
    pub wide: bool,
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

pub fn gates(world: &World, style: Style) -> Vec<Gate> {
    let stands = world.content.airport.stands.iter().enumerate();
    let gates = stands
        .map(|(stand, opening)| Gate {
            x: opening.cell.x,
            groups: groups_at(world, style, stand as u8),
        })
        .filter(|gate| !gate.groups.is_empty());
    // A gate that was built later may stand west of the others.
    let mut gates: Vec<Gate> = gates.collect();
    gates.sort_by_key(|gate| gate.x);
    gates
}

fn groups_at(world: &World, style: Style, stand: u8) -> Vec<Group> {
    let on_stand = world.flights.active().filter(|(_, flight)| flight.stand == stand);
    let mut flights: Vec<u8> = on_stand.map(|(id, _)| id).collect();
    flights.sort_by_key(|id| world.flights.get(*id).open);
    let halls = halls(world);
    let main = |id: u8| {
        let hall = world.flights.get(id).source as usize;
        halls.iter().position(|other| *other == hall).filter(|_| style.split).unwrap_or(0)
    };
    let mains: BTreeSet<usize> = flights.iter().map(|id| main(*id)).collect();
    let mut groups: Vec<Group> = Vec::new();
    if mains.len() > 1 {
        groups.extend(mains.iter().map(|main| Group { main: *main, ..Group::default() }));
    } else {
        let first = mains.first().copied().unwrap_or(0);
        let halves = if wait_together(world, &flights) { 2 } else { 1 };
        groups.resize(halves.min(flights.len()), Group { main: first, ..Group::default() });
    }
    for (turn, id) in flights.into_iter().enumerate() {
        let index = if mains.len() > 1 {
            groups.iter().position(|group| group.main == main(id)).unwrap_or(0)
        } else {
            turn % groups.len()
        };
        let group = &mut groups[index];
        group.flights.push(id);
        group.early = group.early.max(early_bags(world, id));
        let kinds = world.content.airport.flights[id as usize].mix.keys();
        group.wide |= kinds.into_iter().any(|kind| world.content.bag(*kind).nature == Nature::Wide);
    }
    groups
}

/// Whether bags of the next flight come before the one before it has left.
pub(crate) fn wait_together(world: &World, flights: &[u8]) -> bool {
    flights.windows(2).any(|pair| {
        let next = world.flights.get(pair[1]);
        let first = next.arrivals.first().map_or(next.open, |arrival| arrival.tick);
        first < world.flights.get(pair[0]).close
    })
}

/// The check-in halls that are used today, from north to south, whatever floor they are on.
fn halls(world: &World) -> Vec<usize> {
    let sources = &world.content.airport.sources;
    let used = |hall: &usize| {
        !sources[*hall].hatch && world.flights.active().any(|(_, f)| f.source as usize == *hall)
    };
    let mut halls: Vec<usize> = (0..sources.len()).filter(used).collect();
    halls.sort_by_key(|hall| sources[*hall].cell.downstairs().y);
    halls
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
    let mut place = branches(world, style, START + 1);
    for (index, hall) in halls(world).into_iter().enumerate() {
        let y = world.content.airport.sources[hall].cell.y;
        let row = style.row_of(if style.split { index } else { 0 });
        for spec in leg(style.main, &[(1, y), (START, y), (START, row)]) {
            put(&mut place, spec);
        }
        put(&mut place, PartSpec::new(style.main, Cell::new(START, row), Dir::East));
    }
    if style.racks { with_fans(world, place, style) } else { place }
}

/// Column behind the last diverter of the main belt.
pub fn end_of_main(gates: &[Gate]) -> i16 {
    gates.iter().map(|gate| gate.last_column() + 1).max().unwrap_or(0)
}

/// The main belts from column `start` on, with a reader first, the way out for late bags, and
/// a branch below each gate that is used today.
pub fn branches(world: &World, style: Style, start: i16) -> Vec<PartSpec> {
    let gates = gates(world, style);
    let Some(first) = gates.iter().map(|gate| gate.x).min() else { return Vec::new() };
    let end = end_of_main(&gates);
    let used: BTreeSet<usize> =
        gates.iter().flat_map(|gate| &gate.groups).map(|group| group.main).collect();
    let mut place = Vec::new();
    for main in &used {
        place.extend(main_belt(style, style.row_of(*main), start, first, end));
    }
    for gate in gates {
        let top = style.main_row() - 1;
        place.extend(leg(style.branch, &[(gate.x, top), (gate.x, 0)]));
        for (index, group) in gate.groups.iter().enumerate() {
            let x = gate.column(index);
            if index > 0 {
                let way = [(x, top), (x, GATHER), (gate.x, GATHER)];
                place.extend(leg(style.branch, &way));
            }
            let row = style.row_of(group.main);
            place.extend(leg(style.branch, &[(x, row - 1), (x, top)]));
            for main in used.iter().filter(|main| **main < group.main) {
                let over =
                    PartSpec::new(PartKind::Crossing, Cell::new(x, style.row_of(*main)), Dir::East);
                put(&mut place, over.mirrored(true));
            }
            let turn_off = PartSpec::new(PartKind::Diverter, Cell::new(x, row), Dir::East);
            let rule = rule(world, &gate, group);
            put(&mut place, turn_off.mirrored(true).with_rule(rule));
        }
    }
    place
}

/// By flight, or by gate where the board tells the gates only when the bags are below already.
fn rule(world: &World, gate: &Gate, group: &Group) -> Rule {
    if world.flights.active().all(|(_, flight)| flight.announced == 0) {
        return Rule::flights(group.flights.clone());
    }
    let stands = world.content.airport.stands.iter();
    Rule::gates(
        stands.enumerate().filter(|(_, s)| s.cell.x == gate.x).map(|(id, _)| id as u8).collect(),
    )
}

fn main_belt(style: Style, row: i16, start: i16, first_gate: i16, end: i16) -> Vec<PartSpec> {
    let mut place = leg(style.main, &[(start, row), (end, row)]);
    put(&mut place, PartSpec::new(PartKind::Reader, Cell::new(start, row), Dir::East));
    if start + 1 < first_gate {
        let way_out = PartSpec::new(PartKind::Diverter, Cell::new(start + 1, row), Dir::East);
        put(&mut place, way_out.with_rule(Rule::status(Status::Late)));
        let lost = Cell::new(start + 1, row + 1);
        place.push(PartSpec::new(PartKind::LostFound, lost, Dir::South));
    }
    place.push(PartSpec::new(PartKind::LostFound, Cell::new(end, row), Dir::East));
    place
}

/// Racks beside each other that share the bags which come up in column `feed`.
#[derive(Clone, Debug)]
pub struct Fan {
    gate: i16,
    feed: i16,
    early: usize,
    /// Columns in the order they are built.
    columns: Vec<i16>,
    built: usize,
}

impl Fan {
    /// The only fan of the gate in column `x`, as wide as `place` leaves room for it.
    pub fn alone(world: &World, place: &[PartSpec], style: Style, x: i16) -> Self {
        let taken = taken_columns(place, style);
        let around = (1..=MOST_ON_A_SIDE).flat_map(|step| [x - step, x + step]);
        let columns =
            std::iter::once(x).chain(around.filter(|x| is_open(world, style, &taken, *x)));
        Self { gate: x, feed: x, early: usize::MAX, columns: columns.collect(), built: 0 }
    }

    fn shortage(&self, style: Style) -> usize {
        self.early.saturating_sub(self.built * RACK * style.depth as usize)
    }
}

/// Columns between the main belts and the gates in which something stands.
fn taken_columns(place: &[PartSpec], style: Style) -> BTreeSet<i16> {
    let rows = GATHER..=style.share_row();
    let cells = place.iter().flat_map(PartSpec::cells);
    cells.filter(|cell| rows.contains(&cell.y)).map(|cell| cell.x).collect()
}

fn is_open(world: &World, style: Style, taken: &BTreeSet<i16>, x: i16) -> bool {
    let mut rows = GATHER..=style.share_row();
    !taken.contains(&x) && rows.all(|y| world.layout.is_usable(Cell::new(x, y)))
}

/// Fans may grow into columns where `place` has nothing yet.
fn fans(world: &World, place: &[PartSpec], style: Style) -> Vec<Fan> {
    let taken = taken_columns(place, style);
    let is_free = |x: &i16| is_open(world, style, &taken, *x);
    let can_share = world.books.parts.contains(&PartKind::Splitter);
    let most = if can_share { MOST_ON_A_SIDE } else { 0 };
    let mut fans = Vec::new();
    for gate in gates(world, style) {
        for (index, group) in gate.groups.iter().enumerate() {
            let feed = gate.column(index);
            let steps = 1..=most;
            let columns: Vec<i16> = match (gate.groups.len(), index) {
                (1, _) => steps.flat_map(|step| [feed - step, feed + step]).collect(),
                (_, 0) => steps.map(|step| feed - step).collect(),
                _ => steps.map(|step| feed + step).collect(),
            };
            if group.wide {
                continue;
            }
            let columns = std::iter::once(feed).chain(columns.into_iter().filter(is_free));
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
pub fn with_fans(world: &World, place: Vec<PartSpec>, style: Style) -> Vec<PartSpec> {
    let fans = fans(world, &place, style);
    grow(world, place, fans, style)
}

/// Lets the fans grow where most bags have to wait.
pub fn grow(
    world: &World,
    place: Vec<PartSpec>,
    mut fans: Vec<Fan>,
    style: Style,
) -> Vec<PartSpec> {
    let mut best = place.clone();
    loop {
        let open = (0..fans.len()).filter(|index| fans[*index].built < fans[*index].columns.len());
        let Some(index) = open
            .filter(|index| fans[*index].shortage(style) > 0)
            .max_by_key(|index| fans[*index].shortage(style))
        else {
            return best;
        };
        let next = fans[index].columns[fans[index].built];
        if fans.iter().any(|fan| fan.columns[..fan.built].contains(&next)) {
            // The fan next to it was faster.
            let built = fans[index].built;
            fans[index].columns.truncate(built);
            continue;
        }
        fans[index].built += 1;
        let mut wider = place.clone();
        for fan in &fans {
            add_fan(&mut wider, fan, style);
        }
        if world.check(&bot::rebuild(world, wider.clone())).is_err() {
            // Too dear, or something is in the way: this fan is as wide as it gets.
            fans[index].built -= 1;
            let built = fans[index].built;
            fans[index].columns.truncate(built);
            continue;
        }
        best = wider;
    }
}

fn add_fan(place: &mut Vec<PartSpec>, fan: &Fan, style: Style) {
    let belt = style.branch;
    let columns = &fan.columns[..fan.built];
    for x in columns {
        let x = *x;
        for row in style.rack_rows() {
            put(place, PartSpec::new(PartKind::Store, Cell::new(x, row), Dir::North));
        }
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
            PartSpec::new(PartKind::Splitter, Cell::new(x, style.share_row()), outwards)
        } else {
            PartSpec::new(belt, Cell::new(x, style.share_row()), Dir::North)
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
