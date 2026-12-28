//! Hold bars: four things to wait for, and that they never keep a bag for ever.

use crate::table::{Table, at, bare, flight};
use sim::cause::Cause;
use sim::event::{Loss, MotionKind};
use sim::grid::{Cell, Dir};
use sim::hold::Until;
use sim::part::{Config, PartKind, PartSpec};
use sim::{Command, CommandError};

const BELT: PartKind = PartKind::Belt;
const BAR: (i16, i16) = (12, 5);

fn bar(x: i16, y: i16, until: Until) -> PartSpec {
    PartSpec { config: Config::Hold(until), ..at(PartKind::HoldBar, x, y, Dir::East) }
}

/// One belt from the hall to the gate of PH with a bar on it.
fn hall(until: Until, bags: u32) -> Table {
    let mut content = bare();
    let ph = flight(&mut content, "PH");
    (ph.checkin, ph.bags) = ((1, 30), bags);
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (14, 5), (14, 3), (8, 3), (8, 1)]);
    table.place(vec![at(PartKind::Reader, 2, 5, Dir::East), bar(BAR.0, BAR.1, until)]);
    table.open();
    table
}

fn is_open(table: &Table) -> bool {
    table.world.layout.part_at(Cell::new(BAR.0, BAR.1)).unwrap().node.is_open()
}

/// How often it opened up to now.
fn openings(table: &mut Table) -> usize {
    table.world.drain_motions().iter().filter(|motion| motion.what == MotionKind::BarUp).count()
}

#[test]
fn bags_go_in_groups() {
    let mut table = hall(Until::Bags(4), 20);
    table.run_until(is_there);
    assert!(table.bags_at(13, 5).is_empty(), "nobody goes alone");
    table.world.drain_motions();
    table.run_day();
    // The other flight comes down the same belt. Two groups never pass in one go.
    let all = table.world.report().unwrap().planned as usize;
    let groups = openings(&mut table);
    let fours = all.div_ceil(4);
    assert!((fours..=fours + 1).contains(&groups), "{all} bags in fours: {groups}");
    assert_eq!(table.delivered("PH"), 20);
}

fn is_there(world: &sim::world::World) -> bool {
    world.bags.len() >= 2
}

#[test]
fn a_group_that_does_not_fill_up_goes_all_the_same() {
    let mut table = hall(Until::Bags(40), 7);
    table.run_day();
    assert_eq!(table.delivered("PH"), 7);
}

#[test]
fn a_bar_opens_at_its_hour_and_stays_open() {
    let mut table = hall(Until::Hour(40), 10);
    table.run(39 * 20);
    assert!(!is_open(&table) && table.delivered("PH") == 0);
    assert!(table.world.jams().is_empty(), "they stand there on purpose");
    table.run(2 * 20);
    assert!(is_open(&table));
    table.run_day();
    assert_eq!(table.delivered("PH"), 10);
}

#[test]
fn a_bar_waits_for_a_plane_at_a_gate() {
    let mut table = hall(Until::Gate(0), 10);
    let open = table.world.flights.get(0).open;
    table.run(open - 5);
    assert!(!is_open(&table));
    table.run(10);
    assert!(is_open(&table));
    table.run_day();
    assert_eq!(table.delivered("PH"), 10);
}

#[test]
fn a_bar_lets_go_while_its_field_is_free() {
    let mut table = hall(Until::Field(Cell::new(8, 2)), 12);
    let mut together = 0;
    for _ in 0..80 {
        table.run(20);
        let is_busy = !table.bags_at(8, 2).is_empty();
        together += usize::from(is_busy && is_open(&table));
    }
    assert!(together <= 1, "it looks at the field: {together}");
    table.run_day();
    assert_eq!(table.delivered("PH"), 12);
}

#[test]
fn a_belt_behind_a_shut_bar_draws_no_power() {
    let mut table = hall(Until::Hour(200), 10);
    table.run(60 * 20);
    let drawn: u32 = table.world.network.iter().map(|(_, line)| line.draw()).sum();
    assert_eq!(drawn, 0);
}

#[test]
fn a_bar_that_stays_shut_is_named() {
    let mut table = hall(Until::Hour(250), 10);
    table.run_day();
    assert!(table.lost().iter().all(|loss| matches!(loss, Loss::Late | Loss::LeftBehind)));
    let damages = &table.world.report().unwrap().damages;
    let is_named = |cause, place| cause == Cause::BarShut && place == Cell::new(BAR.0, BAR.1);
    let named = damages.iter().filter(|damage| is_named(damage.why.cause, damage.why.place));
    assert_eq!(named.map(|damage| damage.bags).sum::<u32>(), 10);
}

#[test]
fn ties_are_short_and_never_lead_back() {
    let mut table = hall(Until::Field(Cell::new(8, 2)), 1);
    let tie = |x: i16, cell: (i16, i16)| Command::Configure {
        cell: Cell::new(x, 5),
        config: Config::Hold(Until::Field(Cell::new(cell.0, cell.1))),
    };
    assert_eq!(table.world.check(&tie(12, (12, 5))), Err(CommandError::WrongConfig));
    table.place(vec![bar(11, 5, Until::Field(Cell::new(12, 5)))]);
    assert_eq!(table.world.check(&tie(12, (11, 5))), Err(CommandError::WrongConfig));
    table.place(vec![bar(10, 5, Until::Field(Cell::new(11, 5)))]);
    let fourth = Command::Edit {
        remove: Vec::new(),
        place: vec![bar(9, 5, Until::Field(Cell::new(10, 5)))],
    };
    assert_eq!(table.world.check(&fourth), Err(CommandError::WrongConfig));
    assert_eq!(table.world.ties().len(), 3);
}

#[test]
fn a_save_goes_on_with_a_group_half_way_through() {
    let mut table = hall(Until::Bags(5), 20);
    table.run_until(|world| {
        world.flights.get(0).loaded == 0
            && world.layout.part_at(Cell::new(BAR.0, BAR.1)).unwrap().node.away == 3
    });
    let text = table.world.to_json();
    let mut again = sim::world::World::from_json(table.world.content.clone(), &text).unwrap();
    for _ in 0..2_000 {
        table.world.step();
        again.step();
    }
    assert_eq!(again.to_json(), table.world.to_json());
}
