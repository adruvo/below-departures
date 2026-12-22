//! The plan of a baggage hall with security. Every check-in hall shares its bags out over a few
//! scanner lanes, more of them the more bags it has; a bag that raises the alarm leaves its
//! scanner to the side, takes the second look and joins its lane again. Sealed bags pass all
//! scanners by. What is clean meets on the main belt of [`crate::comb`], or each hall has its own.
//!
//! ```text
//!      +->---- pouches ------+
//!      |   +-- scanner ------+
//!      |   |      +- second -+
//!   hall D-S-- scanner ------+
//!          |      +- second -+--- main belt
//!          S-- scanner ------+
//!          |      ...
//! ```
//!
//! A hall on the upper floor has all of this upstairs. Its clean bags go down a slide, instruments
//! take the lift beside it.

use sim::bag::{BagKind, Nature};
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::rule::Rule;
use sim::world::World;

use crate::bot;
use crate::comb::{self, Style, leg, put};

/// Column where sealed bags turn off, where the bags of a hall are shared out, of the scanners,
/// and where all lanes meet.
const DOOR: i16 = 1;
const SHARE: i16 = 2;
const SCANNER: i16 = 4;
const GATHER: i16 = 9;
/// Columns of the way down: where instruments turn off, and the belt all bags from upstairs end
/// on.
const PARTING: i16 = GATHER + 1;
const LANDING: i16 = PARTING + 3;
/// Rows a lane needs: its own, two for the second look below. Lanes of a hall lie this far apart.
const LANE_ROWS: i16 = 3;
/// A lane more is worth its money when each of the others has more bags than this.
const BAGS_A_LANE: usize = 50;

/// A check-in hall that is used today, with the rows of its lanes.
#[derive(Clone, Debug)]
pub struct Hall {
    pub row: i16,
    pub bags: usize,
    pub lanes: Vec<i16>,
    /// The kind of its bags no scanner can see into, and the kind that must not slide.
    pub sealed: Option<BagKind>,
    pub fragile: Option<BagKind>,
}

impl Hall {
    /// Check-in hall `id` with one lane, as if its opening was in `row`.
    pub fn of(world: &World, id: usize, row: i16) -> Self {
        let mine = || world.flights.active().filter(|(_, f)| f.source as usize == id);
        let bags = mine().map(|(_, flight)| flight.arrivals.len()).sum();
        let kind_of = |nature: Nature| {
            let mut kinds =
                mine().flat_map(|(id, _)| world.content.airport.flights[id as usize].mix.keys());
            kinds.find(|kind| world.content.bag(**kind).nature == nature).copied()
        };
        Self {
            row,
            bags,
            lanes: vec![row],
            sealed: kind_of(Nature::Sealed),
            fragile: kind_of(Nature::Fragile),
        }
    }

    fn is_upstairs(&self) -> bool {
        Cell::new(0, self.row).is_upstairs()
    }

    fn first_lane(&self) -> i16 {
        self.lanes.iter().copied().min().unwrap_or(self.row)
    }

    fn last_lane(&self) -> i16 {
        self.lanes.iter().copied().max().unwrap_or(self.row)
    }
}

pub fn draw(world: &World, style: Style) -> Vec<PartSpec> {
    let mut halls = halls(world);
    let mut place = with_lanes(world, style, &halls);
    let mut full = vec![false; halls.len()];
    while let Some(index) = busiest(&halls, &full) {
        let wider = lanes_more(world, &halls, index).into_iter().find_map(|more| {
            let wider = with_lanes(world, style, &more);
            world.check(&bot::rebuild(world, wider.clone())).is_ok().then_some((more, wider))
        });
        match wider {
            Some(wider) => (halls, place) = wider,
            None => full[index] = true,
        }
    }
    if style.racks { comb::with_fans(world, place, style) } else { place }
}

fn halls(world: &World) -> Vec<Hall> {
    let sources = world.content.airport.sources.iter().enumerate();
    sources
        .filter(|(_, opening)| !opening.hatch)
        .map(|(id, opening)| Hall::of(world, id, opening.cell.y))
        .filter(|hall| hall.bags > 0)
        .collect()
}

/// The hall with the most bags in front of each scanner, when it needs another one.
fn busiest(halls: &[Hall], full: &[bool]) -> Option<usize> {
    let share = |index: &usize| halls[*index].bags / halls[*index].lanes.len();
    (0..halls.len())
        .filter(|index| !full[*index] && share(index) > BAGS_A_LANE)
        .max_by_key(|index| share(index))
}

/// The halls with one lane more for one of them, above or below those it has.
fn lanes_more(world: &World, halls: &[Hall], index: usize) -> Vec<Vec<Hall>> {
    let is_free = |row: &i16| {
        let taken = halls.iter().flat_map(|hall| &hall.lanes);
        taken.copied().all(|other| (other - row).abs() >= LANE_ROWS)
            && (*row..row + 2)
                .all(|y| (SHARE..=GATHER).all(|x| world.layout.is_usable(Cell::new(x, y))))
    };
    let rows = [halls[index].first_lane() - LANE_ROWS, halls[index].last_lane() + LANE_ROWS];
    rows.into_iter()
        .filter(is_free)
        .map(|row| {
            let mut more = halls.to_vec();
            more[index].lanes.push(row);
            more
        })
        .collect()
}

fn with_lanes(world: &World, style: Style, halls: &[Hall]) -> Vec<PartSpec> {
    let has_way_down = halls.iter().any(Hall::is_upstairs);
    let start = if has_way_down { LANDING } else { GATHER };
    let ways = ways(style, halls, start);
    let end = ways.iter().map(|way| way.column).max().unwrap_or(start);
    let mut place = comb::branches(world, style, end + 1);
    for hall in halls {
        place.extend(in_front(style.main, hall));
        if hall.is_upstairs() {
            gather(&mut place, style.main, hall);
            place.extend(leg(style.main, &[(GATHER, hall.row), (PARTING, hall.row)]));
            place.extend(way_down(style.main, (PARTING, hall.row), hall.fragile));
        } else if has_way_down {
            gather(&mut place, style.main, hall);
            place.extend(leg(style.main, &[(GATHER, hall.row), (LANDING, hall.row)]));
        }
    }
    for way in ways {
        for spec in way.belts(style.main, start, end) {
            put(&mut place, spec);
        }
    }
    place
}

/// From the hall to where its lanes end, each for itself.
fn in_front(belt: PartKind, hall: &Hall) -> Vec<PartSpec> {
    let mut place = leg(belt, &[(DOOR, hall.row), (SHARE, hall.row)]);
    for lane in &hall.lanes {
        place.extend(scanner_lane(belt, *lane));
    }
    place.extend(share_out(belt, hall));
    if let Some(kind) = hall.sealed {
        pass_by(&mut place, belt, hall, kind);
    }
    place
}

/// All scanners of a hall. Its clean bags come together in its row.
pub fn lanes(belt: PartKind, hall: &Hall) -> Vec<PartSpec> {
    let mut place = in_front(belt, hall);
    gather(&mut place, belt, hall);
    place
}

/// The way of clean bags to a main belt: they come together in column `start` and leave it as near
/// to their main belt as they can.
struct Way {
    first: i16,
    last: i16,
    main_row: i16,
    /// Where it goes up or down to the main belt.
    column: i16,
}

impl Way {
    fn exit(&self) -> i16 {
        self.main_row.clamp(self.first, self.last)
    }

    fn belts(&self, belt: PartKind, start: i16, end: i16) -> Vec<PartSpec> {
        let exit = (start, self.exit());
        let mut belts = leg(belt, &[(start, self.first), exit]);
        belts.extend(leg(belt, &[(start, self.last), exit]));
        let row = self.main_row;
        belts.extend(leg(belt, &[exit, (self.column, exit.1), (self.column, row), (end + 1, row)]));
        belts
    }
}

/// One way for all halls, or one for each of them. Those that go down leave column `start` the
/// further to the east the further north they are, those that go up the other way round: so none
/// of them crosses another one.
fn ways(style: Style, halls: &[Hall], start: i16) -> Vec<Way> {
    let has_way_down = halls.iter().any(Hall::is_upstairs);
    let mut ways: Vec<Way> = halls
        .iter()
        .map(|hall| {
            let landing = Cell::new(0, hall.row).downstairs().y;
            let (first, last) = if has_way_down {
                (landing, landing)
            } else {
                (hall.first_lane(), hall.last_lane())
            };
            Way { first, last, main_row: style.main_row(), column: start }
        })
        .collect();
    if !style.split {
        let first = ways.iter().map(|way| way.first).min();
        let last = ways.iter().map(|way| way.last).max();
        let together = first.zip(last).map(|(first, last)| Way {
            first,
            last,
            main_row: style.main_row(),
            column: start,
        });
        return together.into_iter().collect();
    }
    ways.sort_by_key(|way| way.first);
    for (index, way) in ways.iter_mut().enumerate() {
        way.main_row = style.row_of(index);
    }
    let goes_down: Vec<bool> = ways.iter().map(|way| way.main_row > way.last).collect();
    let goes_up: Vec<bool> = ways.iter().map(|way| way.main_row < way.first).collect();
    let count = |some: &[bool]| some.iter().filter(|is| **is).count() as i16;
    for (index, way) in ways.iter_mut().enumerate() {
        way.column += match (goes_down[index], goes_up[index]) {
            (true, _) => count(&goes_down[index + 1..]),
            (_, true) => count(&goes_up[..index]),
            _ => 0,
        };
    }
    ways
}

/// Brings the lanes of a hall together in its own row.
fn gather(place: &mut Vec<PartSpec>, belt: PartKind, hall: &Hall) {
    for end in [hall.first_lane(), hall.last_lane()] {
        place.extend(leg(belt, &[(GATHER, end), (GATHER, hall.row)]));
    }
}

/// The slide, and a lift beside it for what would break on it. It starts at `(x, row)`, all bags
/// come out three columns further downstairs.
pub fn way_down(belt: PartKind, (x, row): (i16, i16), fragile: Option<BagKind>) -> Vec<PartSpec> {
    let slide = x + 1;
    let parting = PartSpec::new(PartKind::Diverter, Cell::new(x, row), Dir::East);
    let mut place = vec![PartSpec::new(PartKind::Spiral, Cell::new(slide, row), Dir::East)];
    let Some(kind) = fragile else {
        place.push(PartSpec::new(belt, parting.cell, Dir::East));
        return place;
    };
    place.push(parting.mirrored(true).with_rule(Rule::kind(kind)));
    place.push(PartSpec::new(belt, Cell::new(x, row - 1), Dir::East));
    let lift = Cell::new(slide, row - 1);
    place.push(PartSpec::new(PartKind::Lift, lift, Dir::East));
    // Next to the end of the slide, wherever the main belt is.
    let below = lift.downstairs().y;
    place.extend(leg(belt, &[(slide + 1, below), (x + 3, below), (x + 3, below + 1)]));
    place
}

/// Leads bags of a kind around all scanners of their hall, above its first lane.
fn pass_by(place: &mut Vec<PartSpec>, belt: PartKind, hall: &Hall, kind: BagKind) {
    let above = hall.first_lane() - 1;
    let door = PartSpec::new(PartKind::Diverter, Cell::new(DOOR, hall.row), Dir::East);
    put(place, door.mirrored(true).with_rule(Rule::kind(kind)));
    let way = [(DOOR, hall.row - 1), (DOOR, above), (GATHER, above), (GATHER, above + 1)];
    place.extend(leg(belt, &way));
}

/// The column that leads from the hall to its lanes, with a splitter wherever bags may go on.
fn share_out(belt: PartKind, hall: &Hall) -> Vec<PartSpec> {
    let mut place = Vec::new();
    for (end, dir) in [(hall.first_lane(), Dir::North), (hall.last_lane(), Dir::South)] {
        place.extend(leg(belt, &[(SHARE, hall.row), (SHARE, end)]));
        let between = |row: &&i16| (hall.row.min(end) + 1..hall.row.max(end)).contains(*row);
        for lane in hall.lanes.iter().filter(between) {
            put(&mut place, PartSpec::new(PartKind::Splitter, Cell::new(SHARE, *lane), dir));
        }
        put(&mut place, PartSpec::new(belt, Cell::new(SHARE, end), Dir::East));
    }
    if hall.lanes.len() > 1 {
        put(&mut place, PartSpec::new(PartKind::Splitter, Cell::new(SHARE, hall.row), Dir::East));
    }
    place
}

fn scanner_lane(belt: PartKind, row: i16) -> Vec<PartSpec> {
    let mut place = leg(belt, &[(SHARE + 1, row), (SCANNER, row)]);
    place.push(PartSpec::new(PartKind::Scanner, Cell::new(SCANNER, row), Dir::East));
    place.extend(leg(belt, &[(SCANNER + 3, row), (GATHER, row)]));
    place.push(PartSpec::new(belt, Cell::new(SCANNER + 1, row + 1), Dir::East));
    place.push(PartSpec::new(PartKind::SecondLook, Cell::new(SCANNER + 2, row + 1), Dir::East));
    place.push(PartSpec::new(belt, Cell::new(SCANNER + 4, row + 1), Dir::North));
    place
}
