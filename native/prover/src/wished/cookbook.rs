//! The machines the bot knows for each wish.

use sim::bag::BagKind;
use sim::part::PartKind;
use sim::rule::Rule;
use sim::units::TICKS_PER_SECOND;
use sim::wish::Wish;
use sim::world::World;

use super::block::{Piece, When};
use super::boxes;
use super::clock;
use super::recipe::{First, Guest, Line, Recipe, Stage};
use crate::yard;

/// Bags that surely fit into a rack, on a tower's shelves.
const RACK: usize = 18;
const TOWER: usize = 90;
/// Seconds that a loop for the bags of one flight takes once around.
const LAP_ON_TRAYS: u32 = 12;
const LAP_ON_BELTS: u32 = 30;
/// Bags a second that surely go through a gate, and seconds until the first has come from its rack.
const LOADED_A_SECOND: u32 = 3;
const HEAD_START: u32 = 5;
/// The least that a cart is worth it for.
pub(super) const FERRY: i16 = 8;

pub(super) fn racks(bags: usize) -> Piece {
    racks_ahead(bags, 0)
}

pub(super) fn towers(bags: usize) -> Piece {
    towers_ahead(bags, 0)
}

/// The same, and they open so many seconds before their gate does.
pub(super) fn racks_ahead(bags: usize, lead: u32) -> Piece {
    Piece::Racks { count: bags.div_ceil(RACK).max(2), lead }
}

fn towers_ahead(bags: usize, lead: u32) -> Piece {
    Piece::Towers { count: bags.div_ceil(TOWER), lead }
}

pub(super) fn riders(bags: usize, when: When) -> Piece {
    Piece::Loop { bends: yard::bends(bags), when }
}

fn round(bags: usize, when: When) -> Piece {
    Piece::Round { bends: yard::bends(bags), when }
}

/// A box for one half of the bags or a place to wait, whatever it is made of.
type Store = fn(usize, u32) -> Piece;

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
        street: Vec::new(),
    };
    let through = |piece: Piece| vec![Stage::Through(piece)];
    // Where doors are short, whoever wants something else has to be packed all the same.
    let packed = has(&PartKind::BoxMachine).then(|| boxes::beside(&all, best, wish));
    let plain = match wish {
        Wish::Window {} => vec![
            all("a belt over the glass", best, &|_| vec![Stage::Over]),
            all("a loop over the glass", best, &|_| {
                vec![Stage::OverIn(Piece::Loop { bends: 1, when: When::Open })]
            }),
            Recipe {
                name: "everybody over the glass",
                lines: Vec::new(),
                street: vec![Stage::Over],
            },
            all("over the glass and into racks", best, &|guest| {
                vec![Stage::Over, Stage::Through(racks(guest.bags()))]
            }),
            all("over the glass and into towers", best, &|guest| {
                vec![Stage::Over, Stage::Through(towers(guest.bags()))]
            }),
        ],
        Wish::Walk {} => vec![
            all("slow belts", PartKind::Belt, &|_| Vec::new()),
            all("slow belts and racks", PartKind::Belt, &|guest| through(racks(guest.bags()))),
            all("slow belts and a loop", PartKind::Belt, &|guest| {
                through(riders(guest.bags(), When::Open))
            }),
        ],
        Wish::Together { .. } => vec![
            all("a loop until all are there", best, &|guest| {
                through(riders(guest.bags(), guest.when_all_are_there()))
            }),
            all("a loop of belts until all are there", best, &|guest| {
                through(round(guest.bags(), guest.when_all_are_there()))
            }),
            all("towers", best, &|guest| through(towers(guest.bags()))),
            all("racks", best, &|guest| through(racks(guest.bags()))),
            all("towers and a cart", best, &|guest| {
                vec![
                    Stage::Through(towers(guest.bags())),
                    Stage::Through(Piece::Cart { fields: FERRY }),
                ]
            }),
        ],
        Wish::NeckAndNeck { .. } => {
            let start = guests
                .iter()
                .map(|guest| guest.all_there().max(guest.flight.open / TICKS_PER_SECOND));
            let start = start.max().unwrap_or(0);
            vec![
                all("two loops, one hour", best, &|guest| {
                    through(riders(guest.bags(), guest.at(start)))
                }),
                all("two loops of belts, one hour", best, &|guest| {
                    through(round(guest.bags(), guest.at(start)))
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
                all("a cart to a tower on the grate", best, &|guest| {
                    let sleepers = guest.of_kind(*bag);
                    let ferry = Stage::Through(Piece::Cart { fields: FERRY });
                    vec![Stage::Part {
                        by: Some(Rule::kind(*bag)),
                        right: vec![ferry, Stage::Warm(towers(sleepers))],
                        on: through(racks(guest.bags() - sleepers)),
                        first: First::Turns,
                    }]
                }),
                all("everybody naps in racks", best, &|guest| {
                    vec![Stage::Warm(racks(guest.bags()))]
                }),
                all("everybody naps in towers", best, &|guest| {
                    vec![Stage::Warm(towers(guest.bags()))]
                }),
            ]
        }
        Wish::Prompt { .. } => vec![
            all("straight there", best, &|_| Vec::new()),
            all("a cart", best, &|_| through(Piece::Cart { fields: FERRY })),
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
                pairs("two loops of belts that take turns", &|guest, bags| {
                    round(bags, guest.when_all_are_there())
                }),
                pairs("two loops that take turns", &|guest, bags| {
                    riders(bags, guest.when_all_are_there())
                }),
                pairs("two towers that take turns", &|_, bags| towers(bags)),
                pairs("two racks that take turns", &|_, bags| racks(bags)),
            ]
        }
        Wish::Boxed { .. } | Wish::Full { .. } | Wish::Loose {} => boxes::recipes(&all, best, wish),
        Wish::KidGloves { .. } => {
            let down = |name: &'static str, stages: &dyn Fn() -> Vec<Stage>, lift: Piece| Recipe {
                name,
                lines: guests
                    .iter()
                    .map(|guest| guest.line_down(best, stages(), Stage::Through(lift)))
                    .collect(),
                street: Vec::new(),
            };
            vec![
                down("nobody pushes", &Vec::new, Piece::Lifts),
                down("the goods lift", &Vec::new, Piece::GoodsLift),
                down("a cart", &|| through(Piece::Cart { fields: 8 }), Piece::Lifts),
                Recipe {
                    name: "two ways and no arm",
                    lines: guests.iter().map(|guest| two_soft_ways(guest, best)).collect(),
                    street: Vec::new(),
                },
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
                street: Vec::new(),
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
        Wish::Lap {} => {
            // Whoever comes last goes once around too.
            let later = |guest: &Guest, lap: u32| guest.at(guest.all_there() + lap);
            vec![
                all("a lap on trays", best, &|guest| {
                    through(riders(guest.bags(), later(guest, LAP_ON_TRAYS)))
                }),
                all("a lap on belts", best, &|guest| {
                    through(round(guest.bags(), later(guest, LAP_ON_BELTS)))
                }),
            ]
        }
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
        Wish::Unseen {} | Wish::Trickle { .. } | Wish::Before { .. } | Wish::Apart { .. } => vec![
            all("a line of its own", best, &|_| Vec::new()),
            all("a loop of its own", best, &|guest| through(riders(guest.bags(), When::Open))),
            all("a line of its own with towers", best, &|guest| through(towers(guest.bags()))),
            all("a cart", best, &|_| through(Piece::Cart { fields: FERRY })),
        ],
        Wish::OwnCart {} | Wish::ShortHops { .. } => by_cart(&all, best),
        Wish::Dim { .. } | Wish::Hush { .. } | Wish::Show { .. } | Wish::Teams { .. } => {
            clock::recipes(&all, best, wish)
        }
        Wish::Thrifty { .. } => {
            // One slow belt is too slow for a big plane.
            let halves = |name: &'static str, store: &dyn Fn(usize) -> Piece| {
                all(name, PartKind::Belt, &|guest| {
                    let half = || through(store(guest.bags().div_ceil(2)));
                    vec![Stage::Part { by: None, right: half(), on: half(), first: First::Turns }]
                })
            };
            vec![
                all("a slow line of its own", PartKind::Belt, &|_| Vec::new()),
                all("slow belts and racks", PartKind::Belt, &|guest| through(racks(guest.bags()))),
                all("slow belts and towers", PartKind::Belt, &|guest| {
                    through(towers(guest.bags()))
                }),
                Recipe {
                    name: "two slow ways",
                    lines: guests
                        .iter()
                        .map(|guest| two_soft_ways(guest, PartKind::Belt))
                        .collect(),
                    street: Vec::new(),
                },
                halves("two slow ways and racks", &racks),
                halves("two slow ways and towers", &towers),
                all("a line of its own", best, &|_| Vec::new()),
            ]
        }
        Wish::OffLimits { .. } | Wish::Silence { .. } => {
            vec![
                all("a line of its own", best, &|_| Vec::new()),
                all("a line of its own with racks", best, &|guest| through(racks(guest.bags()))),
                all("a line of its own with towers", best, &|guest| through(towers(guest.bags()))),
                all("a cart", best, &|_| through(Piece::Cart { fields: 8 })),
            ]
        }
    };
    packed.into_iter().flatten().chain(plain).collect()
}

/// The stages of the way of every guest.
type Ways<'a> = &'a dyn Fn(&Guest) -> Vec<Stage>;

/// One cart, with whatever fills it in front of it.
fn by_cart(
    all: &dyn Fn(&'static str, PartKind, Ways<'_>) -> Recipe,
    belt: PartKind,
) -> Vec<Recipe> {
    let cart = || Stage::Through(Piece::Cart { fields: FERRY });
    vec![
        all("a cart", belt, &|_| vec![cart()]),
        all("two carts", belt, &|_| vec![cart(), cart()]),
        all("towers and a cart", belt, &|guest| vec![Stage::Through(towers(guest.bags())), cart()]),
        all("racks and a cart", belt, &|guest| vec![Stage::Through(racks(guest.bags())), cart()]),
        all("a loop until all are there and a cart", belt, &|guest| {
            vec![Stage::Through(riders(guest.bags(), guest.when_all_are_there())), cart()]
        }),
    ]
}

/// Everybody goes by turns down two ways, and no arm pushes anybody.
fn two_soft_ways(guest: &Guest, belt: PartKind) -> Line {
    let mut line = guest.line(belt, Vec::new());
    let is_upstairs = guest.world.content.airport.sources[guest.hall()].cell.is_upstairs();
    if is_upstairs {
        line.stages.pop();
    }
    let down = if is_upstairs { vec![Stage::Through(Piece::Lifts)] } else { Vec::new() };
    line.stages.push(Stage::Part { by: None, right: down.clone(), on: down, first: First::Turns });
    line
}

pub(super) type All<'a> =
    dyn Fn(&'static str, PartKind, &dyn Fn(&Guest) -> Vec<Stage>) -> Recipe + 'a;

/// Two lanes, and one of them goes first: by the merge in front of the gate, or because the other one waits until
/// the first has gone.
fn in_order(all: &All, belt: PartKind, kind: BagKind, first: First) -> Vec<Recipe> {
    let ahead = |lane: First| if lane == first { HEAD_START } else { 0 };
    let lanes = |name: &'static str, store: Store| {
        all(name, belt, &|guest| {
            let mine = guest.of_kind(kind);
            vec![Stage::Part {
                by: Some(Rule::kind(kind)),
                right: vec![Stage::Through(store(mine, ahead(First::Right)))],
                on: vec![Stage::Through(store(guest.bags() - mine, ahead(First::On)))],
                first,
            }]
        })
    };
    let later = |name: &'static str, wait: fn(usize, When) -> Piece| {
        all(name, belt, &|guest| {
            let mine = guest.of_kind(kind);
            let others = guest.bags() - mine;
            let ahead = if first == First::On { others } else { mine } as u32;
            let open = guest.flight.open / TICKS_PER_SECOND;
            let gone = open.max(guest.all_there()) + ahead / LOADED_A_SECOND + HEAD_START;
            let (right, on) = match first {
                First::On => (vec![Stage::Through(wait(mine, guest.at(gone)))], vec![]),
                _ => (vec![], vec![Stage::Through(wait(others, guest.at(gone)))]),
            };
            vec![Stage::Part { by: Some(Rule::kind(kind)), right, on, first }]
        })
    };
    vec![
        lanes("two racks and who goes first", racks_ahead),
        lanes("two towers and who goes first", towers_ahead),
        later("a loop for the second", riders),
        later("a loop of belts for the second", round),
    ]
}
