//! Racks upstairs, right above the gates, for a hall with check-in on the upper floor and water on the lower one.
//! Every gate has a stack of its own with a way down behind it, so nothing ever waits below.
//!
//! ```text
//!   way down      way down        upper floor
//!   +-<-<-<-+     +-<-<-<-+       gather
//!   # # # # #     # # # # #       racks, two halves for flights that wait together
//!   +-F-F-F-+     +-F-F-F-+       signs for a full way ahead: one rack after the other
//!  ----D------------D------- lost and found
//! ```
//!
//! Halls on the lower floor keep their towers and one belt past all gates.

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::rule::{Condition, Rule, Status};
use sim::world::World;

use super::{End, Idea, LEADS, Plan, Size, TRUNK_ROW, clusters, size};
use crate::canvas::Canvas;
use crate::screened::{self, Hall};
use crate::yard;
use crate::{bot, comb};

/// Columns of a stack, half of them for every second flight.
const WIDTH: i16 = 6;
const HALF: i16 = WIDTH / 2;
/// Fields a rack is long.
const RACK_LENGTH: i16 = 5;
/// Rows between the racks and the wall: a lift, the way down, which is two fields wide, and the belt that gathers.
const BEHIND: i16 = 4;
/// Column in which the halls come together, behind their scanners and readers.
const GATHER: i16 = 11;
/// Row in front of the gates where a counter takes whoever is late.
const LATE: i16 = 6;

/// The upper floor above the lower one, from its first row to its last.
struct Deck {
    top: i16,
    main: i16,
}

/// How much is built: racks in a column, and columns in a half of a stack.
#[derive(Clone, Copy)]
struct Racks {
    depth: i16,
    columns: i16,
}

/// From what is best to what a small purse can pay.
const CHOICES: [Racks; 5] = [
    Racks { depth: 2, columns: 3 },
    Racks { depth: 2, columns: 2 },
    Racks { depth: 1, columns: 3 },
    Racks { depth: 1, columns: 2 },
    Racks { depth: 1, columns: 1 },
];

pub(super) fn plans(world: &World, belts: &[PartKind]) -> Vec<Vec<PartSpec>> {
    let mut plans: Vec<Vec<PartSpec>> = Vec::new();
    for belt in belts {
        for lead in LEADS {
            let sizes = sizes(size(world, Idea::Trunk, *belt, lead));
            let can = |size: &Size, racks: Racks| {
                let place = draw(world, *belt, size, racks)?;
                world.check(&bot::rebuild(world, place.clone())).is_ok().then_some(place)
            };
            // A small purse pays for racks or for scanners. The day says which was right.
            let racks_first = CHOICES
                .into_iter()
                .find_map(|racks| sizes.iter().find_map(|size| can(size, racks)));
            let yards_first = sizes
                .iter()
                .find_map(|size| CHOICES.into_iter().find_map(|racks| can(size, racks)));
            for plan in [racks_first, yards_first].into_iter().flatten() {
                if !plans.contains(&plan) {
                    plans.push(plan);
                }
            }
        }
    }
    plans
}

/// The halls as they should be, and every smaller way down to the smallest.
fn sizes(mut size: Size) -> Vec<Size> {
    let mut sizes = vec![size.clone()];
    while size.shrink() {
        sizes.push(size.clone());
    }
    sizes
}

fn deck(world: &World) -> Option<Deck> {
    let (_, height) = world.layout.size();
    let is_floor = |y: &i16| world.layout.is_usable(Cell::new(GATHER, *y).other_floor());
    let rows: Vec<i16> = (0..height).filter(is_floor).collect();
    Some(Deck { top: *rows.first()?, main: *rows.last()? })
}

fn draw(world: &World, belt: PartKind, size: &Size, racks: Racks) -> Option<Vec<PartSpec>> {
    let deck = deck(world)?;
    let is_upstairs = |hall: &usize| world.content.airport.sources[*hall].cell.is_upstairs();
    let by_gate = world.flights.active().any(|(_, flight)| flight.announced > 0);
    let mut plan =
        Plan { world, canvas: Canvas::default(), belt, by_gate, warm: None, train: None };
    let mut fragile = None;
    // A stack keeps its place on evenings on which its neighbour is not needed.
    let mut places: Vec<i16> = world.content.airport.stands.iter().map(|one| one.cell.x).collect();
    places.sort_unstable();
    for cluster in clusters(world) {
        let pier = cluster.whole;
        let (above, below): (Vec<usize>, Vec<usize>) =
            pier.halls.iter().partition(|h| is_upstairs(h));
        let mut ends: Vec<End> = Vec::new();
        for hall in below {
            let (parts, end) = yard::draw(world, size.yards[hall], &plan.canvas);
            plan.canvas.extend(parts);
            // Its belt goes north where no bags land.
            let lands =
                |x: i16| (0..places.len()).any(|gate| (1..WIDTH).contains(&(x - feed(gate))));
            let column = (end.x + 1..).find(|x| !lands(*x)).unwrap_or(end.x + 1);
            plan.canvas.lay(belt, &[(end.x, end.y), (column - 1, end.y)]);
            let end = Cell::new(column - 1, end.y);
            ends.push(End { hall, cell: end, dir: world.content.airport.sources[hall].dir });
        }
        if ends.is_empty() {
            for (_, x) in &pier.gates {
                plan.canvas.lay(belt, &[(*x, TRUNK_ROW - 1), (*x, 0)]);
            }
        } else {
            plan.trunks(&pier, &ends, TRUNK_ROW, false);
        }
        for hall in &above {
            let row = world.content.airport.sources[*hall].cell.y;
            fragile = fragile.or(Hall::of(world, *hall, row).fragile);
            plan.canvas.extend(yard::scanners(world, size.yards[*hall], row));
            plan.canvas.lay(belt, &[(yard::BEHIND_SCANNERS, row), (GATHER, row)]);
            let reader = Cell::new(GATHER - 1, row);
            plan.canvas.put(PartSpec::new(PartKind::Reader, reader, Dir::East));
        }
        let main = Cell::new(GATHER, deck.main).other_floor().y;
        let first = above.iter().map(|hall| world.content.airport.sources[*hall].cell.y).min()?;
        let place_of = |x: i16| places.iter().position(|place| *place == x);
        let end = feed(pier.gates.last().and_then(|(_, x)| place_of(*x))?) + HALF;
        // The counter is two fields wide, and the wall is right below and beside it.
        let is_floor = |x: &i16| world.layout.is_ground(Cell::new(*x + 1, main - 1));
        let end = (feed(0)..=end).rev().find(is_floor)?;
        plan.canvas.lay(belt, &[(GATHER, first), (GATHER, main), (end, main), (end, main - 1)]);
        let counter = Cell::new(end, main - 1);
        plan.canvas.put(PartSpec::new(PartKind::LostFound, counter, Dir::North));
        for (stand, x) in &pier.gates {
            let index = place_of(*x)?;
            let (feed, is_last) = (feed(index), index + 1 == places.len());
            plan.stack(&deck, racks, feed, *stand);
            let landing = plan.way_down(&deck, feed, fragile);
            // The belt of the lower halls turns off behind the last gate.
            let beside = if is_last { x - 1 } else { x + 1 };
            let way = [(landing.x, landing.y), (beside, landing.y), (beside, 1), (*x, 1)];
            plan.canvas.lay(belt, &way);
            // Whoever missed the plane would stand in front of the shut door, and all others behind.
            let sign = PartSpec::new(PartKind::Diverter, Cell::new(beside, LATE), Dir::North);
            plan.canvas.put(sign.mirrored(true).with_rule(Rule::status(Status::Late)));
            let counter = Cell::new(beside - 1, LATE);
            plan.canvas.put(PartSpec::new(PartKind::LostFound, counter, Dir::West));
        }
    }
    Some(plan.canvas.finish())
}

/// Bags take the other way while the one ahead stands still.
fn when_full() -> Rule {
    Rule { condition: Condition::None, except: false, full: true }
}

/// Column in which the bags of a gate come together, counted from the west.
const fn feed(gate: usize) -> i16 {
    GATHER + HALF + gate as i16 * WIDTH
}

impl Plan<'_> {
    /// The racks of a gate. Flights that wait at the same time share them by the number of their bags.
    fn stack(&mut self, deck: &Deck, racks: Racks, feed: i16, stand: u8) {
        let on_stand = self.world.flights.active().filter(|(_, flight)| flight.stand == stand);
        let mut flights: Vec<u8> = on_stand.map(|(id, _)| id).collect();
        flights.sort_by_key(|id| self.world.flights.get(*id).open);
        if flights.is_empty() {
            return;
        }
        let above = |y: i16| Cell::new(0, y).other_floor().y;
        let (main, gather) = (above(deck.main), above(deck.top + BEHIND - 1));
        let is_floor = |x: i16, y: i16| self.world.layout.is_usable(Cell::new(x, y));
        // Behind a pillar in the belt that gathers nothing can be reached.
        let reach = |step: i16| {
            let columns = (0..racks.columns).map(move |away| feed + away * step);
            columns.take_while(|x| is_floor(*x, gather)).last().unwrap_or(feed)
        };
        let (first, last) = (reach(-1), reach(1).max(feed));
        let last = if is_floor(last + 1, gather) && last == feed + racks.columns - 1 {
            last + 1
        } else {
            last
        };
        // Behind the last stack stands the counter.
        let is_free = |x: &i16| self.canvas.at(Cell::new(*x, main - 1)).is_none();
        let last = (first..=last).rev().find(is_free).unwrap_or(first);
        let is_open = |x: i16| (gather..main).all(|y| is_floor(x, y));
        let groups: Vec<Vec<u8>> = if comb::wait_together(self.world, &flights) {
            (0..2).map(|half| flights.iter().copied().skip(half).step_by(2).collect()).collect()
        } else {
            vec![flights.clone()]
        };
        let need = |group: &Vec<u8>| {
            group.iter().map(|id| comb::early_bags(self.world, *id)).max().unwrap_or(0) + 1
        };
        let count = |from: i16, to: i16| (from..=to).filter(|x| is_open(*x)).count().max(1);
        // The last column of the first group: where the fuller half is as empty as it can be.
        let border = match &groups[..] {
            [one, other] => (first..last)
                .min_by_key(|x| {
                    let here = need(one) * 100 / count(first, *x);
                    here.max(need(other) * 100 / count(*x + 1, last))
                })
                .unwrap_or(first),
            _ => last,
        };
        let open: Vec<i16> = (first..=last).filter(|x| is_open(*x)).collect();
        let halves = [(border, first, Dir::West), (border + 1, last, Dir::East)];
        for (group, (door, end, out)) in groups.into_iter().zip(halves) {
            let sign = PartSpec::new(PartKind::Diverter, Cell::new(door, main), Dir::East);
            self.canvas.put(sign.mirrored(true).with_rule(Rule::flights(group)));
            let step = if out == Dir::West { -1 } else { 1 };
            let columns: Vec<i16> =
                (0..=(end - door).abs()).map(|away| door + away * step).collect();
            let Some(outermost) = columns.iter().rev().find(|x| open.contains(x)) else { continue };
            for x in columns.iter().copied().take_while(|x| *x != *outermost + step) {
                let cell = Cell::new(x, main - 1);
                let dir = if x == door { Dir::North } else { out };
                let share = match (x == *outermost, open.contains(&x)) {
                    (true, _) => PartSpec::new(self.belt, cell, Dir::North),
                    // A splitter would let bags out on the main belt below.
                    (_, true) => PartSpec::new(PartKind::Diverter, cell, dir)
                        .mirrored((x == door) == (out == Dir::West))
                        .with_rule(when_full()),
                    _ => PartSpec::new(self.belt, cell, out),
                };
                self.canvas.put(share);
            }
        }
        for x in open {
            for step in 0..racks.depth {
                let rack = Cell::new(x, main - 2 - step * RACK_LENGTH);
                self.canvas.put(PartSpec::new(PartKind::Store, rack, Dir::North));
            }
            let behind = main - 2 - racks.depth * RACK_LENGTH;
            self.canvas.lay(self.belt, &[(x, behind), (x, gather)]);
        }
        self.canvas.lay(self.belt, &[(first, gather), (feed, gather)]);
        self.canvas.lay(self.belt, &[(last, gather), (feed, gather)]);
    }

    /// Behind the racks: down, careful with what would break. Says where the bags arrive.
    fn way_down(&mut self, deck: &Deck, feed: i16, fragile: Option<sim::bag::BagKind>) -> Cell {
        let row = Cell::new(0, deck.top + BEHIND - 3).other_floor().y;
        self.canvas.lay(self.belt, &[(feed, row + 2), (feed, row), (feed + 1, row)]);
        self.canvas.extend(screened::way_down(self.belt, (feed + 1, row), fragile));
        Cell::new(feed + 4, row).downstairs()
    }
}
