//! Whole machines put together from one idea each: where early bags wait and how all bags get to
//! their gates. The tests use them to prove that an airport can be won in different ways, and
//! that the plainest of them, racks in front of every gate on one belt, is not enough later on.
//!
//! Every pier is a machine of its own. Its halls lie west, east or south of it, its gates north.

use std::collections::BTreeMap;

use sim::arrival::Setting;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::world::World;

use crate::bot;
use crate::canvas::Canvas;
use crate::comb::{self, Fan, Style};
use crate::yard::{self, Bank, TOWER, Yard};

use self::piers::{Cluster, Hatch, Pier, clusters};
use self::trains::Train;

mod ferry;
mod home;
mod loft;
mod piers;
pub(crate) mod ring;
mod trains;
mod trunk;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum Idea {
    /// Racks in front of every gate, one main belt past all of them. Bags from everywhere are led
    /// to its start.
    Comb,
    /// Towers behind check-in, a belt from each hall past all gates. Carts bring connecting bags.
    Trunk,
    /// Towers behind check-in, one sorter loop below all gates. Where nothing high fits the loop is
    /// so long that early bags ride on it until their gate is known.
    Loop,
    /// A loop behind each hall on which its early bags ride, and belts past all gates.
    Hold,
    /// Sorted by the part of the airport behind each hall, then by cart to a short belt there.
    Carts,
    /// The same with a small sorter loop in each part.
    Isles,
    /// Racks upstairs, a stack above every gate with a way down of its own.
    Loft,
    /// A trunk whose belts take a rest: bars in front of the first gate stand shut while the fuse is warm.
    Shifts,
    /// Towers let one flight after the other out, a box machine behind them packs it, and one belt a hall
    /// brings the boxes past all gates.
    Hours,
    /// Everything runs loose to its gate and is packed there. The boxes wait in a train in front of the door.
    Doors,
    /// Every pier has a machine of its own, see [`MIXES`].
    Mix(usize),
}

/// Machines for the piers of an airport, from west to east.
pub const MIXES: [[Idea; 4]; 2] = [
    [Idea::Loop, Idea::Trunk, Idea::Carts, Idea::Loop],
    [Idea::Hold, Idea::Comb, Idea::Isles, Idea::Trunk],
];

impl Idea {
    /// Every one there is, with the name the examples know it by.
    pub const ALL: [(&str, Idea); 12] = [
        ("comb", Idea::Comb),
        ("trunk", Idea::Trunk),
        ("loop", Idea::Loop),
        ("hold", Idea::Hold),
        ("carts", Idea::Carts),
        ("isles", Idea::Isles),
        ("loft", Idea::Loft),
        ("shifts", Idea::Shifts),
        ("hours", Idea::Hours),
        ("doors", Idea::Doors),
        ("mix", Idea::Mix(0)),
        ("mix2", Idea::Mix(1)),
    ];

    pub fn named(name: &str) -> Option<Idea> {
        Idea::ALL.into_iter().find(|(other, _)| *other == name).map(|(_, idea)| idea)
    }

    /// What its friends build until they can have its parts.
    pub fn instead(self) -> Vec<Idea> {
        match self {
            Idea::Isles => vec![Idea::Carts, Idea::Trunk],
            _ => vec![Idea::Trunk, Idea::Comb],
        }
    }

    /// The machine for one of the piers, as long as its parts are there.
    fn at(self, world: &World, pier: usize) -> Idea {
        match self {
            Idea::Mix(mix) => {
                let mine = MIXES[mix % MIXES.len()][pier % 4];
                if mine.has_all(world) { mine } else { Idea::Trunk }
            }
            idea => idea,
        }
    }

    /// Whether it needs loops, or carts.
    pub fn has_all(self, world: &World) -> bool {
        let has = |part: &PartKind| world.books.parts.contains(part);
        match self {
            Idea::Comb | Idea::Trunk => true,
            Idea::Loop | Idea::Hold => has(&PartKind::SorterTrack),
            Idea::Carts => has(&PartKind::CartStart),
            Idea::Shifts => world.sells(PartKind::HoldBar) && world.knows(Setting::WatchFuse),
            Idea::Hours | Idea::Doors => has(&PartKind::BoxMachine),
            Idea::Isles => has(&PartKind::CartStart) && has(&PartKind::SorterTrack),
            Idea::Loft => {
                let is_upstairs =
                    world.content.airport.sources.iter().any(|hall| hall.cell.is_upstairs());
                is_upstairs && has(&PartKind::Store) && has(&PartKind::Splitter)
            }
            Idea::Mix(_) => !world.content.airport.piers.is_empty(),
        }
    }
}

/// Row of the first main belt when nothing stands between it and the gates.
const TRUNK_ROW: i16 = 2;
/// With hatches between the gates it leaves room for their readers.
const TRUNK_ROW_WITH_HATCHES: i16 = 4;
/// Tries the bot has for the time towers let bags go before a gate opens.
const LEADS: [u32; 3] = [12, 24, 4];
/// The same with a box machine behind the towers: a whole flight has to be packed when its door opens.
const PACKING: [u32; 4] = [45, 30, 60, 20];
/// And for how warm the fuse may be, in percent, when the first main belt has to wait. The others wait later.
const WARMTHS: [i16; 3] = [60, 40, 20];

struct Plan<'a> {
    world: &'a World,
    canvas: Canvas,
    belt: PartKind,
    /// Late gates are on the board only when the bags are below already.
    by_gate: bool,
    /// Bars that watch the fuse, and how warm it may be for the first.
    warm: Option<u32>,
    /// Room for a train of boxes in front of every gate.
    train: Option<Train>,
}

/// What a plan is drawn with. It gets smaller until the money is enough.
#[derive(Clone)]
struct Size {
    yards: Vec<Yard>,
    /// Bends of the big loop of each pier where early bags ride on it.
    teeth: BTreeMap<usize, i16>,
}

/// All plans of an idea for tomorrow that the airport can pay, the biggest of each kind.
pub fn plans(world: &World, idea: Idea) -> Vec<Vec<PartSpec>> {
    let has = |part: &PartKind| world.books.parts.contains(part);
    let belts = [PartKind::ExpressBelt, PartKind::FastBelt, PartKind::Belt];
    let mut plans: Vec<Vec<PartSpec>> = Vec::new();
    if !idea.has_all(world) {
        return plans;
    }
    if idea == Idea::Loft {
        let known: Vec<PartKind> = belts.into_iter().filter(has).take(1).collect();
        return loft::plans(world, &known);
    }
    for belt in belts.into_iter().filter(has).take(2) {
        let deepest = deepest(world, idea);
        let kinds: Vec<(u32, i16)> = match idea {
            Idea::Shifts => {
                let leads = |warm: i16| LEADS.into_iter().map(move |lead| (lead, warm));
                WARMTHS.into_iter().flat_map(leads).collect()
            }
            Idea::Comb => (1..=deepest).rev().map(|depth| (0, depth)).collect(),
            Idea::Hours => PACKING.into_iter().map(|lead| (lead, deepest)).collect(),
            _ => LEADS.into_iter().map(|lead| (lead, deepest)).collect(),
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
    let mut size = size(world, idea, belt, lead);
    loop {
        let place = draw(world, idea, belt, &size, depth);
        if world.check(&bot::rebuild(world, place.clone())).is_ok() {
            return Some(with_racks(world, idea, place, belt, depth));
        }
        if !size.shrink() {
            return None;
        }
    }
}

impl Size {
    /// One thing less. False when nothing is left to leave out.
    fn shrink(&mut self) -> bool {
        if let Some(teeth) = self.teeth.values_mut().max().filter(|teeth| **teeth > 0) {
            *teeth -= 1;
            return true;
        }
        let bank = self.yards.iter_mut().max_by_key(|yard| yard.bank.size());
        if let Some(yard) = bank.filter(|yard| yard.bank.size() > 0) {
            yard.bank.shrink();
            return true;
        }
        let lanes = self.yards.iter_mut().max_by_key(|yard| yard.scanners);
        if let Some(yard) = lanes.filter(|yard| yard.scanners > 1) {
            yard.scanners -= 1;
            return true;
        }
        false
    }
}

/// What stands behind every hall when money does not matter.
fn size(world: &World, idea: Idea, belt: PartKind, lead: u32) -> Size {
    let has_towers = world.books.parts.contains(&PartKind::Tower);
    let lanes = yard::lanes(world);
    let mut ideas = vec![idea.at(world, 0); world.content.airport.sources.len()];
    for cluster in clusters(world) {
        for hall in cluster.whole.halls {
            ideas[hall] = idea.at(world, cluster.whole.number);
        }
    }
    let (room, tracks) = (yard::room(world), yard::room_for_track(world));
    let yards = (0..ideas.len()).map(|hall| {
        let waiting = yard::waiting(world, hall);
        let bank = match ideas[hall] {
            Idea::Comb | Idea::Doors => Bank::None,
            Idea::Hold => Bank::Track(yard::bends(waiting).min(tracks[hall])),
            _ if has_towers => {
                Bank::Towers(waiting.div_ceil(TOWER).min(room[hall][0] + room[hall][1]))
            }
            _ => Bank::None,
        };
        let scanners = yard::bags(world, hall).div_ceil(BAGS_A_SCANNER).clamp(1, MOST_SCANNERS);
        let packs = ideas[hall] == Idea::Hours;
        let boxes = packs || ideas[hall] == Idea::Doors;
        let odd = yard::odd(world, hall).filter(|_| boxes && has_towers);
        // A machine has to fit between the towers and the main belts.
        let deepest = if packs { yard::BESIDE_ODD } else { usize::MAX };
        let room = room[hall].map(|fits| fits.min(deepest));
        Yard { hall, belt, lanes: lanes[hall], scanners, bank, room, lead, packs, odd }
    });
    let mut teeth = BTreeMap::new();
    for Cluster { whole, .. } in clusters(world) {
        let homeless = whole.halls.iter().filter(|hall| !has_towers || room[**hall] == [0; 2]);
        let waiting: usize = homeless.map(|hall| yard::waiting(world, *hall)).sum();
        if idea.at(world, whole.number) == Idea::Loop && waiting > 0 {
            teeth.insert(whole.number, ring::teeth(waiting, ring::room_below(world, &whole.halls)));
        }
    }
    Size { yards: yards.collect(), teeth }
}

/// How many racks deep the combs of an idea are at most. Next to other machines the yards need the
/// ground in the south.
fn deepest(world: &World, idea: Idea) -> i16 {
    if idea == Idea::Shifts {
        return WARMTHS[0];
    }
    let deepest = comb::deepest(world);
    if matches!(idea, Idea::Mix(_)) { deepest.min(MIXED_DEPTH) } else { deepest }
}

/// The plan of an idea with everything it could wish for, whether it can be built or not.
pub fn sketches(world: &World, idea: Idea) -> Vec<Vec<PartSpec>> {
    if idea == Idea::Loft {
        return plans(world, idea);
    }
    let belt = PartKind::ExpressBelt;
    let deepest = deepest(world, idea);
    let draw = |lead: u32| draw(world, idea, belt, &size(world, idea, belt, lead), deepest);
    let leads = if idea == Idea::Hours { &PACKING[..] } else { &LEADS };
    leads.iter().copied().map(draw).collect()
}

const MIXED_DEPTH: i16 = 2;
const BAGS_A_SCANNER: usize = 60;
const MOST_SCANNERS: usize = 3;

/// Where the bags of a hall are handed on, and which way they go there.
#[derive(Clone, Copy)]
struct End {
    hall: usize,
    cell: Cell,
    dir: Dir,
}

fn draw(world: &World, idea: Idea, belt: PartKind, size: &Size, depth: i16) -> Vec<PartSpec> {
    let by_gate = world.flights.active().any(|(_, flight)| flight.announced > 0);
    let canvas = Canvas::default();
    let mut plan = Plan { world, canvas, belt, by_gate, warm: None, train: None };
    for Cluster { whole: pier, parts } in clusters(world) {
        let mut ends: Vec<End> = Vec::new();
        let is_upstairs = |hall: usize| world.content.airport.sources[hall].cell.is_upstairs();
        let (above, below): (Vec<usize>, Vec<usize>) =
            pier.halls.iter().copied().partition(|hall| is_upstairs(*hall));
        for hall in below.into_iter().chain(above) {
            let (parts, end) = yard::draw(world, size.yards[hall], &plan.canvas);
            plan.canvas.extend(parts);
            ends.push(End { hall, cell: end, dir: world.content.airport.sources[hall].dir });
        }
        ends.sort_by_key(|end| end.hall);

        match idea.at(world, pier.number) {
            Idea::Loop => {
                let teeth = size.teeth.get(&pier.number).copied().unwrap_or_default();
                plan.circle(&pier, &ends, teeth);
            }
            Idea::Comb => plan.trunks(&pier, &ends, comb_style(belt, depth).main_row(), false),
            Idea::Carts => plan.ferry(&parts, &ends, false),
            Idea::Shifts => {
                plan.warm = Some(depth as u32);
                plan.trunks(&pier, &ends, TRUNK_ROW, true);
            }
            Idea::Isles => plan.ferry(&parts, &ends, true),
            Idea::Hours | Idea::Doors => {
                let train = plan.train_for(&pier, idea.at(world, pier.number) == Idea::Doors);
                plan.train = Some(train);
                plan.trunks(&pier, &ends, train.trunks, true);
            }
            _ if pier.hatches.is_empty() => plan.trunks(&pier, &ends, TRUNK_ROW, true),
            _ => plan.trunks(&pier, &ends, TRUNK_ROW_WITH_HATCHES, true),
        }
    }
    let carts = [Idea::Carts, Idea::Isles];
    let uses_carts = |cluster: &Cluster| carts.contains(&idea.at(world, cluster.whole.number));
    // Tomorrow may bring people home and nobody leaves.
    if carts.contains(&idea) || clusters(world).iter().any(uses_carts) {
        plan.bring_home(idea == Idea::Isles);
    }
    plan.canvas.finish()
}

fn comb_style(belt: PartKind, depth: i16) -> Style {
    Style { main: belt, branch: belt, racks: true, depth, split: true }
}

/// Adds racks between the main belts of combs and their gates, as many as fit and can be paid.
fn with_racks(
    world: &World,
    idea: Idea,
    place: Vec<PartSpec>,
    belt: PartKind,
    depth: i16,
) -> Vec<PartSpec> {
    let has = |part: PartKind| world.books.parts.contains(&part);
    let combs = clusters(world).into_iter().map(|cluster| cluster.whole);
    let combs = combs.filter(|pier| idea.at(world, pier.number) == Idea::Comb);
    let gates: Vec<i16> = combs.flat_map(|pier| pier.gates).map(|(_, x)| x).collect();
    if gates.is_empty() || !has(PartKind::Store) || !has(PartKind::Splitter) {
        return place;
    }
    let style = comb_style(belt, depth);
    let fans = gates.into_iter().map(|x| Fan::alone(world, &place, style, x)).collect();
    comb::grow(world, place, fans, style)
}
