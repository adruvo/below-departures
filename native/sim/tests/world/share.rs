//! Codes from strangers: a good one builds the same airport, a bad one does nothing at all.

use std::sync::Arc;

use proptest::prelude::*;
use sim::Command;
use sim::bag::BagKind;
use sim::content::{Content, Names};
use sim::grid::{Cell, Dir};
use sim::order::Order;
use sim::part::{Config, PartKind, PartSpec};
use sim::rule::{Rule, Status};
use sim::scenario::GUEST;
use sim::share::{ShareError, Shared, Tomorrow};
use sim::world::{Time, World};

use crate::table::{Table, bare, content};

fn belt(x: i16, y: i16) -> PartSpec {
    PartSpec::new(PartKind::Belt, Cell::new(x, y), Dir::East)
}

fn blueprint(parts: Vec<PartSpec>) -> Shared {
    Shared::blueprint(&content("puddleton"), parts)
}

fn bare_with_works() -> Content {
    let mut content = bare();
    content.airport.works = crate::table::content("puddleton").airport.works;
    content.airport.contracts[1].day = 1;
    content
}

/// An airport with a machine, a second contract and colours.
fn busy() -> World {
    let mut table = Table::new(bare_with_works());
    table.belts(PartKind::Belt, &[(1, 5), (8, 5), (8, 1)]);
    table.place(vec![
        PartSpec::new(PartKind::Diverter, Cell::new(4, 5), Dir::East)
            .with_rule(Rule::flights(vec![0, 1])),
    ]);
    table.world.apply(Command::Build { work: "livery_plum".into() }).unwrap();
    let contract = table.world.books.offers[0].clone();
    table.world.apply(Command::SignContract { contract }).unwrap();
    table.world
}

#[test]
fn an_airport_comes_out_of_its_code_as_it_was() {
    let world = busy();
    let shared = world.share();
    let code = shared.encode();
    assert!(code.starts_with("BELOW3-"));
    assert!(code.len() < 700, "{} letters for {} parts", code.len(), world.tiles());
    // A chat breaks long lines.
    let broken = format!(" {}\r\n{}\n", &code[..40], &code[40..]);
    assert_eq!(Shared::decode(&broken), Ok(shared.clone()));

    let mut guest = World::visit(Arc::clone(&world.content), shared.clone(), 5).unwrap();
    assert_eq!(guest.content.play.scenario, GUEST);
    assert_eq!(guest.share(), shared);
    assert_eq!(guest.books.livery, 2);
    guest.apply(Command::OpenDay).unwrap();
    while guest.time == Time::Day {
        guest.step();
        guest.audit().unwrap();
    }
    assert!(guest.report().unwrap().delivered > 0);
}

/// As a player copied it before gates were in the code.
const OLD_CODE: &str = "BELOW1-4tDRvq2S0W7CMAxF_8XPeVgLbKi_MiEUGhcsTBK5KdtU9d_nFMT2grRBnmJf3xwrVxmBemjAksQgCcytaiAOzjGm4FWNVlpkdb5vDHwEOeYSmM4oX9vIwwlUv7TQ1Aba4JPYNs22jqRPW6b9IWWbsmZ9hCN5p4t2yHmzLmCVK7NSkyPRCdo-T04kErTvLPc4wzva69gHjzCZO6C6FGjxOMjlSBLKD2z5Z9gIMjDmc6ehQncJ0FyLnOCLqZSFny3GdL0-TXefsSqVx2sp0Fsp0PoXyOvvPTxBWhYjLYqR6mKk6p-kzfQN";

#[test]
fn a_code_of_the_first_version_still_opens() {
    let shared = Shared::decode(OLD_CODE).unwrap();
    let guest = World::visit(Arc::new(bare_with_works()), shared, 5).unwrap();
    assert_eq!((guest.tiles(), guest.books.livery, guest.books.day), (12, 2, 1));
    // Nobody told where its flight leaves from, so it goes where the belts lead.
    assert_eq!(guest.flights.get(0).stand, 0);
}

#[test]
fn a_guest_has_the_day_of_the_host() {
    let mut world = busy();
    let flight = world.flights.active().map(|(id, _)| id).next().unwrap();
    world.apply(Command::MoveFlight { flight, stand: 3 }).unwrap();
    world.books.day = 9;
    let shared = Shared::decode(&world.share().encode()).unwrap();
    let mut guest = World::visit(Arc::clone(&world.content), shared, 77).unwrap();
    assert_eq!(guest.flights.get(flight).stand, 3);
    assert_eq!((guest.seed, guest.books.day), (world.seed, 9));
    // Nobody sends it anywhere else when a new airline comes.
    guest.apply(Command::OpenDay).unwrap();
    guest.run_until(u32::MAX);
    assert_eq!(guest.flights.get(flight).stand, 3);
}

#[test]
fn a_blueprint_forgets_rules_that_mean_nothing_elsewhere() {
    let diverter =
        |rule: Rule| PartSpec::new(PartKind::Diverter, Cell::new(4, 4), Dir::East).with_rule(rule);
    let world = Table::new(bare()).world;
    let flights = vec![diverter(Rule::flights(vec![1]))];
    let late = vec![diverter(Rule::status(Status::Late))];
    let from = |airport: &str, parts: &Vec<PartSpec>| {
        world.fit_parts(Shared::blueprint(&content(airport), parts.clone()))
    };
    assert_eq!(from("puddleton", &flights), flights);
    assert_eq!(from("meridian", &flights)[0].config, Config::None);
    assert_eq!(from("meridian", &late), late);
    let unknown = vec![diverter(Rule::flights(vec![60]))];
    assert_eq!(from("puddleton", &unknown)[0].config, Config::None);
}

#[test]
fn a_bad_code_says_what_is_wrong() {
    let code = blueprint(vec![belt(2, 2), belt(3, 2)]).encode();
    assert_eq!(Shared::decode(""), Err(ShareError::NoCode));
    assert_eq!(Shared::decode("hello - there"), Err(ShareError::NoCode));
    assert_eq!(Shared::decode(&code.replace("BELOW3", "BELOW9")), Err(ShareError::TooNew));
    assert_eq!(Shared::decode(&code[..code.len() - 2]), Err(ShareError::Damaged));
    assert_eq!(Shared::decode(&"BELOW3-A".repeat(100_000)), Err(ShareError::NoCode));
}

#[test]
fn a_whole_code_with_impossible_contents_is_refused() {
    let refused = |shared: Shared| {
        assert_eq!(Shared::decode(&shared.encode()), Err(ShareError::Impossible));
    };
    refused(blueprint(Vec::new()));
    refused(blueprint(vec![belt(i16::MAX, 2)]));
    refused(blueprint(vec![belt(2, i16::MIN)]));
    refused(blueprint(vec![PartSpec::new(PartKind::Chute, Cell::new(2, 2), Dir::East)]));
    refused(blueprint(vec![belt(2, 2).with_rule(Rule::flights(vec![1]))]));
    refused(blueprint(vec![belt(2, 2); sim::share::MOST_PARTS + 1]));

    let world = busy();
    let good = world.share();
    let visit = |change: &dyn Fn(&mut Shared)| {
        let mut shared = good.clone();
        change(&mut shared);
        let shared = Shared::decode(&shared.encode())?;
        World::visit(Arc::clone(&world.content), shared, 1).map(|world| world.tiles())
    };
    assert!(visit(&|_| {}).is_ok());
    let changes: [&dyn Fn(&mut Shared); 8] = [
        &|shared| *shared = blueprint(vec![belt(1, 1)]),
        &|shared| {
            if let Shared::Airport { airport, .. } = shared {
                *airport = "alpine_halt".into();
            }
        },
        &|shared| {
            if let Shared::Airport { parcels, .. } = shared {
                parcels.push(99);
            }
        },
        &|shared| {
            if let Shared::Airport { works, .. } = shared {
                works.push("moon_base".into());
            }
        },
        &|shared| {
            if let Shared::Airport { works, .. } = shared {
                works.push("livery_plum".into());
            }
        },
        &|shared| {
            if let Shared::Airport { livery, .. } = shared {
                *livery = 1;
            }
        },
        &|shared| {
            if let Shared::Airport { contracts, .. } = shared {
                contracts.push("air_show".into());
            }
        },
        &|shared| {
            if let Shared::Airport { parts, .. } = shared {
                parts.push(belt(8, 5));
            }
        },
    ];
    for (index, change) in changes.iter().enumerate() {
        assert_eq!(visit(change), Err(ShareError::Impossible), "change {index}");
    }
}

/// Any part anywhere, sane or not.
fn any_part() -> impl Strategy<Value = PartSpec> {
    let kinds = prop::sample::select(PartKind::ALL.to_vec());
    let numbers = prop_oneof![0..30_i16, 995..1030_i16, any::<i16>()];
    let config = prop_oneof![
        Just(Config::None),
        any::<u32>().prop_map(Config::Lead),
        (0u32..60).prop_map(|lead| Config::Order { lead, order: Order::Last(BagKind::Box) }),
        any::<u8>().prop_map(Config::Fixed),
        prop::collection::vec(any::<u8>(), 0..4).prop_map(|ids| Config::Rule(Rule::flights(ids))),
        (any::<i16>(), any::<i16>()).prop_map(|(x, y)| Config::Partner(Cell::new(x, y))),
    ];
    (kinds, numbers.clone(), numbers, 0..4_usize, any::<bool>(), config).prop_map(
        |(kind, x, y, dir, mirror, config)| {
            let mut part = PartSpec::new(kind, Cell::new(x, y), Dir::from_index(dir));
            (part.mirror, part.config) = (mirror, config);
            part
        },
    )
}

fn any_code() -> impl Strategy<Value = String> {
    prop::sample::select(vec!["PH", "GG", "EB", "nobody"]).prop_map(str::to_owned)
}

fn any_day() -> impl Strategy<Value = Tomorrow> {
    let day = (any::<u64>(), prop_oneof![1..40_u32, any::<u32>()], 0..200_u32, any::<bool>());
    day.prop_map(|(seed, day, growth, is_calm)| Tomorrow {
        seed,
        day,
        clock: day,
        bags: day,
        growth,
        is_calm,
    })
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(400))]

    /// Whatever somebody pastes, the answer is an answer.
    #[test]
    fn no_text_breaks_the_reader(text in "\\PC*") {
        prop_assert!(Shared::decode(&text).is_err());
        let marked = format!("BELOW3-{text}");
        prop_assert!(Shared::decode(&marked).is_err());
    }

    /// One wrong letter is found.
    #[test]
    fn a_changed_letter_is_noticed(at in 7_usize..60, letter in "[A-Za-z0-9_-]") {
        let code = blueprint((0..12).map(|x| belt(x, 3)).collect()).encode();
        let mut changed = code.clone();
        changed.replace_range(at..=at, &letter);
        let answer = Shared::decode(&changed);
        prop_assert!(changed == code || answer == Err(ShareError::Damaged));
    }

    /// A code made with malice, checksum and all: it is refused, or it can be played.
    #[test]
    fn a_hostile_airport_is_refused_or_works(
        parts in prop::collection::vec(any_part(), 0..5),
        parcels in prop::collection::vec(0..6_usize, 0..3),
        livery in prop_oneof![Just(2_u8), 0..4_u8],
        gates in prop::collection::vec((any_code(), 0..9_u8), 0..3),
        tomorrow in prop::option::of(any_day()),
    ) {
        let shared = Shared::Airport {
            airport: "puddleton".into(),
            names: Names::of(&content("puddleton").airport),
            parcels,
            works: vec!["livery_plum".into()],
            livery,
            contracts: vec!["first_light".into()],
            parts,
            gates,
            tomorrow,
            eve: None,
        };
        let Ok(shared) = Shared::decode(&shared.encode()) else { return Ok(()) };
        let here = Table::new(bare()).world;
        let _ = here.check_edit(&[], &here.fit_parts(shared.clone()));
        if let Ok(mut guest) = World::visit(Arc::new(content("puddleton")), shared, 3) {
            guest.apply(Command::OpenDay).unwrap();
            (0..600).for_each(|_| guest.step());
            prop_assert!(guest.audit().is_ok());
        }
    }
}
