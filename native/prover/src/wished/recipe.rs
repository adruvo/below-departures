//! What a machine for a wish is made of, piece by piece, for each flight that shares the wish.

use sim::bag::{BagKind, Nature};
use sim::flight::Flight;
use sim::part::PartKind;
use sim::rule::Rule;
use sim::units::TICKS_PER_SECOND;
use sim::wish::Wish;
use sim::world::World;

use super::block::{Piece, When};
use crate::yard;

/// Bags that surely fit into a rack, on a tower's shelves and on ten fields of belt.
const RACK: usize = 18;
const TOWER: usize = 90;
const FOLD: usize = 12;
/// Bags a scanner looks at while its flight checks in.
const BAGS_A_SCANNER: usize = 60;
/// Seconds from the last bag at the desk until everybody waits where they should.
const UNDER_WAY: u32 = 14;

/// One thing on the way from the hall to the gate.
#[derive(Clone, Debug)]
pub(super) enum Stage {
    /// Over one of the windows.
    Over,
    Through(Piece),
    /// The same, with its racks on a heated grate.
    Warm(Piece),
    /// The same, with a window below it.
    OverIn(Piece),
    /// Bags of a rule go right, or everybody by turns. In front of the gate they come together.
    Part {
        by: Option<Rule>,
        right: Vec<Stage>,
        on: Vec<Stage>,
        first: First,
    },
}

/// Who goes first where two ways meet.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum First {
    Turns,
    Right,
    On,
}

/// The way of the bags of one flight that come out of one opening.
#[derive(Clone, Debug)]
pub(super) struct Line {
    pub flight: u8,
    pub source: usize,
    pub belt: PartKind,
    pub stages: Vec<Stage>,
}

/// A kind of machine for a wish.
#[derive(Clone, Debug)]
pub struct Recipe {
    pub name: &'static str,
    /// Ways of their own for the flights of the contract.
    pub(super) lines: Vec<Line>,
    /// Or what the whole halls of these flights go through, in front of the machine of everybody.
    pub(super) detour: Vec<Stage>,
}

/// A flight as a recipe sees it.
struct Guest<'a> {
    world: &'a World,
    id: u8,
    flight: &'a Flight,
}

impl Guest<'_> {
    fn hall(&self) -> usize {
        usize::from(self.flight.source)
    }

    fn bags(&self) -> usize {
        self.flight.arrivals.len()
    }

    fn of_kind(&self, kind: BagKind) -> usize {
        self.flight.arrivals.iter().filter(|bag| bag.kind == kind).count()
    }

    fn kinds(&self) -> Vec<BagKind> {
        let def = &self.world.content.airport.flights[usize::from(self.id)];
        def.mix.keys().copied().collect()
    }

    /// Seconds into the day at which the last bag has been checked in and is under way no more.
    fn all_there(&self) -> u32 {
        let last = self.flight.arrivals.iter().map(|bag| bag.tick).max().unwrap_or(0);
        last / TICKS_PER_SECOND + UNDER_WAY
    }

    /// Lets bags go when all of them are there.
    fn when_all_are_there(&self) -> When {
        self.at(self.all_there())
    }

    fn at(&self, second: u32) -> When {
        let close = self.flight.close / TICKS_PER_SECOND;
        When::Closing(close.saturating_sub(second.max(self.flight.open / TICKS_PER_SECOND)))
    }

    fn fragile(&self) -> Option<BagKind> {
        let is_fragile = |kind: &BagKind| self.world.content.bag(*kind).nature == Nature::Fragile;
        self.kinds().into_iter().find(is_fragile)
    }

    /// A line of its own, by way of the scanners and down to the gates.
    fn line(&self, belt: PartKind, stages: Vec<Stage>) -> Line {
        let down = Stage::Through(Piece::Slide { fragile: self.fragile() });
        self.line_down(belt, stages, down)
    }

    fn line_down(&self, belt: PartKind, stages: Vec<Stage>, down: Stage) -> Line {
        let airport = &self.world.content.airport;
        let mut all = Vec::new();
        if airport.security {
            all.push(Stage::Through(self.scanners()));
        }
        all.extend(stages);
        if airport.sources[self.hall()].cell.is_upstairs() {
            all.push(down);
        }
        Line { flight: self.id, source: self.hall(), belt, stages: all }
    }

    fn scanners(&self) -> Piece {
        let count = self.bags().div_ceil(BAGS_A_SCANNER).clamp(1, 3);
        Piece::Scanners { hall: self.hall(), count }
    }
}

fn racks(bags: usize) -> Piece {
    Piece::Racks { count: bags.div_ceil(RACK).max(2), lead: 0 }
}

fn towers(bags: usize) -> Piece {
    Piece::Towers { count: bags.div_ceil(TOWER), lead: 0 }
}

fn queue(bags: usize, when: When) -> Piece {
    Piece::Queue { rows: bags.div_ceil(FOLD), when }
}

fn riders(bags: usize, when: When) -> Piece {
    Piece::Loop { bends: yard::bends(bags), when }
}

fn round(bags: usize, when: When) -> Piece {
    Piece::Round { bends: yard::bends(bags), when }
}

/// A box for one half of the bags or a place to wait, whatever it is made of.
type Store = fn(usize) -> Piece;

/// The machines the bot knows for a wish, the plain ones first.
pub(super) fn recipes(world: &World, wish: &Wish, flights: &[u8]) -> Vec<Recipe> {
    let guests: Vec<Guest> =
        flights.iter().map(|id| Guest { world, id: *id, flight: world.flights.get(*id) }).collect();
    let belts = [PartKind::ExpressBelt, PartKind::FastBelt];
    let has = |part: &PartKind| world.books.parts.contains(part);
    let best = belts.into_iter().find(has).unwrap_or(PartKind::Belt);
    let all = |name: &'static str, belt: PartKind, stages: &dyn Fn(&Guest) -> Vec<Stage>| Recipe {
        name,
        lines: guests.iter().map(|guest| guest.line(belt, stages(guest))).collect(),
        detour: Vec::new(),
    };
    let through = |piece: Piece| vec![Stage::Through(piece)];
    match wish {
        Wish::Window {} => vec![
            all("a belt over the glass", best, &|_| vec![Stage::Over]),
            all("a loop over the glass", best, &|_| {
                vec![Stage::OverIn(Piece::Loop { bends: 1, when: When::Open })]
            }),
            Recipe {
                name: "everybody over the glass",
                lines: Vec::new(),
                detour: vec![Stage::Over],
            },
        ],
        Wish::Walk {} => vec![
            all("slow belts", PartKind::Belt, &|_| Vec::new()),
            all("slow belts and racks", PartKind::Belt, &|guest| through(racks(guest.bags()))),
            all("slow belts and a loop", PartKind::Belt, &|guest| {
                through(riders(guest.bags(), When::Open))
            }),
        ],
        Wish::Together { .. } => vec![
            all("a queue and a sign", best, &|guest| {
                through(queue(guest.bags(), guest.when_all_are_there()))
            }),
            all("a loop until all are there", best, &|guest| {
                through(riders(guest.bags(), guest.when_all_are_there()))
            }),
            all("towers", best, &|guest| through(towers(guest.bags()))),
        ],
        Wish::NeckAndNeck { .. } => {
            let start = guests
                .iter()
                .map(|guest| guest.all_there().max(guest.flight.open / TICKS_PER_SECOND));
            let start = start.max().unwrap_or(0);
            vec![
                all("two queues, one hour", best, &|guest| {
                    through(queue(guest.bags(), guest.at(start)))
                }),
                all("two loops, one hour", best, &|guest| {
                    through(riders(guest.bags(), guest.at(start)))
                }),
            ]
        }
        Wish::Nap { bag, .. } => {
            let sorted = |name: &'static str, nap: &dyn Fn(usize) -> Stage| {
                all(name, best, &|guest| {
                    let sleepers = guest.of_kind(*bag);
                    let others = racks(guest.bags() - sleepers);
                    vec![Stage::Part {
                        by: Some(Rule::kind(*bag)),
                        right: vec![nap(sleepers)],
                        on: through(others),
                        first: First::Turns,
                    }]
                })
            };
            vec![
                sorted("racks on the grate", &|bags| Stage::Warm(racks(bags))),
                sorted("a tower on the grate", &|bags| Stage::Warm(towers(bags))),
            ]
        }
        Wish::Prompt { .. } => vec![
            all("straight there", best, &|_| Vec::new()),
            all("a cart", best, &|_| through(Piece::Cart { fields: 8 })),
        ],
        Wish::FirstIn { bag, .. } => in_order(&all, best, *bag, First::Right),
        Wish::LastIn { bag, .. } => in_order(&all, best, *bag, First::On),
        Wish::Pairs { bags, .. } => {
            let pairs = |name: &'static str, wait: &dyn Fn(&Guest, usize) -> Piece| {
                all(name, best, &|guest| {
                    vec![Stage::Part {
                        by: Some(Rule::kind(bags[0])),
                        right: through(wait(guest, guest.of_kind(bags[0]))),
                        on: through(wait(guest, guest.bags() - guest.of_kind(bags[0]))),
                        first: First::Turns,
                    }]
                })
            };
            vec![
                pairs("two queues that take turns", &|guest, bags| {
                    queue(bags, guest.when_all_are_there())
                }),
                pairs("two loops that take turns", &|guest, bags| {
                    riders(bags, guest.when_all_are_there())
                }),
                pairs("two towers that take turns", &|_, bags| towers(bags)),
            ]
        }
        Wish::KidGloves { .. } => {
            let down = |name: &'static str, stages: &dyn Fn() -> Vec<Stage>, lift: Piece| Recipe {
                name,
                lines: guests
                    .iter()
                    .map(|guest| guest.line_down(best, stages(), Stage::Through(lift)))
                    .collect(),
                detour: Vec::new(),
            };
            vec![
                down("nobody pushes", &Vec::new, Piece::Lifts),
                down("the goods lift", &Vec::new, Piece::GoodsLift),
                down("a cart", &|| through(Piece::Cart { fields: 8 }), Piece::Lifts),
            ]
        }
        Wish::Spread { .. } => {
            let two_ways = |name: &'static str, by: &dyn Fn(&Guest) -> Option<Rule>| Recipe {
                name,
                lines: guests
                    .iter()
                    .map(|guest| {
                        // Shared out before anything else, so that no belt has seen them all.
                        let mut line = guest.line(best, Vec::new());
                        let mut half = guest.scanners();
                        if let Piece::Scanners { count, .. } = &mut half {
                            *count = count.div_ceil(2);
                        }
                        let mut way = std::mem::take(&mut line.stages);
                        if let Some(first) = way.first_mut()
                            && world.content.airport.security
                        {
                            *first = Stage::Through(half);
                        }
                        let (right, on) = (way.clone(), way);
                        let first = First::Turns;
                        line.stages = vec![Stage::Part { by: by(guest), right, on, first }];
                        line
                    })
                    .collect(),
                detour: Vec::new(),
            };
            vec![
                two_ways("two ways by turns", &|_| None),
                two_ways("two ways by kind", &|guest| {
                    let far = |kind: &BagKind| guest.of_kind(*kind).abs_diff(guest.bags() / 2);
                    guest.kinds().into_iter().min_by_key(far).map(Rule::kind)
                }),
            ]
        }
        Wish::Upstairs {} => vec![
            all("racks upstairs", best, &|guest| through(racks(guest.bags()))),
            all("towers upstairs", best, &|guest| through(towers(guest.bags()))),
        ],
        Wish::Lap {} => vec![
            all("a loop until all are there", best, &|guest| {
                through(riders(guest.bags(), guest.when_all_are_there()))
            }),
            all("a loop until the gate opens", best, &|guest| {
                through(riders(guest.bags(), When::Open))
            }),
        ],
        Wish::Ride { fields } => {
            let ride = Stage::Through(Piece::Cart { fields: *fields as i16 });
            vec![
                all("a cart", best, &|_| vec![ride.clone()]),
                all("a tower and a cart", best, &|guest| {
                    vec![Stage::Through(towers(guest.bags())), ride.clone()]
                }),
            ]
        }
        Wish::NeverStill { .. } => vec![
            all("a loop until the gate opens", best, &|guest| {
                through(riders(guest.bags(), When::Open))
            }),
            all("round and round on belts", best, &|guest| {
                through(round(guest.bags(), When::Open))
            }),
        ],
        Wish::Apart { .. }
        | Wish::OffLimits { .. }
        | Wish::Thrifty { .. }
        | Wish::Silence { .. } => {
            vec![
                all("a line of its own", best, &|_| Vec::new()),
                all("a line of its own with racks", best, &|guest| through(racks(guest.bags()))),
                all("a line of its own with towers", best, &|guest| through(towers(guest.bags()))),
                all("a cart", best, &|_| through(Piece::Cart { fields: 8 })),
            ]
        }
    }
}

type All<'a> = dyn Fn(&'static str, PartKind, &dyn Fn(&Guest) -> Vec<Stage>) -> Recipe + 'a;

/// Two lanes, and one of them goes first: by the merge in front of the gate, or because the other one waits until
/// the first has gone.
fn in_order(all: &All, belt: PartKind, kind: BagKind, first: First) -> Vec<Recipe> {
    let lanes = |name: &'static str, store: Store| {
        all(name, belt, &|guest| {
            let mine = guest.of_kind(kind);
            vec![Stage::Part {
                by: Some(Rule::kind(kind)),
                right: vec![Stage::Through(store(mine))],
                on: vec![Stage::Through(store(guest.bags() - mine))],
                first,
            }]
        })
    };
    let later = |name: &'static str, wait: fn(usize, When) -> Piece| {
        all(name, belt, &|guest| {
            let mine = guest.of_kind(kind);
            let others = guest.bags() - mine;
            let (right, on) = match first {
                First::On => (vec![Stage::Through(wait(mine, guest.when_all_are_there()))], vec![]),
                _ => (vec![], vec![Stage::Through(wait(others, guest.when_all_are_there()))]),
            };
            vec![Stage::Part { by: Some(Rule::kind(kind)), right, on, first }]
        })
    };
    vec![
        lanes("two racks and who goes first", racks),
        lanes("two towers and who goes first", towers),
        later("a queue for the second", queue),
        later("a loop for the second", riders),
    ]
}
