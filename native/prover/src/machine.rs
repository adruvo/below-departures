//! Whole machines put together from one idea each: where early bags wait and how all bags get to
//! their gates. The tests use them to prove that an airport can be won in different ways, and
//! that the plainest of them, racks in front of every gate on one belt, is not enough later on.
//!
//! Every pier is a machine of its own. Its halls lie west, east or south of it, its gates north.

use std::collections::BTreeSet;

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::{Rule, Status};
use sim::world::World;

use crate::bot;
use crate::canvas::Canvas;
use crate::comb::{self, Fan, Style};
use crate::yard::{self, TOWER, Yard};

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum Idea {
    /// Racks in front of every gate, one main belt past all of them. Bags from everywhere are led
    /// to its start.
    Comb,
    /// Towers behind check-in, a belt from each hall past all gates. Carts bring connecting bags.
    Trunk,
    /// Towers behind check-in, one sorter loop below all gates.
    Loop,
}

/// Row of the first main belt when nothing stands between it and the gates.
const TRUNK_ROW: i16 = 2;
/// With hatches between the gates it leaves room for their readers.
const TRUNK_ROW_WITH_HATCHES: i16 = 4;
/// Rows of the sorter loop.
const LOOP_TOP: i16 = 3;
const LOOP_BOTTOM: i16 = 5;
/// Tries the bot has for the time towers let bags go before a gate opens.
const LEADS: [u32; 2] = [12, 4];

/// A pier with everything that is used of it tomorrow.
struct Pier {
    /// Stand and column, from west to east.
    gates: Vec<(u8, i16)>,
    halls: Vec<usize>,
    hatches: Vec<Hatch>,
}

/// An opening for connecting bags, and whether it lies in the pier.
struct Hatch {
    x: i16,
    is_here: bool,
    flights: Vec<u8>,
}

struct Plan<'a> {
    world: &'a World,
    canvas: Canvas,
    belt: PartKind,
    /// Late gates are on the board only when the bags are below already.
    by_gate: bool,
}

/// All plans of an idea for tomorrow that the airport can pay, the biggest of each kind.
pub fn plans(world: &World, idea: Idea) -> Vec<Vec<PartSpec>> {
    let has = |part: &PartKind| world.books.parts.contains(part);
    let belts = [PartKind::ExpressBelt, PartKind::FastBelt, PartKind::Belt];
    let mut plans: Vec<Vec<PartSpec>> = Vec::new();
    if idea == Idea::Loop && !has(&PartKind::SorterTrack) {
        return plans;
    }
    for belt in belts.into_iter().filter(has).take(2) {
        let kinds: Vec<(u32, i16)> = match idea {
            Idea::Comb => (1..=comb::deepest(world)).rev().map(|depth| (0, depth)).collect(),
            _ => LEADS.into_iter().map(|lead| (lead, 0)).collect(),
        };
        for (lead, depth) in kinds {
            let plan = biggest(world, idea, belt, lead, depth);
            plans.extend(plan.filter(|plan| !plans.contains(plan)));
        }
    }
    plans
}

/// Starts with everything tomorrow asks for and leaves out towers and scanners until it can be
/// paid.
fn biggest(
    world: &World,
    idea: Idea,
    belt: PartKind,
    lead: u32,
    depth: i16,
) -> Option<Vec<PartSpec>> {
    let mut yards = yards(world, idea, belt, lead);
    loop {
        let place = draw(world, idea, belt, &yards, depth);
        if world.check(&bot::rebuild(world, place.clone())).is_ok() {
            return Some(if idea == Idea::Comb {
                with_racks(world, place, belt, depth)
            } else {
                place
            });
        }
        let bank = yards.iter_mut().max_by_key(|yard| yard.towers).filter(|yard| yard.towers > 0);
        if let Some(yard) = bank {
            yard.towers -= 1;
            continue;
        }
        let lanes = yards.iter_mut().max_by_key(|yard| yard.scanners)?;
        if lanes.scanners <= 1 {
            return None;
        }
        lanes.scanners -= 1;
    }
}

/// What stands behind every hall when money does not matter.
fn yards(world: &World, idea: Idea, belt: PartKind, lead: u32) -> Vec<Yard> {
    let has_towers = idea != Idea::Comb && world.books.parts.contains(&PartKind::Tower);
    let lanes = yard::lanes(world);
    yard::room(world)
        .into_iter()
        .enumerate()
        .map(|(hall, room)| Yard {
            hall,
            belt,
            lanes: lanes[hall],
            scanners: yard::bags(world, hall).div_ceil(BAGS_A_SCANNER).clamp(1, MOST_SCANNERS),
            towers: if has_towers {
                yard::waiting(world, hall).div_ceil(TOWER).min(room[0] + room[1])
            } else {
                0
            },
            room,
            lead,
        })
        .collect()
}

/// The plan of an idea with everything it could wish for, whether it can be built or not.
pub fn sketches(world: &World, idea: Idea) -> Vec<Vec<PartSpec>> {
    let belt = PartKind::ExpressBelt;
    let depth = if idea == Idea::Comb { comb::deepest(world) } else { 0 };
    vec![draw(world, idea, belt, &yards(world, idea, belt, LEADS[0]), depth)]
}

const BAGS_A_SCANNER: usize = 60;
const MOST_SCANNERS: usize = 3;

fn from(flight: &sim::flight::Flight, hall: usize) -> impl Iterator<Item = &sim::flight::Arrival> {
    flight.arrivals.iter().filter(move |bag| usize::from(bag.source) == hall)
}

fn draw(world: &World, idea: Idea, belt: PartKind, yards: &[Yard], depth: i16) -> Vec<PartSpec> {
    let by_gate = world.flights.active().any(|(_, flight)| flight.announced > 0);
    let mut plan = Plan { world, canvas: Canvas::default(), belt, by_gate };
    for pier in piers(world) {
        let mut ends: Vec<(usize, Cell, Dir)> = Vec::new();
        let is_upstairs = |hall: usize| world.content.airport.sources[hall].cell.is_upstairs();
        let (above, below): (Vec<usize>, Vec<usize>) =
            pier.halls.iter().copied().partition(|hall| is_upstairs(*hall));
        for hall in below.into_iter().chain(above) {
            let (parts, end) = yard::draw(world, yards[hall], &plan.canvas);
            plan.canvas.extend(parts);
            ends.push((hall, end, world.content.airport.sources[hall].dir));
        }
        ends.sort_by_key(|(hall, _, _)| *hall);
        let ends: Vec<(Cell, Dir)> = ends.into_iter().map(|(_, end, dir)| (end, dir)).collect();
        match idea {
            Idea::Loop => plan.circle(&pier, &ends),
            Idea::Trunk if pier.hatches.is_empty() => plan.trunks(&pier, &ends, TRUNK_ROW, true),
            Idea::Trunk => plan.trunks(&pier, &ends, TRUNK_ROW_WITH_HATCHES, true),
            Idea::Comb => plan.trunks(&pier, &ends, comb_style(belt, depth).main_row(), false),
        }
    }
    plan.canvas.finish()
}

fn piers(world: &World) -> Vec<Pier> {
    let airport = &world.content.airport;
    let all: Vec<Vec<u8>> = if airport.piers.is_empty() {
        vec![(0..airport.stands.len() as u8).collect()]
    } else {
        airport.piers.clone()
    };
    all.into_iter().filter_map(|stands| pier(world, &stands)).collect()
}

fn pier(world: &World, stands: &[u8]) -> Option<Pier> {
    let airport = &world.content.airport;
    let flights: Vec<u8> = world
        .flights
        .active()
        .filter(|(_, flight)| stands.contains(&flight.stand))
        .map(|(id, _)| id)
        .collect();
    let is_late = |id: &u8| world.flights.get(*id).announced > 0;
    let any_gate = flights.iter().any(is_late);
    let is_used = |stand: &u8| {
        let below = airport.stands[usize::from(*stand)].cell.step(Dir::South);
        world.is_stand_built(*stand)
            && world.layout.is_usable(below)
            && (any_gate || flights.iter().any(|id| world.flights.get(*id).stand == *stand))
    };
    let mut gates: Vec<(u8, i16)> = stands
        .iter()
        .filter(|stand| is_used(stand))
        .map(|stand| (*stand, airport.stands[usize::from(*stand)].cell.x))
        .collect();
    gates.sort_by_key(|(_, x)| *x);
    let (first, last) = (gates.first()?.1, gates.last()?.1);
    let sources: BTreeSet<usize> = flights
        .iter()
        .flat_map(|id| &world.flights.get(*id).arrivals)
        .map(|bag| usize::from(bag.source))
        .collect();
    let (hatches, halls): (Vec<usize>, Vec<usize>) =
        sources.into_iter().partition(|source| airport.sources[*source].hatch);
    let hatches = hatches
        .into_iter()
        .map(|source| {
            let x = airport.sources[source].cell.x;
            let comes = |id: &&u8| from(world.flights.get(**id), source).next().is_some();
            Hatch {
                x,
                is_here: (first - 4..=last + 4).contains(&x),
                flights: flights.iter().filter(comes).copied().collect(),
            }
        })
        .collect();
    Some(Pier { gates, halls, hatches })
}

fn comb_style(belt: PartKind, depth: i16) -> Style {
    Style { main: belt, branch: belt, racks: true, depth, split: true }
}

/// Where a main belt starts to run past the gates, and which way.
struct Trunk {
    row: i16,
    dir: Dir,
    start: i16,
}

impl Plan<'_> {
    fn rule(&self, stand: u8) -> Rule {
        if self.by_gate {
            return Rule::gates(vec![stand]);
        }
        let flights = self.world.flights.active();
        Rule::flights(flights.filter(|(_, f)| f.stand == stand).map(|(id, _)| id).collect())
    }

    /// Main belts below the gates, one for each hall, the one of the northernmost hall on top.
    fn trunks(&mut self, pier: &Pier, ends: &[(Cell, Dir)], top: i16, carts: bool) {
        let (first, last) = (pier.gates[0].1, pier.gates[pier.gates.len() - 1].1);
        let (belt, count) = (self.belt, ends.len() as i16);
        let bottom = top + count;
        let trunks = self.lead_in(ends, top, first, carts);
        for trunk in &trunks {
            let out = if trunk.dir == Dir::East { last + count } else { first - 1 };
            let way = [(trunk.start, trunk.row), (out, trunk.row), (out, bottom + 1)];
            self.canvas.lay(belt, &way);
            self.canvas.put(PartSpec::new(
                PartKind::LostFound,
                Cell::new(out, bottom + 1),
                Dir::South,
            ));
        }
        for (stand, x) in &pier.gates {
            for (index, trunk) in trunks.iter().enumerate() {
                let column = x + index as i16;
                let door =
                    PartSpec::new(PartKind::Diverter, Cell::new(column, trunk.row), trunk.dir);
                self.canvas.put(door.mirrored(trunk.dir == Dir::East).with_rule(self.rule(*stand)));
                let way = [(column, trunk.row - 1), (column, top - 1), (*x, top - 1)];
                self.canvas.lay(belt, &way);
            }
            self.canvas.lay(belt, &[(*x, top - 1), (*x, 0)]);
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

    /// From the yards to where the main belts start.
    fn lead_in(&mut self, ends: &[(Cell, Dir)], top: i16, first: i16, carts: bool) -> Vec<Trunk> {
        let (belt, count) = (self.belt, ends.len() as i16);
        let west = ends.iter().filter(|(_, dir)| *dir == Dir::East).map(|(end, _)| end.x).max();
        let east = ends.iter().filter(|(_, dir)| *dir == Dir::West).map(|(end, _)| end.x).min();
        let mut trunks = Vec::new();
        for (index, (end, dir)) in ends.iter().enumerate() {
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
    fn cart(&mut self, hatch: &Hatch, ends: &[(Cell, Dir)], bottom: i16, index: i16) {
        let belt = self.belt;
        self.canvas.put(PartSpec::new(PartKind::Reader, Cell::new(hatch.x, 1), Dir::South));
        let is_south = ends.iter().all(|(_, dir)| *dir == Dir::North);
        let (goal, row) = if is_south {
            let last = ends.iter().map(|(end, _)| end.x).max().unwrap_or(0);
            (last - 1 - index, bottom + ends.len() as i16)
        } else {
            let west = ends.iter().filter(|(_, dir)| *dir == Dir::East);
            let halls = west.clone().count() as i16;
            let last = west.map(|(end, _)| end.x).max().unwrap_or(0);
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

    /// One loop below all gates. It carries two halls; the first of three has a belt of its own
    /// between the loop and the gates.
    fn circle(&mut self, pier: &Pier, ends: &[(Cell, Dir)]) {
        let belt = self.belt;
        let (first, last) = (pier.gates[0].1, pier.gates[pier.gates.len() - 1].1);
        let west = ends.iter().filter(|(_, dir)| *dir == Dir::East).map(|(end, _)| end.x).max();
        let east = ends.iter().filter(|(_, dir)| *dir == Dir::West).map(|(end, _)| end.x).min();
        let (alone, ends) = if ends.len() > 2 { ends.split_at(1) } else { ends.split_at(0) };
        let count = ends.len() as i16;
        let left = west.map_or(first - 2, |x| (x + 2).min(first - 2));
        // Where the belts of the halls come up, east of their yards.
        let up = west.map_or(left, |x| (x + 1).max(left + 3));
        let right = east.map_or(last + 2, |x| (x - 1).max(last + 2));
        let corners = (Cell::new(left, LOOP_TOP), Cell::new(right, LOOP_BOTTOM));
        self.canvas.extend(planner::ring(corners.0, corners.1, true));
        for (index, (end, dir)) in ends.iter().enumerate() {
            let column = match dir {
                Dir::East => up + index as i16,
                Dir::West => right - 1 - index as i16,
                _ => end.x,
            };
            let way = [(end.x, end.y), (column, end.y), (column, LOOP_BOTTOM)];
            self.canvas.lay(belt, if end.x == column { &way[1..] } else { &way });
        }
        for (stand, x) in &pier.gates {
            // One exit takes every other tray. Two keep a big flight from going round and round.
            for column in [*x - 1, *x + 1] {
                let exit = Cell::new(column, LOOP_TOP);
                let exit = PartSpec::new(PartKind::SorterExit, exit, Dir::East).mirrored(true);
                self.canvas.put(exit.with_rule(self.rule(*stand)));
                self.canvas.lay(belt, &[(column, LOOP_TOP - 1), (column, 1), (*x, 1)]);
            }
            self.canvas.lay(belt, &[(*x, 1), (*x, 0)]);
        }
        if let Some((end, _)) = alone.first() {
            self.over_the_loop(pier, *end, left - 1, right + 1);
        }
        for (index, hatch) in pier.hatches.iter().enumerate() {
            self.canvas.put(PartSpec::new(PartKind::Reader, Cell::new(hatch.x, 1), Dir::South));
            if hatch.is_here {
                self.canvas.lay(belt, &[(hatch.x, 2), (hatch.x, LOOP_TOP)]);
            } else {
                let goal = left + 4 + count + index as i16;
                self.change_pier(hatch, Cell::new(goal, LOOP_BOTTOM + 2));
            }
        }
        let lost =
            |x: i16| PartSpec::new(PartKind::LostFound, Cell::new(x, LOOP_BOTTOM + 1), Dir::South);
        let is_free = |x: &i16| lost(*x).cells().all(|cell| self.canvas.at(cell).is_none());
        if let Some(x) = (left + 1..right).rev().find(is_free) {
            let late = PartSpec::new(PartKind::SorterExit, Cell::new(x, LOOP_BOTTOM), Dir::West);
            self.canvas.put(late.mirrored(true).with_rule(Rule::status(Status::Late)));
            self.canvas.put(lost(x));
        }
    }

    /// The belt of the first hall: up in column `west`, past all gates, down in column `east`.
    fn over_the_loop(&mut self, pier: &Pier, end: Cell, west: i16, east: i16) {
        let (belt, row, below) = (self.belt, TRUNK_ROW, LOOP_BOTTOM + 1);
        if end.x > west {
            let around = below + 3;
            self.canvas.lay(belt, &[(end.x, end.y), (end.x, around), (west, around), (west, row)]);
        } else {
            self.canvas.lay(belt, &[(end.x, end.y), (west, end.y), (west, row)]);
        }
        self.canvas.lay(belt, &[(west, row), (east, row), (east, below)]);
        self.canvas.put(PartSpec::new(PartKind::LostFound, Cell::new(east, below), Dir::South));
        for (stand, x) in &pier.gates {
            let door = PartSpec::new(PartKind::Diverter, Cell::new(*x, row), Dir::East);
            self.canvas.put(door.mirrored(true).with_rule(self.rule(*stand)));
        }
    }

    /// Bags that change the pier turn off next to their hatch and take a cart.
    fn change_pier(&mut self, hatch: &Hatch, to: Cell) {
        let door = Cell::new(hatch.x, 2);
        let turn_off = PartSpec::new(PartKind::Diverter, door, Dir::South).mirrored(true);
        self.canvas.put(turn_off.with_rule(Rule::flights(hatch.flights.clone())));
        let pair = planner::cart(door.step(Dir::East), to, 0).into_iter().map(|station| {
            let dir = if station.kind == PartKind::CartStart { Dir::East } else { Dir::North };
            PartSpec { dir, ..station }
        });
        self.canvas.extend(pair);
    }
}

/// Adds racks between the main belts and the gates, as many as fit and can be paid.
fn with_racks(world: &World, place: Vec<PartSpec>, belt: PartKind, depth: i16) -> Vec<PartSpec> {
    let has = |part: PartKind| world.books.parts.contains(&part);
    if !has(PartKind::Store) || !has(PartKind::Splitter) {
        return place;
    }
    let style = comb_style(belt, depth);
    let gates: Vec<i16> =
        piers(world).iter().flat_map(|pier| &pier.gates).map(|(_, x)| *x).collect();
    let fans = gates.into_iter().map(|x| Fan::alone(world, &place, style, x)).collect();
    comb::grow(world, place, fans, style)
}
