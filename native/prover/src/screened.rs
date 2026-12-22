//! The plan of a baggage hall with security. Every check-in hall shares its bags out over a few
//! scanner lanes, more of them the more bags it has; a bag that raises the alarm leaves its
//! scanner to the side, takes the second look and joins its lane again. Sealed bags pass all
//! scanners by. What is clean meets on the main belt of [`crate::comb`].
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
/// Columns of the way down: where instruments turn off, the slide, and the belt all bags from
/// upstairs end on.
const PARTING: i16 = GATHER + 1;
const SLIDE: i16 = GATHER + 2;
const LANDING: i16 = GATHER + 4;
/// Rows a lane needs: its own, two for the second look below. Lanes of a hall lie this far apart.
const LANE_ROWS: i16 = 3;
/// A lane more is worth its money when each of the others has more bags than this.
const BAGS_A_LANE: usize = 50;

/// A check-in hall that is used today, with the rows of its lanes.
#[derive(Clone, Debug)]
struct Hall {
    row: i16,
    bags: usize,
    lanes: Vec<i16>,
    /// The kind of its bags no scanner can see into, and the kind that must not slide.
    sealed: Option<BagKind>,
    fragile: Option<BagKind>,
}

impl Hall {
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
        .map(|(id, opening)| {
            let mine = || world.flights.active().filter(|(_, f)| f.source as usize == id);
            let bags = mine().map(|(_, flight)| flight.arrivals.len()).sum();
            let kind_of = |nature: Nature| {
                let mut kinds = mine()
                    .flat_map(|(id, _)| world.content.airport.flights[id as usize].mix.keys());
                kinds.find(|kind| world.content.bag(**kind).nature == nature).copied()
            };
            Hall {
                row: opening.cell.y,
                bags,
                lanes: vec![opening.cell.y],
                sealed: kind_of(Nature::Sealed),
                fragile: kind_of(Nature::Fragile),
            }
        })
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
    let mut place = comb::branches(world, style, start + 1);
    for hall in halls {
        place.extend(leg(style.main, &[(DOOR, hall.row), (SHARE, hall.row)]));
        for lane in &hall.lanes {
            place.extend(scanner_lane(style.main, *lane));
        }
        place.extend(share_out(style.main, hall));
        if let Some(kind) = hall.sealed {
            pass_by(&mut place, style.main, hall, kind);
        }
        if hall.is_upstairs() {
            way_down(&mut place, style.main, hall);
        } else if has_way_down {
            gather(&mut place, style.main, hall);
            place.extend(leg(style.main, &[(GATHER, hall.row), (LANDING, hall.row)]));
        }
    }
    let ends: Vec<i16> = if has_way_down {
        halls.iter().map(|hall| Cell::new(0, hall.row).downstairs().y).collect()
    } else {
        halls.iter().flat_map(|hall| hall.lanes.iter().copied()).collect()
    };
    for end in [ends.iter().min(), ends.iter().max()].into_iter().flatten() {
        for spec in leg(style.main, &[(start, *end), (start, style.main_row())]) {
            put(&mut place, spec);
        }
    }
    put(&mut place, PartSpec::new(style.main, Cell::new(start, style.main_row()), Dir::East));
    place
}

/// Brings the lanes of a hall together in its own row.
fn gather(place: &mut Vec<PartSpec>, belt: PartKind, hall: &Hall) {
    for end in [hall.first_lane(), hall.last_lane()] {
        place.extend(leg(belt, &[(GATHER, end), (GATHER, hall.row)]));
    }
}

/// The slide, and a lift beside it for what would break on it.
fn way_down(place: &mut Vec<PartSpec>, belt: PartKind, hall: &Hall) {
    gather(place, belt, hall);
    let row = hall.row;
    place.extend(leg(belt, &[(GATHER, row), (SLIDE, row)]));
    place.push(PartSpec::new(PartKind::Spiral, Cell::new(SLIDE, row), Dir::East));
    let Some(kind) = hall.fragile else { return };
    let parting = PartSpec::new(PartKind::Diverter, Cell::new(PARTING, row), Dir::East);
    put(place, parting.mirrored(true).with_rule(Rule::kind(kind)));
    place.push(PartSpec::new(belt, Cell::new(PARTING, row - 1), Dir::East));
    let lift = Cell::new(SLIDE, row - 1);
    place.push(PartSpec::new(PartKind::Lift, lift, Dir::East));
    place.push(PartSpec::new(belt, lift.other_floor().step(Dir::East), Dir::East));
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
