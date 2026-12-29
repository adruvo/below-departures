//! What the hand of the player turns into, and the numbers it plans with.

use crate::table::{Table, at, bare, content, flight, to_flight};
use sim::books::Books;
use sim::cause::Cause;
use sim::grid::{Cell, Dir};
use sim::layout::Layout;
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rates;
use sim::{Command, CommandError};

const BELT: PartKind = PartKind::Belt;

fn edit(place: Vec<PartSpec>) -> Command {
    Command::Edit { remove: Vec::new(), place }
}

#[test]
fn a_diverter_on_a_bend_takes_bags_from_where_they_come() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    let place = |table: &Table, kind| {
        planner::machine(&table.world.layout, kind, Cell::new(8, 5), Dir::South, false)
    };
    let diverter = place(&table, PartKind::Diverter);
    assert_eq!((diverter.dir, diverter.exit_side().1), (Dir::East, Dir::North));
    assert_eq!(place(&table, PartKind::Splitter).dir, Dir::East);
    let straight = Cell::new(4, 5);
    let middle =
        planner::machine(&table.world.layout, PartKind::Diverter, straight, Dir::South, false);
    assert_eq!(middle.dir, Dir::East);
}

#[test]
fn a_lost_and_found_turns_to_the_exit_that_leads_to_it() {
    let mut table = Table::new(bare());
    table.place(planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    table.place(vec![at(PartKind::SorterExit, 12, 8, Dir::West).mirrored(true)]);
    let place =
        |cell| planner::machine(&table.world.layout, PartKind::LostFound, cell, Dir::East, false);
    assert_eq!(place(Cell::new(12, 9)).dir, Dir::South);
    assert_eq!(place(Cell::new(14, 11)).dir, Dir::East, "nothing leads here");
}

#[test]
fn nothing_can_be_built_across_a_loop() {
    let mut table = Table::new(bare());
    table.place(planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    let found = at(PartKind::LostFound, 12, 7, Dir::East);
    assert_eq!(table.world.check(&edit(vec![found.clone()])), Err(CommandError::CutsLoop));
    assert_eq!(
        table.world.check(&edit(vec![at(BELT, 12, 8, Dir::South)])),
        Err(CommandError::CutsLoop)
    );
    let on_purpose =
        Command::Edit { remove: vec![Cell::new(12, 8), Cell::new(13, 8)], place: vec![found] };
    assert_eq!(table.world.check(&on_purpose), Ok(()));
}

#[test]
fn a_larger_loop_takes_the_place_of_the_old_one_and_keeps_its_exits() {
    let mut table = Table::new(bare());
    table.place(planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    let rule = to_flight(&table.world.content, "PH");
    table.place(vec![
        at(PartKind::SorterExit, 8, 4, Dir::East).mirrored(true).with_rule(rule.clone()),
        at(PartKind::SorterExit, 12, 8, Dir::West).mirrored(true),
    ]);
    // The other way round, and three rows further down.
    let plan = planner::ring_over(&table.world.layout, Cell::new(6, 4), Cell::new(24, 11), false);
    table.world.apply(Command::Edit { remove: plan.remove, place: plan.place }).unwrap();
    assert_eq!(table.world.network.rings.len(), 1);
    assert_eq!(table.world.network.rings[0].tiles.len(), 2 * (18 + 7));
    let exit = &table.world.layout.part_at(Cell::new(8, 4)).unwrap().spec;
    assert_eq!((exit.dir, exit.exit_side().1), (Dir::West, Dir::North));
    assert_eq!(exit.rule(), Some(&rule));
    assert!(table.world.layout.part_at(Cell::new(12, 8)).is_none());
}

#[test]
fn a_cart_turns_to_the_belts_at_both_ends() {
    let mut table = Table::new(bare());
    table.place(vec![at(BELT, 5, 9, Dir::North), at(BELT, 25, 2, Dir::North)]);
    let (from, to) = (Cell::new(5, 8), Cell::new(25, 4));
    let dirs = |layout: &Layout, turns: usize| -> Vec<Dir> {
        planner::cart_between(layout, from, to, turns).iter().map(|spec| spec.dir).collect()
    };
    assert_eq!(dirs(&table.world.layout, 0), [Dir::North, Dir::North]);
    assert_eq!(dirs(&table.world.layout, 1), [Dir::North, Dir::East], "the key turns the end");
    let empty = Table::new(bare());
    assert_eq!(dirs(&empty.world.layout, 0), [Dir::East, Dir::East]);
}

/// A snake is a flat loop with teeth: one drag for each tooth, from the edge as deep as it shall go.
#[test]
fn a_rectangle_over_the_edge_of_a_loop_leads_the_loop_around() {
    for clockwise in [true, false] {
        let mut table = Table::new(bare());
        table.place(planner::ring(Cell::new(6, 3), Cell::new(13, 4), clockwise));
        let exit = at(PartKind::SorterExit, 9, 3, if clockwise { Dir::East } else { Dir::West });
        table.place(vec![exit.clone()]);
        for x in [6, 8, 10, 12] {
            let (from, to) = (Cell::new(x, 4), Cell::new(x + 1, 10));
            let plan = planner::ring_over(&table.world.layout, from, to, clockwise);
            assert_eq!(plan.remove, [], "both fields of the edge stay corners");
            table.world.apply(Command::Edit { remove: plan.remove, place: plan.place }).unwrap();
            assert_eq!(table.world.network.rings.len(), 1, "it is still one closed loop");
        }
        assert_eq!(table.world.network.rings[0].tiles.len(), 16 + 4 * 12);
        assert_eq!(table.world.layout.part_at(Cell::new(9, 3)).unwrap().spec, exit);
        // Inwards as well: the wide middle of a tooth is taken out.
        let plan =
            planner::ring_over(&table.world.layout, Cell::new(20, 3), Cell::new(26, 9), clockwise);
        table.world.apply(Command::Edit { remove: plan.remove, place: plan.place }).unwrap();
        let plan =
            planner::ring_over(&table.world.layout, Cell::new(22, 9), Cell::new(24, 6), clockwise);
        assert_eq!(plan.remove, [Cell::new(23, 9)]);
        table.world.apply(Command::Edit { remove: plan.remove, place: plan.place }).unwrap();
        let sizes: Vec<usize> =
            table.world.network.rings.iter().map(|ring| ring.tiles.len()).collect();
        assert!(sizes.contains(&(24 + 6)), "{sizes:?}");
    }
}

#[test]
fn a_loop_beside_another_one_leaves_it_alone() {
    let mut table = Table::new(bare());
    table.place(planner::ring(Cell::new(6, 4), Cell::new(12, 8), true));
    let plan = planner::ring_over(&table.world.layout, Cell::new(13, 4), Cell::new(20, 8), true);
    assert_eq!(plan.remove, []);
    table.place(plan.place);
    assert_eq!(table.world.network.rings.len(), 2);
}

/// A belt that always has bags waiting carries what the panel says.
#[test]
fn belts_carry_what_their_number_says() {
    for kind in [BELT, PartKind::FastBelt, PartKind::ExpressBelt] {
        let mut rush = bare();
        let early = flight(&mut rush, "PH");
        (early.bags, early.checkin, early.open, early.close) = (600, (0, 1), 1, 300);
        let said = rates::of(&rush, kind).unwrap();
        let mut table = Table::new(rush);
        table.belts(kind, &[(1, 5), (8, 5), (8, 1)]);
        table.open();
        table.run(20 * 20);
        let before = table.delivered("PH");
        table.run(60 * 20);
        let carried = (table.delivered("PH") - before) as u32;
        assert!(carried.abs_diff(said) * 100 <= said * 12, "{kind:?}: {carried}, not {said}");
    }
}

#[test]
fn tomorrow_is_known_by_hall_and_by_gate() {
    let table = Table::new(content("costa_mirage"));
    let forecast = table.world.forecast();
    assert_eq!(forecast.halls.iter().map(|hall| hall.bags).collect::<Vec<_>>(), [240, 0, 0]);
    assert_eq!((forecast.gates[0].bags, forecast.gates[1].bags), (120, 120));
    assert!((180..=240).contains(&forecast.halls[0].peak), "{:?}", forecast.halls[0]);
    assert_eq!(forecast.gates[0].peak, 120);
}

#[test]
fn a_panel_knows_how_full_a_loop_is() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (5, 5)]);
    table.place(planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    table.open();
    table.run(40 * 20);
    let ring = table.world.use_of(Cell::new(10, 4));
    assert_eq!(ring.room, Some(32));
    assert!(ring.held > Some(3));
    assert!(table.world.use_of(Cell::new(3, 5)).today >= ring.held);
}

#[test]
fn a_big_scanner_has_two_sides() {
    let plain = at(PartKind::BigScanner, 4, 4, Dir::East);
    let other = plain.clone().mirrored(true);
    let rows = |spec: &PartSpec| {
        let mut rows: Vec<i16> = spec.cells().map(|cell| cell.y).collect();
        rows.dedup();
        rows
    };
    assert_eq!((rows(&plain), plain.exit_side().1), (vec![4, 5], Dir::North));
    assert_eq!((rows(&other), other.exit_side().1), (vec![4, 3], Dir::South));
}

#[test]
fn a_stamp_that_buys_nothing_else_goes_back_to_the_town_for_money() {
    let mut table = Table::new(content("old_harbour"));
    assert_eq!(table.world.check(&Command::TradeStamp), Err(CommandError::NotOffered));
    table.world.books.stamps = 1;
    let money = table.world.books.money;
    table.world.apply(Command::TradeStamp).unwrap();
    let price = Books::stamp_price(&table.world.content);
    assert_eq!((table.world.books.money, table.world.books.stamps), (money + price, 0));
    // At Puddleton a stamp still buys parts.
    let mut table = Table::new(content("puddleton"));
    table.world.books.stamps = 1;
    assert_eq!(table.world.check(&Command::TradeStamp), Err(CommandError::NotOffered));
}

#[test]
fn the_town_helps_an_airport_that_is_broke_and_takes_the_next_stamp() {
    let mut table = Table::new(content("puddleton"));
    assert_eq!(table.world.check(&Command::AskForHelp), Err(CommandError::NotOffered));
    table.world.books.money = 3;
    table.world.apply(Command::AskForHelp).unwrap();
    let help = Books::help(&table.world.content);
    assert_eq!((table.world.books.money, table.world.books.owed), (3 + help, 1));
    assert_eq!(table.world.check(&Command::AskForHelp), Err(CommandError::NotOffered));
    // The machine that stands there already brings the first contract home.
    table.open();
    table.run_day();
    let report = table.world.report().unwrap();
    let earned: u32 = report.contracts.iter().map(|contract| contract.stamps).sum();
    assert!(report.damages.iter().all(|damage| damage.why.cause != Cause::HallCut));
    assert_eq!(table.world.books.stamps, earned.saturating_sub(1));
    assert_eq!(table.world.books.owed, 1_u32.saturating_sub(earned));
}
