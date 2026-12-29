//! What stands between a check-in hall and the way to the gates: scanners where the law wants
//! them, a reader, and a bank of towers in which early bags wait.
//!
//! ```text
//!                      +- tower - tower -+
//!  hall - scanners - R S                 +--- to the gates
//!                      +- tower - tower -+
//! ```
//!
//! It is drawn once, running east, and turned to where the hall is.

use sim::bag::BagKind;
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};
use sim::planner;
use sim::rule::{Rule, Status};
use sim::world::World;

use crate::canvas::Canvas;
use crate::machine::ring;
use crate::screened::{self, Hall};

mod odd;

pub(crate) use odd::BESIDE_ODD;
use odd::bank_apart;
pub use odd::{has_long_bags, odd};

/// Where the hall lies in the drawing.
const ROW: i16 = 40;
/// Column in which the lanes of the scanners meet.
pub(crate) const BEHIND_SCANNERS: i16 = 9;
/// Rows of the tower belts, counted from the hall. The body of a tower lies south of its belt.
const TOWER_ROWS: [i16; 2] = [-3, 1];
const TOWER_LENGTH: i16 = 4;
/// Rows of the second and the third scanner, counted from the hall.
const LANE_ROWS: [i16; 2] = [3, -3];
const TOWER_DEPTH: i16 = 4;
/// In one row.
const MOST_TOWERS: usize = 6;
const MOST_BENDS: usize = 16;
/// Bags the bot trusts a tower with. Some come sooner than the average.
pub const TOWER: usize = 90;

/// Where early bags wait.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Bank {
    None,
    Towers(usize),
    /// A loop of track with so many bends.
    Track(usize),
}

impl Bank {
    pub fn size(self) -> usize {
        match self {
            Bank::None => 0,
            Bank::Towers(count) | Bank::Track(count) => count,
        }
    }

    pub fn shrink(&mut self) {
        if let Bank::Towers(count) | Bank::Track(count) = self {
            *count = count.saturating_sub(1);
        }
    }
}

#[derive(Clone, Copy, Debug)]
pub struct Yard {
    pub hall: usize,
    pub belt: PartKind,
    pub scanners: usize,
    /// Whether there is room for one more on the right and on the left.
    pub lanes: [bool; 2],
    pub bank: Bank,
    /// How many towers fit on the left and on the right.
    pub room: [usize; 2],
    /// How long before the gate opens the towers let bags go.
    pub lead: u32,
    /// Whether a box machine stands behind the towers.
    pub packs: bool,
    /// What fits into no box. It waits in a tower of its own and comes when the boxes are gone.
    pub odd: Option<BagKind>,
}

/// The parts, and the first cell behind them. The way on starts there in the direction of the hall.
/// A way down keeps clear of what is `drawn` already.
pub fn draw(world: &World, yard: Yard, drawn: &Canvas) -> (Vec<PartSpec>, Cell) {
    let opening = &world.content.airport.sources[yard.hall];
    let is_upstairs = opening.cell.is_upstairs();
    let row = if is_upstairs { Cell::new(0, ROW).other_floor().y } else { ROW };
    let turns = (opening.dir.index() + 4 - Dir::East.index()) % 4;
    let turned = |specs: &[PartSpec]| planner::moved(specs, Cell::new(0, row), opening.cell, turns);
    let mut canvas = Canvas::default();
    let mut end = 1;
    if world.content.airport.security {
        end = BEHIND_SCANNERS + 1;
        canvas.extend(scanners(world, yard, row));
        canvas.put(PartSpec::new(yard.belt, Cell::new(BEHIND_SCANNERS, row), Dir::East));
    }
    canvas.put(PartSpec::new(PartKind::Reader, Cell::new(end, row), Dir::East));
    end = match yard.bank {
        Bank::Track(bends) => {
            let is_due = Rule { except: true, ..Rule::status(Status::Early) };
            carousel(&mut canvas, yard.belt, (end + 1, row), bends as i16, &is_due)
        }
        _ if yard.odd.is_some() => bank_apart(&mut canvas, yard, row, end + 1),
        _ => bank(&mut canvas, yard, row, end + 1),
    };
    if yard.packs && yard.odd.is_none() {
        canvas.put(PartSpec::new(PartKind::BoxMachine, Cell::new(end, row), Dir::East));
        end += PartKind::BoxMachine.size().0;
    }
    let mut below = row;
    if is_upstairs {
        let fragile = Hall::of(world, yard.hall, row).fragile;
        let way_down = |x: i16| screened::way_down(yard.belt, (x, row), fragile);
        let is_free = |x: &i16| {
            let there = turned(&way_down(*x));
            let mut cells = there.iter().flat_map(PartSpec::cells);
            cells.all(|cell| world.layout.is_usable(cell) && drawn.at(cell).is_none())
        };
        // Past pillars and past the towers of a hall below.
        let parting = (end..world.layout.size().0).find(is_free).unwrap_or(end);
        canvas.lay(yard.belt, &[(end, row), (parting, row)]);
        canvas.extend(way_down(parting));
        end = parting + 3;
        below = Cell::new(end, row).downstairs().y;
    }
    let marker = PartSpec::new(PartKind::Belt, Cell::new(end, below), Dir::East);
    (turned(&canvas.finish()), turned(&[marker])[0].cell)
}

pub(crate) fn scanners(world: &World, yard: Yard, row: i16) -> Vec<PartSpec> {
    let is_big = world.books.parts.contains(&PartKind::BigScanner)
        && world.most(PartKind::BigScanner).is_none();
    if is_big {
        return big_eye(world, yard, row);
    }
    let mut hall = Hall::of(world, yard.hall, row);
    let more = LANE_ROWS.into_iter().zip(yard.lanes).filter(|(_, free)| *free);
    hall.lanes.extend(more.map(|(at, _)| row + at).take(yard.scanners.saturating_sub(1)));
    let mut canvas = Canvas::default();
    canvas.extend(screened::lanes(yard.belt, &hall));
    canvas.finish()
}

/// One scanner that keeps up with the belt. What it does not like turns off to the left. Sealed
/// bags leave before it and come back behind it, on the right.
fn big_eye(world: &World, yard: Yard, row: i16) -> Vec<PartSpec> {
    let belt = yard.belt;
    let mut canvas = Canvas::default();
    canvas.lay(belt, &[(1, row), (4, row)]);
    canvas.put(PartSpec::new(PartKind::BigScanner, Cell::new(4, row), Dir::East));
    canvas.lay(belt, &[(7, row), (BEHIND_SCANNERS, row)]);
    // Two of them share the second look: one alone keeps the scanner waiting.
    canvas.lay(belt, &[(5, row - 1), (5, row - 3), (6, row - 3)]);
    canvas.put(PartSpec::new(PartKind::Splitter, Cell::new(5, row - 2), Dir::North));
    for desk in [row - 2, row - 3] {
        canvas.put(PartSpec::new(PartKind::SecondLook, Cell::new(6, desk), Dir::East));
    }
    canvas.lay(belt, &[(8, row - 3), (8, row)]);
    let hall = Hall::of(world, yard.hall, row);
    if let Some(kind) = hall.sealed {
        let door = PartSpec::new(PartKind::Diverter, Cell::new(2, row), Dir::East);
        canvas.put(door.with_rule(Rule::kind(kind)));
        canvas.lay(belt, &[(2, row + 1), (2, row + 2), (8, row + 2), (8, row)]);
    }
    canvas.finish()
}

/// Shares the bags out over two rows of towers. Returns the first column behind it.
pub(crate) fn bank(canvas: &mut Canvas, yard: Yard, row: i16, start: i16) -> i16 {
    let counts = yard.rows();
    let Some(deepest) = counts.into_iter().max().filter(|count| *count > 0) else { return start };
    let belt = yard.belt;
    let end = start + 1 + deepest as i16 * TOWER_LENGTH;
    for (side, count) in TOWER_ROWS.into_iter().zip(counts).filter(|(_, count)| *count > 0) {
        let at = row + side;
        canvas.lay(belt, &[(start, row + side.signum()), (start, at), (start + 1, at)]);
        for step in 0..count as i16 {
            let cell = Cell::new(start + 1 + step * TOWER_LENGTH, at);
            let mut tower = PartSpec::new(PartKind::Tower, cell, Dir::East);
            if yard.lead > 0 {
                tower.config = Config::Lead(yard.lead);
            }
            canvas.put(tower);
        }
        let behind = start + 1 + count as i16 * TOWER_LENGTH;
        canvas.lay(belt, &[(behind, at), (end, at), (end, row)]);
    }
    let share = match counts {
        [_, 0] => PartSpec::new(belt, Cell::new(start, row), Dir::North),
        [0, _] => PartSpec::new(belt, Cell::new(start, row), Dir::South),
        _ => PartSpec::new(PartKind::Splitter, Cell::new(start, row), Dir::East),
    };
    canvas.put(share);
    canvas.put(PartSpec::new(belt, Cell::new(end, row), Dir::East));
    end + 1
}

/// Columns from the first to the last bend, `Bank::Track(1)` has two of them.
const TRACK_REACH: i16 = 4;
/// Rows in front of the gates that belong to the main belts.
const BELOW_GATES: i16 = 9;
/// Trays that are free for new bags while others wait.
const SPARE_TRAYS: usize = 24;
/// Columns behind the bends for the way out and the belts that carry on.
const BEHIND_TRACK: i16 = 5;

/// Bends for so many bags.
pub fn bends(waiting: usize) -> usize {
    (waiting + SPARE_TRAYS).div_ceil(2 * (2 * TRACK_REACH as usize + 1)).max(1)
}

/// A loop as wide as the hall that fills the ground behind it. Bags get on in the middle of its first
/// column, ride round until they are `due`, and leave from its last one.
pub(crate) fn carousel(
    canvas: &mut Canvas,
    belt: PartKind,
    (start, row): (i16, i16),
    bends: i16,
    due: &Rule,
) -> i16 {
    if bends == 0 {
        return start;
    }
    let last = start + 2 * bends - 1;
    canvas.extend(ring::track(&circuit((start, row), bends)));
    for y in [row, row - 1] {
        let exit = PartSpec::new(PartKind::SorterExit, Cell::new(last, y), Dir::North);
        canvas.put(exit.with_rule(due.clone()));
    }
    canvas.lay(belt, &[(last + 1, row - 1), (last + 1, row), (last + 2, row)]);
    last + 2
}

/// The fields of a loop with so many bends, round once.
pub(crate) fn circuit((start, row): (i16, i16), bends: i16) -> Vec<Cell> {
    let (top, bottom, last) = (row - TRACK_REACH, row + TRACK_REACH, start + 2 * bends - 1);
    let mut path: Vec<Cell> = (top..=bottom).map(|y| Cell::new(start, y)).collect();
    for x in start + 1..=last {
        let highest = if x == last { top } else { top + 1 };
        let column = (highest..=bottom).map(|y| Cell::new(x, y));
        if (x - start) % 2 == 1 { path.extend(column.rev()) } else { path.extend(column) }
    }
    path.extend((start + 1..last).rev().map(|x| Cell::new(x, top)));
    path
}

/// How many bends fit behind every hall.
pub fn room_for_track(world: &World) -> Vec<usize> {
    let airport = &world.content.airport;
    let start = if airport.security { BEHIND_SCANNERS + 2 } else { 2 };
    let fits = |hall: usize, bends: usize| {
        let columns = start..start + 2 * bends as i16 + BEHIND_TRACK;
        let drawn: Vec<PartSpec> = columns
            .flat_map(|x| (-TRACK_REACH..=TRACK_REACH).map(move |y| Cell::new(x, y)))
            .map(|cell| PartSpec::new(PartKind::Belt, cell, Dir::East))
            .collect();
        let opening = &airport.sources[hall];
        let turns = (opening.dir.index() + 4 - Dir::East.index()) % 4;
        let there = planner::moved(&drawn, Cell::new(0, 0), opening.cell, turns);
        let is_clear = |cell: Cell| {
            // Bags from the south still have to turn in front of the gates.
            world.layout.is_usable(cell) && (opening.dir != Dir::North || cell.y > BELOW_GATES)
        };
        there.iter().all(|spec| is_clear(spec.cell))
    };
    let most = |hall: usize| (1..MOST_BENDS).take_while(|bends| fits(hall, *bends)).count();
    (0..airport.sources.len()).map(most).collect()
}

impl Yard {
    /// Towers in each row, about as many on both sides.
    fn rows(&self) -> [usize; 2] {
        let mut counts = [0; 2];
        for _ in 0..self.bank.size() {
            let free = (0..counts.len()).filter(|side| counts[*side] < self.room[*side]);
            let Some(side) = free.min_by_key(|side| counts[*side]) else { break };
            counts[side] += 1;
        }
        counts
    }
}

/// On which sides of every hall there is room for another scanner. Halls next to each other
/// share the ground between them, the one with more bags chooses first.
pub fn lanes(world: &World) -> Vec<[bool; 2]> {
    let sources = &world.content.airport.sources;
    let mut taken: Vec<(usize, Dir, i16)> = Vec::new();
    // How far to the right of the first opening, seen by the bags that come out.
    let across = |opening: &sim::content::Opening| match opening.dir {
        Dir::East => opening.cell.y,
        Dir::West => -opening.cell.y,
        Dir::South => -opening.cell.x,
        Dir::North => opening.cell.x,
    };
    let mut halls: Vec<usize> = (0..sources.len()).filter(|hall| !sources[*hall].hatch).collect();
    halls.sort_by_key(|hall| std::cmp::Reverse(bags(world, *hall)));
    taken.extend(halls.iter().map(|hall| (*hall, sources[*hall].dir, across(&sources[*hall]))));
    let mut lanes = vec![[false; 2]; sources.len()];
    for hall in halls {
        let opening = &sources[hall];
        for (side, row) in LANE_ROWS.into_iter().enumerate() {
            let at = across(opening) + row;
            let is_free = taken.iter().all(|(other, dir, taken)| {
                *other == hall || *dir != opening.dir || (taken - at).abs() >= LANE_ROWS[0]
            });
            if is_free {
                lanes[hall][side] = true;
                taken.push((hall, opening.dir, at));
            }
        }
    }
    lanes
}

/// How many towers fit on each side of every hall. Halls that lie close together share the
/// ground between them.
pub fn room(world: &World) -> Vec<[usize; 2]> {
    let airport = &world.content.airport;
    let start = if airport.security { BEHIND_SCANNERS + 3 } else { 3 };
    let sources = &airport.sources;
    let mut room = vec![[0; 2]; sources.len()];
    let mut taken: Vec<(usize, Cell)> = Vec::new();
    for (side, from) in TOWER_ROWS.into_iter().enumerate() {
        for (hall, opening) in sources.iter().enumerate().filter(|(_, opening)| !opening.hatch) {
            let turns = (opening.dir.index() + 4 - Dir::East.index()) % 4;
            // Drawn running east with the belt behind it, then turned to where the hall is.
            let ground = |step: usize| -> Vec<Cell> {
                let x = start + step as i16 * TOWER_LENGTH;
                let drawn: Vec<PartSpec> = (from..from + TOWER_DEPTH)
                    .flat_map(|y| (x..=x + TOWER_LENGTH).map(move |x| Cell::new(x, y)))
                    .map(|cell| PartSpec::new(PartKind::Belt, cell, Dir::East))
                    .collect();
                let there = planner::moved(&drawn, Cell::new(0, 0), opening.cell, turns);
                there.into_iter().map(|spec| spec.cell).collect()
            };
            let is_free = |cell: &Cell| {
                world.layout.is_usable(*cell)
                    && !world.layout.is_low(*cell)
                    && taken.iter().all(|(other, at)| *other == hall || at != cell)
            };
            let count = (0..MOST_TOWERS).take_while(|step| ground(*step).iter().all(is_free));
            room[hall][side] = count.count();
            taken.extend((0..room[hall][side]).flat_map(ground).map(|cell| (hall, cell)));
        }
    }
    room
}

/// Bags that come from a hall tomorrow.
pub fn bags(world: &World, hall: usize) -> usize {
    let arrivals = world.flights.active().flat_map(|(_, flight)| &flight.arrivals);
    arrivals.filter(|bag| usize::from(bag.source) == hall).count()
}

/// Most bags of a hall that wait for their gate at the same time.
pub fn waiting(world: &World, hall: usize) -> usize {
    let mut changes: Vec<(u32, isize)> = Vec::new();
    for (_, flight) in world.flights.active() {
        let mine = flight.arrivals.iter().filter(|bag| usize::from(bag.source) == hall);
        for bag in mine.filter(|bag| bag.tick < flight.open) {
            changes.extend([(bag.tick, 1), (flight.open, -1)]);
        }
    }
    changes.sort_unstable();
    let mut now = 0;
    let counts = changes.into_iter().map(|(_, change)| {
        now += change;
        now
    });
    counts.max().unwrap_or(0).max(0) as usize
}
