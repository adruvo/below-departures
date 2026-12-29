//! A player who makes one mistake in a machine that works. Whatever it is, the page at night has to
//! name it: the cause and the place, not the jam that came of it. And whoever does literally what the
//! page says must have more bags on time.

use std::collections::BTreeMap;
use std::thread;

use prover::bot::{self, Mind};
use prover::machine::Idea;
use sim::Command;
use sim::cause::{Cause, Damage, Fault};
use sim::grid::{Cell, Dir};
use sim::part::{Config, IN_BACK, OUT_FRONT, PartKind, PartSpec, Port};
use sim::rng::Rng;
use sim::rule::{Condition, Rule, Status};
use sim::tip::Tip;
use sim::world::World;

use crate::content;
use crate::mender::mend;

/// What went wrong in the hand of the player, and what the report may call it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
enum Slip {
    NoBelts,
    HallNotJoined,
    HoleInBelt,
    HoleBeforeGate,
    BeltTurnedRound,
    ArmOnWrongSide,
    BranchTakenAway,
    RuleForgotten,
    GateForgottenInRule,
    RulesSwapped,
    ExceptPressed,
    StrangerInRule,
    FlightMoved,
    GateNotBought,
    HoleInLoop,
    NoReader,
    NoScanner,
    NoSecondLook,
    NoWayOutForMissed,
    NothingHoldsEarlyBags,
    SlowMainBelt,
    HarpsOnTheLoop,
    PramsIntoARack,
    CrossingMadeABelt,
    LostAndFoundInTheWay,
    CartTakenAway,
}

const SLIPS: [Slip; 26] = [
    Slip::NoBelts,
    Slip::HallNotJoined,
    Slip::HoleInBelt,
    Slip::HoleBeforeGate,
    Slip::BeltTurnedRound,
    Slip::ArmOnWrongSide,
    Slip::BranchTakenAway,
    Slip::RuleForgotten,
    Slip::GateForgottenInRule,
    Slip::RulesSwapped,
    Slip::ExceptPressed,
    Slip::StrangerInRule,
    Slip::FlightMoved,
    Slip::GateNotBought,
    Slip::HoleInLoop,
    Slip::NoReader,
    Slip::NoScanner,
    Slip::NoSecondLook,
    Slip::NoWayOutForMissed,
    Slip::NothingHoldsEarlyBags,
    Slip::SlowMainBelt,
    Slip::HarpsOnTheLoop,
    Slip::PramsIntoARack,
    Slip::CrossingMadeABelt,
    Slip::LostAndFoundInTheWay,
    Slip::CartTakenAway,
];

/// The names that fit a mistake. An empty list of places means anywhere.
/// A queue stands in front of its reason, this many fields at most.
const CLOSE: u16 = 4;

struct Truth {
    causes: Vec<Cause>,
    places: Vec<Cell>,
    /// Two streams meet here that did not before.
    crowd: Option<Cell>,
}

fn truth(causes: &[Cause], places: impl IntoIterator<Item = Cell>) -> Truth {
    Truth { causes: causes.to_vec(), places: places.into_iter().collect(), crowd: None }
}

struct Hand<'a> {
    world: &'a mut World,
    rng: Rng,
}

impl Hand<'_> {
    fn specs(&self, is_wanted: impl Fn(&PartSpec) -> bool) -> Vec<PartSpec> {
        let ids = self.world.layout.sorted_ids();
        let specs = ids.into_iter().map(|id| self.world.layout.part(id).spec.clone());
        specs.filter(|spec| is_wanted(spec)).collect()
    }

    fn pick(&mut self, mut from: Vec<PartSpec>) -> Option<PartSpec> {
        self.rng.shuffle(&mut from);
        from.pop()
    }

    fn change(&mut self, remove: Vec<Cell>, place: Vec<PartSpec>) -> Option<()> {
        self.world.books.money = 1_000_000;
        self.world.apply(Command::Edit { remove, place }).ok()
    }

    fn configure(&mut self, cell: Cell, rule: Rule) -> Option<()> {
        self.world.apply(Command::Configure { cell, config: Config::Rule(rule) }).ok()
    }

    /// The cell that hands its bags to the way in at the back of a part.
    fn before(&self, spec: &PartSpec) -> Option<Cell> {
        let back = spec.entries().into_iter().find(|port| port.slot == IN_BACK)?;
        let (part, port) = self.world.layout.feeder(back)?;
        let feeder = &self.world.layout.part(part).spec;
        Some(if feeder.kind.is_belt() { port.cell } else { feeder.cell })
    }

    /// Belts with one belt or machine behind them and something in front.
    fn joints(&self) -> Vec<PartSpec> {
        self.specs(|spec| {
            let fed = spec.entries().into_iter().filter(|p| self.world.layout.feeder(*p).is_some());
            let front = spec.exits().first().copied();
            let leads_on = front.is_some_and(|port| self.world.layout.taker(port).is_some());
            spec.kind.is_belt() && fed.count() == 1 && self.before(spec).is_some() && leads_on
        })
    }

    /// Signs over a way that somebody uses today.
    fn signs(&self) -> Vec<PartSpec> {
        let stands: Vec<u8> = self.world.flights.active().map(|(_, f)| f.stand).collect();
        let flies: Vec<u8> = self.world.flights.active().map(|(id, _)| id).collect();
        self.specs(|spec| match spec.rule().map(|rule| &rule.condition) {
            Some(Condition::Flight { flights }) => flights.iter().any(|id| flies.contains(id)),
            Some(Condition::Gate { gates }) => gates.iter().any(|id| stands.contains(id)),
            _ => false,
        })
    }

    fn side(&self, spec: &PartSpec) -> Port {
        let (slot, _) = spec.exit_side();
        spec.exits().into_iter().find(|port| port.slot == slot).expect("signs have a side")
    }

    /// Makes the mistake, or finds nothing to make it on.
    fn slip(&mut self, slip: Slip) -> Option<Truth> {
        let airport = self.world.content.clone();
        let airport = &airport.airport;
        match slip {
            Slip::NoBelts => {
                let all = self.specs(|spec| !spec.kind.is_fixed());
                self.change(all.iter().map(|spec| spec.cell).collect(), Vec::new())?;
                Some(truth(&[Cause::HallCut], airport.sources.iter().map(|hall| hall.cell)))
            }
            Slip::HallNotJoined => {
                let halls = self.specs(|spec| {
                    let fronts = spec.exits();
                    matches!(spec.kind, PartKind::Source | PartKind::Hatch)
                        && fronts.iter().any(|port| self.world.layout.taker(*port).is_some())
                });
                let hall = self.pick(halls)?;
                self.change(vec![hall.cell.step(hall.dir)], Vec::new())?;
                Some(truth(&[Cause::HallCut], [hall.cell]))
            }
            Slip::HoleInBelt => {
                let belt = self.pick(self.joints())?;
                let before = self.before(&belt)?;
                self.change(vec![belt.cell], Vec::new())?;
                Some(truth(&[Cause::DeadEnd, Cause::HallCut], [before]).or_side(self, before))
            }
            Slip::HoleBeforeGate => {
                let at_gate = self.specs(|spec| {
                    let next = spec.cell.step(spec.dir);
                    spec.kind.is_belt() && self.world.layout.kind_at(next) == Some(PartKind::Chute)
                });
                let belt = self.pick(at_gate)?;
                let ports = belt.entries().into_iter();
                let feeders = ports.filter_map(|port| self.world.layout.feeder(port));
                let before: Vec<Cell> = feeders
                    .map(|(part, port)| {
                        let feeder = &self.world.layout.part(part).spec;
                        // The hole is behind the far end of a store.
                        let is_long = feeder.kind.is_belt() || feeder.kind.is_store();
                        if is_long { port.cell } else { feeder.cell }
                    })
                    .collect();
                self.change(vec![belt.cell], Vec::new())?;
                let truth = truth(&[Cause::DeadEnd], before.clone());
                Some(before.into_iter().fold(truth, |truth, cell| truth.or_side(self, cell)))
            }
            Slip::BeltTurnedRound => {
                let mut belt = self.pick(self.joints())?;
                let before = self.before(&belt)?;
                if belt.cell.dir_to(before) != Some(belt.dir.back()) {
                    return None;
                }
                belt.dir = belt.dir.back();
                self.change(Vec::new(), vec![belt])?;
                Some(truth(&[Cause::DeadEnd, Cause::HallCut], [before]).or_side(self, before))
            }
            Slip::ArmOnWrongSide => {
                let mut arm = self.pick(self.signs())?;
                arm.mirror = !arm.mirror;
                let cell = arm.cell;
                self.change(Vec::new(), vec![arm])?;
                Some(truth(&[Cause::WrongWay], [cell]))
            }
            Slip::BranchTakenAway => {
                let arm = self.pick(self.signs())?;
                let side = self.side(&arm);
                let first = side.cell.step(side.side);
                let line = self.world.layout.part_at(first)?.lines;
                let line = line.into_iter().find_map(|id| self.world.network.get(id))?;
                let cells = line.lanes.iter().map(|lane| lane.cell);
                let belts = |cell: &Cell| {
                    self.world.layout.kind_at(*cell).is_some_and(|kind| !kind.is_fixed())
                        && *cell != arm.cell
                };
                let remove: Vec<Cell> = cells.filter(belts).collect();
                self.change(remove, Vec::new())?;
                Some(truth(&[Cause::NoSideBelt, Cause::WrongWay, Cause::DeadEnd], []))
            }
            Slip::RuleForgotten => {
                let arm = self.pick(self.signs())?;
                self.configure(arm.cell, Rule::default())?;
                Some(truth(&[Cause::NoRule, Cause::NoExit], [arm.cell]).or_beside())
            }
            Slip::GateForgottenInRule => {
                let arm = self.pick(self.signs())?;
                let mut rule = arm.rule()?.clone();
                self.forget_one(&mut rule)?;
                self.configure(arm.cell, rule)?;
                Some(truth(&[Cause::NoExit, Cause::NoRule], [arm.cell]).or_beside())
            }
            Slip::RulesSwapped => {
                let one = self.pick(self.signs())?;
                let others = self.signs().into_iter().filter(|other| other.rule() != one.rule());
                let two = self.pick(others.collect())?;
                self.configure(one.cell, two.rule()?.clone())?;
                self.configure(two.cell, one.rule()?.clone())?;
                Some(truth(&[Cause::NoExit, Cause::SentAway], [one.cell, two.cell]).or_beside())
            }
            Slip::ExceptPressed => {
                let arm = self.pick(self.signs())?;
                let rule = Rule { except: true, ..arm.rule()?.clone() };
                self.configure(arm.cell, rule)?;
                Some(truth(&[Cause::SentAway, Cause::NoExit], [arm.cell]).or_beside())
            }
            Slip::StrangerInRule => {
                let one = self.pick(self.signs())?;
                let others = self.signs().into_iter().filter(|other| other.rule() != one.rule());
                let two = self.pick(others.collect())?;
                let mut rule = one.rule()?.clone();
                join(&mut rule, two.rule()?)?;
                self.configure(one.cell, rule)?;
                Some(truth(&[Cause::SentAway], [one.cell]))
            }
            Slip::FlightMoved => {
                let stands = 0..airport.stands.len() as u8;
                let used: Vec<u8> = self.world.flights.active().map(|(_, f)| f.stand).collect();
                let flights: Vec<u8> = self.world.flights.active().map(|(id, _)| id).collect();
                let free = stands.filter(|stand| !used.contains(stand));
                let is_bare = |stand: &u8| {
                    let gate = &airport.stands[usize::from(*stand)];
                    let below = gate.cell.step(gate.dir.back());
                    self.world.layout.is_usable(below) && self.world.layout.at(below).is_none()
                };
                let stand = free.into_iter().find(is_bare)?;
                let gate = airport.stands[usize::from(stand)].cell;
                let move_to = |flight: u8| Command::MoveFlight { flight, stand };
                let flight =
                    flights.into_iter().find(|id| self.world.check(&move_to(*id)).is_ok())?;
                self.world.apply(move_to(flight)).ok()?;
                Some(truth(&[Cause::GateCut], [gate]))
            }
            Slip::GateNotBought => {
                let is_closed = |stand: &u8| {
                    let gate = &airport.stands[usize::from(*stand)];
                    !self.world.layout.is_usable(gate.cell.step(gate.dir.back()))
                };
                let stand = (0..airport.stands.len() as u8).find(is_closed)?;
                // No order does this. It happens when every open gate is busy.
                let (flight, _) = self.world.flights.active().next()?;
                self.world.flights.get_mut(flight).stand = stand;
                let same = self.specs(|spec| spec.kind.is_belt()).into_iter().take(1).collect();
                self.change(Vec::new(), same)?;
                let gate = airport.stands[usize::from(stand)].cell;
                Some(truth(&[Cause::GateClosed], [gate]))
            }
            Slip::HoleInLoop => {
                let tiles: Vec<Cell> = {
                    let ring = self.world.network.rings.first()?;
                    ring.tiles.iter().filter(|tile| !tile.station).map(|tile| tile.cell).collect()
                };
                let track = self.pick(self.specs(|spec| tiles.contains(&spec.cell)))?;
                self.change(vec![track.cell], Vec::new())?;
                let around = Dir::ALL.into_iter().map(|dir| track.cell.step(dir));
                Some(truth(&[Cause::OpenRing], around))
            }
            Slip::NoReader => {
                let readers = self.specs(|spec| spec.kind == PartKind::Reader);
                let signs: Vec<Cell> = self.signs().iter().map(|spec| spec.cell).collect();
                self.make_belts(&readers)?;
                Some(truth(&[Cause::NotRead], signs))
            }
            Slip::NoScanner => {
                let is_scanner =
                    |spec: &PartSpec| matches!(spec.kind, PartKind::Scanner | PartKind::BigScanner);
                let scanners = self.specs(is_scanner);
                self.make_belts(&scanners)?;
                Some(truth(&[Cause::NotScreened], airport.stands.iter().map(|gate| gate.cell)))
            }
            Slip::NoSecondLook => {
                let tables = self.specs(|spec| spec.kind == PartKind::SecondLook);
                self.make_belts(&tables)?;
                Some(truth(&[Cause::NoSecondLook], []))
            }
            Slip::NoWayOutForMissed => {
                let late = |spec: &PartSpec| {
                    let by = spec.rule().map(|rule| &rule.condition);
                    by == Some(&Condition::Status { status: Status::Late })
                };
                let exits = self.specs(|spec| spec.kind == PartKind::SorterExit && late(spec));
                exits.first()?;
                for exit in exits {
                    let track = PartSpec::new(PartKind::SorterTrack, exit.cell, exit.dir);
                    self.change(Vec::new(), vec![track])?;
                }
                // Somebody has to miss a plane: one flight closes before its bags are through.
                let id =
                    self.world.flights.active().min_by_key(|(_, f)| f.close).map(|(id, _)| id)?;
                let flight = self.world.flights.get_mut(id);
                flight.close = (flight.open + flight.close) / 2;
                Some(truth(&[Cause::MissedBags, Cause::LongWay, Cause::HeldTooLong], []))
            }
            Slip::NothingHoldsEarlyBags => {
                let stores = self.specs(|spec| spec.kind.is_store());
                let healthy = harmful(self.world);
                self.make_belts(&stores)?;
                // Where a belt instead of a tower does not meet the next one this is another slip.
                if harmful(self.world) != healthy {
                    return None;
                }
                // Everybody rides at once now, or stands before a gate that is shut.
                let mut causes =
                    vec![Cause::TooEarly, Cause::ShutGate, Cause::RingFull, Cause::TooSlow];
                if self.world.power_limit().is_some() {
                    causes.push(Cause::FuseBlown);
                }
                Some(truth(&causes, []))
            }
            Slip::SlowMainBelt => {
                let quick = self
                    .specs(|spec| matches!(spec.kind, PartKind::FastBelt | PartKind::ExpressBelt));
                quick.first()?;
                let slow = |spec: PartSpec| PartSpec { kind: PartKind::Belt, ..spec };
                self.change(Vec::new(), quick.into_iter().map(slow).collect())?;
                let slow = [Cause::TooSlow, Cause::LongWay, Cause::ExitFull, Cause::HeldTooLong];
                // Slow belts that cross fill up and wait for each other, and what comes too late to a loop without an
                // exit for it stays there and takes the trays of all others.
                Some(truth(&[slow.as_slice(), &[Cause::Circle, Cause::MissedBags]].concat(), []))
            }
            Slip::HarpsOnTheLoop => {
                self.world.network.rings.first()?;
                let exits = self.specs(|spec| spec.kind == PartKind::SorterExit);
                self.repack(sim::bag::BagKind::Instrument);
                Some(truth(&[Cause::Broken], exits.iter().map(|spec| spec.cell)))
            }
            Slip::PramsIntoARack => {
                let racks = self.specs(|spec| spec.kind == PartKind::Store);
                racks.first()?;
                self.repack(sim::bag::BagKind::Pram);
                Some(truth(&[Cause::TooWide], racks.iter().flat_map(PartSpec::cells)))
            }
            Slip::CrossingMadeABelt => {
                let crossing = self.pick(self.specs(|spec| spec.kind == PartKind::Crossing))?;
                let belt = PartSpec::new(PartKind::Belt, crossing.cell, crossing.dir);
                self.change(Vec::new(), vec![belt])?;
                let astray = [
                    Cause::NoCrossing,
                    Cause::SentAway,
                    Cause::NoExit,
                    Cause::GateCut,
                    Cause::DeadEnd,
                ];
                // Who still gets home meets the others there: two streams on one belt.
                Some(truth(&astray, []).or_crowd(crossing.cell))
            }
            Slip::LostAndFoundInTheWay => {
                let counter =
                    |belt: &PartSpec| PartSpec::new(PartKind::LostFound, belt.cell, belt.dir);
                // On any belt with room beside it.
                let is_good = |belt: &PartSpec| {
                    let is_free =
                        |cell: Cell| self.world.layout.kind_at(cell).is_none_or(PartKind::is_belt);
                    counter(belt).cells().all(is_free)
                };
                let belts = self.joints().into_iter().filter(is_good).collect();
                let belt = self.pick(belts)?;
                self.change(Vec::new(), vec![counter(&belt)])?;
                let truth = truth(&[Cause::GateCut, Cause::DeadEnd], []);
                // It may stand on the first belt beside a sign.
                let beside =
                    |cell: Cell| Dir::ALL.map(|dir| cell.step(dir)).into_iter().collect::<Vec<_>>();
                let near: Vec<Cell> = counter(&belt).cells().flat_map(beside).collect();
                Some(near.into_iter().fold(truth, |truth, cell| truth.or_side(self, cell)))
            }
            Slip::CartTakenAway => {
                let cart = self.pick(self.specs(|spec| spec.kind == PartKind::CartStart))?;
                self.change(vec![cart.cell], Vec::new())?;
                // Another cart may lead there on a longer way, then its sign mends it as well.
                let cut = [Cause::DeadEnd, Cause::GateCut, Cause::HallCut, Cause::NoSideBelt];
                Some(truth(&[cut.as_slice(), &[Cause::NoExit]].concat(), []))
            }
        }
    }

    /// Takes one flight or gate of today out of a rule.
    fn forget_one(&self, rule: &mut Rule) -> Option<()> {
        let active: Vec<(u8, u8)> =
            self.world.flights.active().map(|(id, flight)| (id, flight.stand)).collect();
        let (list, used): (&mut Vec<u8>, Vec<u8>) = match &mut rule.condition {
            Condition::Flight { flights } => (flights, active.iter().map(|(id, _)| *id).collect()),
            Condition::Gate { gates } => (gates, active.iter().map(|(_, gate)| *gate).collect()),
            _ => return None,
        };
        let index = list.iter().position(|id| used.contains(id))?;
        list.remove(index);
        Some(())
    }

    /// Puts plain belts where machines were, along the way bags took through them.
    fn make_belts(&mut self, specs: &[PartSpec]) -> Option<()> {
        specs.first()?;
        let belts = specs.iter().flat_map(|spec| {
            let (long, _) = spec.kind.size();
            // As fast as the belt behind.
            let next = self.before(spec).and_then(|cell| self.world.layout.kind_at(cell));
            let belt = next.filter(|kind| kind.is_belt()).unwrap_or(PartKind::Belt);
            let cells = (0..long).map(|along| spec.cell.offset(spec.dir, along));
            cells.map(|cell| PartSpec::new(belt, cell, spec.dir)).collect::<Vec<_>>()
        });
        self.change(Vec::new(), belts.collect())
    }

    /// Everybody travels with the same thing today.
    fn repack(&mut self, kind: sim::bag::BagKind) {
        for flight in self.world.flights.list.iter_mut().filter(|flight| flight.active) {
            flight.arrivals.iter_mut().for_each(|bag| bag.kind = kind);
        }
    }
}

impl Truth {
    /// When the cell before a hole is a sign or a scanner, it is the side of that part that is open.
    fn or_side(mut self, hand: &Hand, before: Cell) -> Self {
        let has_side = hand.world.layout.part_at(before).is_some_and(|part| {
            let (slot, _) = part.spec.exit_side();
            part.spec.exits().iter().any(|port| port.slot == slot && port.slot != OUT_FRONT)
        });
        if has_side {
            self.causes.extend([Cause::NoSideBelt, Cause::WrongWay]);
        }
        self
    }

    /// Two signs next to each other lead to the same gate: either of them mends it.
    fn or_beside(mut self) -> Self {
        let beside = |cell: &Cell| {
            let mut near = Dir::ALL.map(|dir| cell.step(dir)).to_vec();
            near.push(*cell);
            near
        };
        self.places = self.places.iter().flat_map(beside).collect();
        self
    }

    fn or_crowd(mut self, cell: Cell) -> Self {
        self.crowd = Some(cell);
        self
    }

    fn fits(&self, damage: &Damage) -> bool {
        let far = |cell: Cell| {
            let place = damage.why.place;
            place.x.abs_diff(cell.x) + place.y.abs_diff(cell.y)
        };
        let is_jam = |crowd: Cell| match damage.why.cause {
            Cause::TooSlow => far(crowd) <= CLOSE,
            // A loop of belts that is full has a sign where two belts meet, maybe at its other end.
            Cause::Circle => far(crowd) <= 2 * CLOSE,
            _ => false,
        };
        if self.crowd.is_some_and(is_jam) {
            return true;
        }
        self.causes.contains(&damage.why.cause)
            && (self.places.is_empty() || self.places.contains(&damage.why.place))
    }
}

fn join(rule: &mut Rule, other: &Rule) -> Option<()> {
    let (list, more) = match (&mut rule.condition, &other.condition) {
        (Condition::Flight { flights }, Condition::Flight { flights: more }) => (flights, more),
        (Condition::Gate { gates }, Condition::Gate { gates: more }) => (gates, more),
        _ => return None,
    };
    list.extend(more);
    list.sort_unstable();
    list.dedup();
    Some(())
}

fn lost(world: &World) -> u32 {
    world.report().map_or(0, |report| report.losses.values().sum())
}

/// Winning machines of one airport, on a day of its second half.
fn machines(airport: &'static str, days: u32, idea: Idea) -> World {
    let mut career = bot::play(content(airport), 1, None, Mind::Only(idea), days);
    career.world.effects.clear();
    bot::prepare(&mut career.world, None, Mind::Only(idea));
    career.world
}

#[test]
fn the_report_names_the_real_mistake() {
    let places = [
        // On the first day not all the land is bought.
        ("puddleton", 1, Idea::Comb),
        ("puddleton", 6, Idea::Comb),
        ("puddleton", 8, Idea::Loop),
        ("alpine_halt", 7, Idea::Comb),
        ("old_harbour", 14, Idea::Trunk),
        ("costa_mirage", 1, Idea::Loop),
        ("costa_mirage", 2, Idea::Comb),
        ("fogmoor", 1, Idea::Loop),
        ("costa_mirage", 6, Idea::Trunk),
        ("costa_mirage", 9, Idea::Loop),
        ("old_harbour", 9, Idea::Comb),
        // On the first day there is little of everything, and one mistake looks like another.
        ("old_harbour", 1, Idea::Comb),
        ("costa_mirage", 1, Idea::Comb),
        ("fogmoor", 9, Idea::Hold),
        ("fogmoor", 9, Idea::Loop),
        ("dune_gate", 9, Idea::Carts),
        ("dune_gate", 9, Idea::Isles),
        ("aurora_north", 9, Idea::Trunk),
        ("aurora_north", 9, Idea::Carts),
    ];
    let results: Vec<(Slip, bool, String)> = thread::scope(|scope| {
        let runs: Vec<_> = places
            .into_iter()
            .map(|(airport, days, idea)| scope.spawn(move || confuse(airport, days, idea)))
            .collect();
        runs.into_iter().flat_map(|run| run.join().expect("the day goes on")).collect()
    });
    let mut seen: BTreeMap<Slip, u32> = BTreeMap::new();
    let mut wrong = Vec::new();
    for (slip, is_named, story) in &results {
        *seen.entry(*slip).or_default() += 1;
        if !is_named {
            wrong.push(story);
        }
    }
    assert!(wrong.is_empty(), "{} of {}: {wrong:#?}", wrong.len(), results.len());
    let missing: Vec<&Slip> = SLIPS.iter().filter(|slip| !seen.contains_key(slip)).collect();
    assert!(missing.is_empty(), "never made: {missing:?}");
}

/// What the page says on the evening after a repair that did not help.
fn retold(world: &World) -> String {
    let damages = world.report().map(|report| report.damages.as_slice()).unwrap_or_default();
    format!("{} through {:?}", lost(world), damages.iter().take(3).collect::<Vec<_>>())
}

/// Mistakes that are in the way of somebody who flies today.
fn harmful(world: &mut World) -> Vec<Fault> {
    world.faults().into_iter().filter(|fault| !fault.flights.is_empty()).collect()
}

fn confuse(airport: &'static str, days: u32, idea: Idea) -> Vec<(Slip, bool, String)> {
    let mut machine = machines(airport, days, idea);
    let mut fine = machine.clone();
    bot::run_day(&mut fine);
    let usual = lost(&fine);
    let healthy = harmful(&mut machine);
    let mut results = Vec::new();
    for slip in SLIPS {
        for turn in 0..3 {
            let mut world = machine.clone();
            let mut hand = Hand { world: &mut world, rng: Rng::stream(turn, &[slip as u64]) };
            let Some(truth) = hand.slip(slip) else {
                continue;
            };
            // A second rack may be as good as the first.
            let is_plan = slip < Slip::NoWayOutForMissed || slip == Slip::CrossingMadeABelt;
            let faults = harmful(&mut world);
            if is_plan && faults == healthy {
                continue;
            }
            let warnings = world.faults();
            let mut mended = world.clone();
            bot::run_day(&mut world);
            // Some mistakes do no harm on a quiet day.
            if lost(&world) < usual + 12 {
                continue;
            }
            // What costs the most is told first, and a tired machine has troubles of its own.
            let usually = |damage: &Damage| {
                let same = |other: &&Damage| {
                    (other.why.cause, other.why.place) == (damage.why.cause, damage.why.place)
                };
                let known = fine.report().and_then(|report| report.damages.iter().find(same));
                known.map_or(0, |known| known.cost)
            };
            let tip = world.report().and_then(|report| report.tip.clone());
            if let Some(Tip::Loss { damage, .. }) = &tip
                && usually(damage) * 3 > damage.cost
            {
                continue;
            }
            // Two streams on one belt can bring everything to a stop somewhere else. The night
            // before has to name the break itself then.
            let is_warned = truth.crowd.is_some()
                && warnings.iter().any(|fault| truth.causes.contains(&fault.cause));
            // A jam that lets go at once blows a small fuse, and the dark costs more than the jam. The report
            // has to list the mistake below it then.
            let is_listed = world
                .report()
                .is_some_and(|report| report.damages.iter().any(|damage| truth.fits(damage)));
            let is_named = matches!(&tip, Some(Tip::Loss { damage, .. })
                if truth.fits(damage)
                    || is_warned && damage.why.cause == Cause::Circle
                    || is_listed && damage.why.cause == Cause::FuseBlown);
            let helps = match &tip {
                Some(Tip::Loss { damage, .. }) if mend(&mut mended, &machine, &damage.why) => {
                    bot::run_day(&mut mended);
                    lost(&mended) < lost(&world)
                }
                _ => true,
            };
            let there = tip.as_ref().and_then(|tip| match tip {
                Tip::Loss { damage, .. } => world.layout.part_at(damage.why.place).map(|p| &p.spec),
                Tip::Medal { .. } => None,
            });
            let story = format!(
                "{airport} {idea:?} {slip:?} {turn}: lost {} (usually {usual}, mended {}), expected \
                 {:?} at {:?} or a crowd at {:?}, told {tip:?} {there:?}, all {:?}",
                lost(&world),
                if helps { "less".to_owned() } else { retold(&mended) },
                truth.causes,
                truth.places.iter().take(4).collect::<Vec<_>>(),
                truth.crowd,
                world.report().map(|report| {
                    let told = report.damages.iter().take(6);
                    told.map(|d| (d.bags, d.why.cause, d.why.place)).collect::<Vec<_>>()
                }),
            );
            results.push((slip, is_named && helps, story));
        }
    }
    results
}
