//! What each part does, seen from outside: build it, let bags through, look at the result.

use crate::table::{Table, at, bare, belts, flight, to_flight};
use sim::bag::{BagKind, Screening};
use sim::event::Loss;
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, Side};
use sim::rule::{Condition, Rule, Status, TravelClass};
use sim::{Command, CommandError};
use std::collections::BTreeMap;

const BELT: PartKind = PartKind::Belt;

/// A reader at (3, 5), the main belt along row 5, a diverter for PH at (8, 5), chutes at both.
fn sorted_table(content: sim::content::Content) -> Table {
    let mut table = Table::new(content);
    let rule = to_flight(&table.world.content, "PH");
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(BELT, &[(8, 4), (8, 1)]);
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        at(PartKind::Diverter, 8, 5, Dir::East).mirrored(true).with_rule(rule),
    ]);
    table
}

#[test]
fn a_sorted_day_delivers_every_bag() {
    let mut table = sorted_table(bare());
    table.open();
    table.run_day();
    assert_eq!(table.lost(), []);
    assert_eq!((table.delivered("PH"), table.delivered("GG")), (26, 24));
    let report = table.world.report().unwrap();
    assert_eq!(report.on_time, 1000);
    assert!(report.contracts[0].met);
}

#[test]
fn without_a_reader_a_diverter_knows_no_flights() {
    let mut table = sorted_table(bare());
    table.belts(BELT, &[(3, 5), (4, 5)]);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH"), 0);
    assert_eq!(table.lost().iter().filter(|loss| **loss == Loss::WrongPlane).count(), 26);
}

#[test]
fn a_diverter_without_a_side_belt_lets_everything_pass() {
    let mut table = sorted_table(bare());
    table.world.apply(Command::Edit { remove: vec![Cell::new(8, 4)], place: Vec::new() }).unwrap();
    table.open();
    table.run_day();
    assert_eq!(table.delivered("GG"), 24);
    assert_eq!(table.delivered("PH"), 0);
}

#[test]
fn a_belt_that_leads_nowhere_fills_up_and_stops() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (6, 5)]);
    table.open();
    table.run(60 * 20);
    let line = table.world.network.line(table.world.source_line(0));
    assert!(!line.moving);
    assert_eq!(line.standing, line.items().len());
    assert!(line.items().len() >= 7);
    assert!(!table.world.queues[0].is_empty());
}

#[test]
fn belts_shape_themselves() {
    use sim::shape::{BeltShape, belt_shape};
    let mut table = Table::new(bare());
    table.belts(BELT, &[(4, 8), (8, 8), (8, 12)]);
    let shape = |table: &Table, x, y| {
        let layout = &table.world.layout;
        belt_shape(layout, &layout.part_at(Cell::new(x, y)).unwrap().spec)
    };
    assert_eq!(shape(&table, 6, 8), BeltShape::Straight);
    assert_eq!(shape(&table, 8, 8), BeltShape::CurveRight);
    table.belts(BELT, &[(12, 8), (9, 8)]);
    assert_eq!(shape(&table, 8, 8), BeltShape::Merge(0b110));
    table.belts(BELT, &[(8, 5), (8, 7)]);
    assert_eq!(shape(&table, 8, 8), BeltShape::Merge(0b111));
}

/// Two full streams into one belt at (8, 5): PH from the hall at row 5, GG from row 12.
fn merge_table(config: Config) -> (usize, usize) {
    let mut content = bare();
    for code in ["PH", "GG"] {
        let flight = flight(&mut content, code);
        flight.checkin = (1, 20);
        flight.bags = 60;
        flight.mix = BTreeMap::from([(BagKind::Trolley, 1)]);
    }
    flight(&mut content, "GG").source = 1;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(BELT, &[(1, 12), (8, 12), (8, 6)]);
    table.world.apply(Command::Configure { cell: Cell::new(8, 5), config }).unwrap();
    table.open();
    // Until the first bags reach the chute: count who is on the shared belt then.
    table.run(20 * 20);
    let mut counts = (0, 0);
    for x in 9..16 {
        for bag in table.bags_at(x, 5) {
            if bag.source == 0 { counts.0 += 1 } else { counts.1 += 1 }
        }
    }
    counts
}

#[test]
fn a_merge_takes_turns() {
    let (straight, side) = merge_table(Config::First(None));
    assert!(straight.abs_diff(side) <= 1, "{straight} against {side}");
}

#[test]
fn a_merge_with_a_first_side_lets_it_go_first() {
    let (straight, side) = merge_table(Config::First(Some(Side::Back)));
    assert!(straight >= 8 && side <= 1, "{straight} against {side}");
    let (straight, side) = merge_table(Config::First(Some(Side::Right)));
    assert!(side >= 8 && straight <= 1, "{straight} against {side}");
}

#[test]
fn a_splitter_shares_evenly_and_skips_what_is_full() {
    let mut content = bare();
    flight(&mut content, "PH").checkin = (1, 12);
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(BELT, &[(8, 4), (8, 1)]);
    table.place(vec![at(PartKind::Splitter, 8, 5, Dir::East)]);
    table.open();
    // Before the first chute opens, so everybody is still on the belts.
    table.run(20 * 20);
    let total = |table: &Table| {
        let up: usize = (1..5).map(|y| table.bags_at(8, y).len()).sum();
        let on: usize = (9..16).map(|x| table.bags_at(x, 5).len()).sum();
        (up, on)
    };
    let (up, on) = total(&table);
    assert!(up >= 4 && on >= 4, "{up} up, {on} on");
    // A splitter with nothing in front only uses its side.
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (7, 5)]);
    table.belts(BELT, &[(8, 4), (8, 1)]);
    table.place(vec![at(PartKind::Splitter, 8, 5, Dir::East)]);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH"), 26);
}

#[test]
fn two_belts_cross_without_mixing() {
    let mut content = bare();
    flight(&mut content, "GG").source = 1;
    let mut table = Table::new(content);
    // PH (hall 0, row 5) goes to stand 0 over the top, GG (hall 1) crosses its way at (12, 5).
    table.belts(BELT, &[(1, 5), (18, 5), (18, 2), (8, 2), (8, 1)]);
    table.belts(BELT, &[(1, 12), (12, 12), (12, 6)]);
    table.belts(BELT, &[(12, 4), (12, 3)]);
    table.place(vec![
        at(PartKind::Crossing, 12, 5, Dir::East).mirrored(true),
        at(PartKind::Crossing, 12, 2, Dir::West),
    ]);
    // (12, 2) runs west; the second lane comes from its left (south) and leaves north.
    table.belts(BELT, &[(12, 1), (15, 1), (16, 1)]);
    table.place(vec![at(BELT, 16, 1, Dir::North)]);
    table.open();
    table.run_day();
    assert_eq!(table.lost(), []);
    assert_eq!((table.delivered("PH"), table.delivered("GG")), (26, 24));
}

#[test]
fn a_store_holds_bags_until_their_chute_opens() {
    let mut content = bare();
    let early = flight(&mut content, "PH");
    early.checkin = (1, 10);
    early.open = 60;
    early.close = 90;
    early.bags = 14;
    let mut table = sorted_table(content);
    let around = [Cell::new(8, 4), Cell::new(8, 3), Cell::new(8, 2), Cell::new(8, 1)];
    table.world.apply(Command::Edit { remove: around.to_vec(), place: Vec::new() }).unwrap();
    // Move the main belt down: a store needs five tiles below the chute.
    let main: Vec<Cell> = (1..=16).map(|x| Cell::new(x, 5)).collect();
    table.world.apply(Command::Edit { remove: main, place: Vec::new() }).unwrap();
    let rule = to_flight(&table.world.content, "PH");
    table.belts(BELT, &[(1, 5), (2, 5), (2, 8), (17, 8), (17, 1), (16, 1)]);
    table.place(vec![at(BELT, 16, 1, Dir::North), at(BELT, 17, 1, Dir::West)]);
    table.belts(BELT, &[(8, 7), (8, 6)]);
    table.place(vec![
        at(PartKind::Reader, 4, 8, Dir::East),
        at(PartKind::Diverter, 8, 8, Dir::East).mirrored(true).with_rule(rule),
        at(PartKind::Store, 8, 5, Dir::North),
    ]);
    table.open();
    table.run(55 * 20);
    assert_eq!(table.delivered("PH"), 0);
    assert!(table.bags_at(8, 5).len() >= 13, "{}", table.bags_at(8, 5).len());
    assert!(table.delivered("GG") > 5, "the main belt is not blocked");
    table.run_day();
    assert_eq!((table.delivered("PH"), table.lost()), (14, vec![]));
}

fn secure(flagged_goes_right: bool) -> Table {
    let mut content = bare();
    content.airport.security = true;
    flight(&mut content, "PH").bags = 60;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    table.place(vec![at(PartKind::Scanner, 2, 5, Dir::East)]);
    if flagged_goes_right {
        table.belts(BELT, &[(3, 6), (3, 8)]);
        table.place(vec![at(PartKind::LostFound, 3, 9, Dir::South)]);
    }
    table
}

#[test]
fn a_scanner_clears_bags_and_sends_flagged_ones_aside() {
    let mut table = secure(true);
    table.open();
    table.run_day();
    let losses = table.lost();
    let aside = losses.iter().filter(|loss| **loss == Loss::GivenUp).count();
    assert!((1..=12).contains(&aside), "{aside} of 84 are flagged");
    assert!(!losses.contains(&Loss::Unscreened));
    assert!(table.delivered("PH") > 20);
}

#[test]
fn unscreened_bags_never_load() {
    let mut content = bare();
    content.airport.security = true;
    let mut table = sorted_table(content);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH") + table.delivered("GG"), 0);
    assert!(table.lost().contains(&Loss::Unscreened));
}

#[test]
fn the_second_look_clears_flagged_bags() {
    let mut table = secure(false);
    table.belts(BELT, &[(3, 6), (3, 7), (4, 7)]);
    table.place(vec![at(PartKind::SecondLook, 4, 7, Dir::East)]);
    table.belts(BELT, &[(6, 7), (6, 6)]);
    table.open();
    table.run_day();
    assert!(!table.lost().contains(&Loss::Unscreened), "{:?}", table.lost());
    assert!(table.delivered("PH") > 20);
}

#[test]
fn a_sorter_loop_carries_bags_to_their_exits() {
    let mut table = Table::new(bare());
    let ring = sim::planner::ring(Cell::new(6, 4), Cell::new(18, 8), true);
    table.place(ring);
    table.belts(BELT, &[(1, 5), (5, 5)]);
    table.belts(BELT, &[(8, 3), (8, 1)]);
    table.belts(BELT, &[(16, 3), (16, 1)]);
    let content = table.world.content.clone();
    // The top row runs east, so the way out to the north is on the left.
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        at(PartKind::SorterExit, 8, 4, Dir::East)
            .mirrored(true)
            .with_rule(to_flight(&content, "PH")),
        at(PartKind::SorterExit, 16, 4, Dir::East)
            .mirrored(true)
            .with_rule(to_flight(&content, "GG")),
    ]);
    table.open();
    table.run_day();
    assert_eq!(table.lost(), []);
    assert_eq!((table.delivered("PH"), table.delivered("GG")), (26, 24));
}

#[test]
fn long_bags_do_not_get_on_trays() {
    let mut content = bare();
    flight(&mut content, "PH").mix = BTreeMap::from([(BagKind::Skis, 1)]);
    let mut table = Table::new(content);
    table.place(sim::planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    table.belts(BELT, &[(1, 5), (5, 5)]);
    table.open();
    table.run(40 * 20);
    let on_trays = table.world.network.rings[0].trays.iter().flatten();
    assert!(on_trays.map(|id| table.world.bags.get(*id).kind).all(|kind| kind != BagKind::Skis));
    let waiting = table.bags_at(5, 5);
    assert_eq!(waiting[0].kind, BagKind::Skis, "the skis block the way onto the loop");
}

#[test]
fn a_long_bag_slows_down_an_express_line_with_curves() {
    let mut content = bare();
    for code in ["PH", "GG"] {
        flight(&mut content, code).mix = BTreeMap::from([(BagKind::Skis, 1)]);
    }
    let mut table = Table::new(content);
    table.belts(PartKind::ExpressBelt, &[(1, 5), (8, 5), (8, 1)]);
    table.open();
    table.run_until(|world| !world.bags.is_empty());
    table.run(5);
    let line = table.world.network.line(table.world.source_line(0));
    assert!(line.long_bags > 0);
    assert_eq!(line.pace(), sim::units::SPEED_BELT);
}

#[test]
fn late_bags_are_carried_off_and_free_the_chute() {
    let mut content = bare();
    let late = flight(&mut content, "PH");
    late.checkin = (1, 60);
    late.open = 20;
    late.close = 61;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (1, 14), (8, 14), (8, 1)]);
    table.open();
    table.run_day();
    let losses = table.lost();
    assert!(losses.contains(&Loss::Late));
    assert!(table.delivered("PH") > 0);
}

#[test]
fn rules_read_every_property() {
    let mut table = sorted_table(bare());
    table.open();
    table.run_until(|world| !world.bags.is_empty());
    let flights = &table.world.flights;
    let mut bag = table.world.bags.get(table.world.bags.ids().next().unwrap()).clone();
    bag.read = true;
    bag.flight = 0;
    let hit = |condition: Condition, except: bool, bag: &sim::bag::Bag| {
        Rule { condition, except, ..Rule::default() }.matches(bag, flights)
    };
    assert!(!hit(Condition::None, true, &bag));
    assert!(hit(Condition::Airline { airline: "puddle_hopper".into() }, false, &bag));
    assert!(!hit(Condition::Airline { airline: "puddle_hopper".into() }, true, &bag));
    assert!(hit(Condition::TimeLeft { seconds: 100 }, false, &bag));
    assert!(!hit(Condition::TimeLeft { seconds: 10 }, false, &bag));
    assert!(hit(Condition::Status { status: Status::Early }, false, &bag));
    assert!(!hit(Condition::Status { status: Status::Late }, false, &bag));
    assert!(hit(Condition::Kind { kind: bag.kind }, false, &bag));
    bag.priority = true;
    assert!(hit(Condition::Class { class: TravelClass::Priority }, false, &bag));
    assert!(!hit(Condition::Class { class: TravelClass::Standard }, false, &bag));
    bag.screening = Screening::Suspicious;
    assert!(hit(Condition::Status { status: Status::Suspicious }, false, &bag));
    bag.read = false;
    assert!(!hit(Condition::Flight { flights: vec![0] }, false, &bag));
    assert!(!hit(Condition::Flight { flights: vec![1] }, true, &bag));
    assert!(hit(Condition::Status { status: Status::Unread }, false, &bag));
}

#[test]
fn faster_belts_are_faster() {
    let first_delivery = |kind: PartKind| {
        let mut content = bare();
        flight(&mut content, "PH").open = 1;
        let mut table = Table::new(content);
        table.place(belts(kind, &[(1, 5), (8, 5), (8, 1)]));
        table.open();
        while table.events.iter().all(|event| !matches!(event, sim::Event::Delivered { .. })) {
            table.run(1);
        }
        table.world.clock
    };
    let times = [BELT, PartKind::FastBelt, PartKind::ExpressBelt].map(first_delivery);
    assert!(times[0] > times[1] && times[1] > times[2], "{times:?}");
}

#[test]
fn commands_are_refused_for_the_right_reason() {
    let mut table = Table::new(crate::table::content("puddleton"));
    let world = &mut table.world;
    let edit = |spec: sim::part::PartSpec| Command::Edit { remove: Vec::new(), place: vec![spec] };
    let refused = [
        (edit(at(PartKind::Store, 4, 9, Dir::East)), CommandError::Locked),
        (edit(at(PartKind::Chute, 4, 9, Dir::East)), CommandError::Locked),
        (edit(at(BELT, 30, 9, Dir::East)), CommandError::NoGround),
        (edit(at(BELT, 12, 10, Dir::East)), CommandError::Pillar),
        (edit(at(BELT, -1, 10, Dir::East)), CommandError::NoGround),
        (edit(at(BELT, 0, 5, Dir::East)), CommandError::InTheWay),
        (
            Command::Edit { remove: vec![Cell::new(3, 3)], place: vec![] },
            CommandError::NothingThere,
        ),
        (
            Command::Edit {
                remove: vec![],
                place: vec![at(BELT, 4, 9, Dir::East), at(BELT, 4, 9, Dir::West)],
            },
            CommandError::Overlap,
        ),
        (
            Command::Configure { cell: Cell::new(1, 5), config: Config::Rule(Rule::default()) },
            CommandError::WrongConfig,
        ),
        (Command::Undo, CommandError::NothingToUndo),
        (Command::SignContract { contract: "mail_run".into() }, CommandError::NotOffered),
        (Command::Unlock { group: 0 }, CommandError::NotOffered),
        (Command::MoveFlight { flight: 0, stand: 1 }, CommandError::StandTaken),
    ];
    for (command, reason) in refused {
        assert_eq!(world.apply(command.clone()), Err(reason), "{command:?}");
    }
    assert_eq!(world.books.money, world.content.airport.money);
    let many = (6..12)
        .flat_map(|y| (2..12).map(move |x| at(PartKind::Diverter, x, y, Dir::East)))
        .collect();
    assert_eq!(
        world.apply(Command::Edit { remove: vec![], place: many }),
        Err(CommandError::TooExpensive)
    );
}
