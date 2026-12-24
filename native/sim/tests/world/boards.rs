//! The Model Room: what holds for a board and for no airport. The boards themselves are proven by
//! `native/prover/tests/boards`.

use sim::content::Content;
use sim::content::board::Room;
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};
use sim::rule::Rule;
use sim::scenario::{BOARD, judge};
use sim::share::Shared;
use sim::wish::Outcome;
use sim::world::{Time, World};
use sim::{Command, CommandError};

use crate::table::read;

fn board(id: &str) -> Content {
    Content::read_board(id, read).unwrap()
}

fn open(id: &str) -> World {
    World::played(&board(id), BOARD, 0).unwrap()
}

fn edit(remove: &[(i16, i16)], place: Vec<PartSpec>) -> Command {
    let remove = remove.iter().map(|(x, y)| Cell::new(*x, *y)).collect();
    Command::Edit { remove, place }
}

fn part(kind: PartKind, x: i16, y: i16, dir: Dir) -> PartSpec {
    PartSpec::new(kind, Cell::new(x, y), dir)
}

fn play(world: &mut World) {
    world.apply(Command::OpenDay).unwrap();
    world.run_until(u32::MAX);
}

/// The kettle line with a reader where it belongs.
fn mended() -> World {
    let mut world = open("kettle_line");
    world.apply(edit(&[], vec![part(PartKind::Reader, 2, 4, Dir::East)])).unwrap();
    world
}

#[test]
fn a_board_has_numbers_only_when_every_bag_has_arrived() {
    let mut wrong = open("kettle_line");
    play(&mut wrong);
    assert_eq!(wrong.scores(), None);
    let mut world = mended();
    let (price, room) = world.machine_size();
    play(&mut world);
    let report = world.report().unwrap();
    assert_eq!(report.delivered, report.planned);
    assert_eq!(world.scores(), Some(vec![price, room, report.last]));
}

/// All of them are there, but not in turns.
#[test]
fn a_board_with_a_wish_has_numbers_only_when_it_is_fulfilled() {
    let mut world = open("left_and_right");
    let mut belts: Vec<_> = (1..10).map(|x| part(PartKind::Belt, x, 4, Dir::East)).collect();
    belts.extend((2..5).map(|y| part(PartKind::Belt, 10, y, Dir::North)));
    world.apply(edit(&[], belts)).unwrap();
    play(&mut world);
    let report = world.report().unwrap();
    assert_eq!(report.delivered, report.planned);
    assert_eq!(report.contracts[0].wish.unwrap().outcome, Outcome::Broken);
    assert_eq!(world.scores(), None);
}

/// Nobody waits for a table on which nothing happens any more.
#[test]
fn the_day_ends_with_the_last_bag() {
    let mut world = mended();
    play(&mut world);
    let last = world.report().unwrap().last;
    assert!(world.clock <= last + 1, "{} {last}", world.clock);
}

/// A machine is all there is to a solution, and one evening is all there is to a board.
#[test]
fn nothing_is_built_while_a_board_runs_or_after_it() {
    let mut world = mended();
    world.apply(Command::OpenDay).unwrap();
    world.run_until(world.clock + 5);
    assert_eq!(world.time, Time::Day);
    let belt = || edit(&[], vec![part(PartKind::Belt, 2, 7, Dir::East)]);
    assert_eq!(world.apply(belt()), Err(CommandError::NotNow));
    assert_eq!(world.apply(Command::Undo), Err(CommandError::NotNow));
    world.run_until(u32::MAX);
    assert_eq!(world.apply(belt()), Err(CommandError::NotNow));
    assert_eq!(world.apply(Command::OpenDay), Err(CommandError::NotNow));
}

#[test]
fn a_repair_takes_so_many_changes_and_no_more() {
    let mut world = open("kettle_line");
    assert_eq!(world.changes(), 0);
    let never = Config::Rule(Rule::flights(Vec::new()));
    let sign = Cell::new(4, 4);
    world.apply(Command::Configure { cell: sign, config: never }).unwrap();
    world.apply(edit(&[(9, 6)], Vec::new())).unwrap();
    world.apply(edit(&[(9, 5)], Vec::new())).unwrap();
    assert_eq!(world.changes(), 3);
    let reader = edit(&[], vec![part(PartKind::Reader, 2, 4, Dir::East)]);
    assert_eq!(world.check(&reader), Err(CommandError::EnoughChanged));
    // What is put back as it was is no change.
    let old = world.content.airport.built.iter().find(|old| old.cell == sign).unwrap();
    let config = old.config.clone();
    world.apply(Command::Configure { cell: sign, config }).unwrap();
    assert_eq!(world.changes(), 2);
    world.apply(reader).unwrap();
}

#[test]
fn a_machine_that_is_kept_gets_new_signs_and_new_parts_but_loses_none() {
    let mut world = open("fusco");
    let built = world.content.airport.built.clone();
    let splitter = built.iter().find(|part| part.kind == PartKind::Splitter).unwrap();
    let Cell { x, y } = splitter.cell;
    assert_eq!(world.check(&edit(&[(x, y)], Vec::new())), Err(CommandError::Stays));
    let other = part(PartKind::Crossing, x, y, splitter.dir);
    assert_eq!(world.check(&edit(&[], vec![other])), Err(CommandError::Stays));
    let sign = built.iter().find(|part| part.kind == PartKind::Diverter).unwrap().cell;
    let config = Config::Rule(Rule::flights(vec![2]));
    world.apply(Command::Configure { cell: sign, config }).unwrap();
}

#[test]
fn a_solution_is_a_code_that_lays_the_same_machine() {
    let mut world = mended();
    let code = world.solution().encode();
    play(&mut world);
    assert_eq!(world.solution().encode(), code, "it does not matter when it is taken");
    let mut again = open("kettle_line");
    again.apply(edit(&[(9, 6)], Vec::new())).unwrap();
    again.lay(Shared::decode(&code).unwrap()).unwrap();
    assert_eq!(again.solution().encode(), code);
    play(&mut again);
    assert_eq!(again.scores(), world.scores());
    let mut elsewhere = open("fusco");
    let before = elsewhere.solution();
    assert!(elsewhere.lay(Shared::decode(&code).unwrap()).is_err());
    assert_eq!(elsewhere.solution(), before);
}

/// Two of the flights change places, which takes a third gate for a moment.
#[test]
fn a_code_remembers_the_gates() {
    let mut world = open("knot");
    for (flight, stand) in [(0, 3), (2, 2), (0, 1), (1, 1)] {
        world.apply(Command::MoveFlight { flight, stand }).unwrap();
    }
    let gates = |world: &World| world.flights.list.iter().map(|one| one.stand).collect::<Vec<_>>();
    assert_eq!(gates(&world), [1, 1, 2]);
    let code = world.solution().encode();
    let mut again = open("knot");
    again.lay(Shared::decode(&code).unwrap()).unwrap();
    assert_eq!(gates(&again), [1, 1, 2]);
    assert_eq!(again.solution().encode(), code);
}

/// A code brings no more than a player could have laid.
#[test]
fn a_code_with_too_many_changes_lays_nothing() {
    let mut free = World::played(
        &Content::read_board("kettle_line", |path| {
            read(path).replace("\"most_changes\": 3", "\"most_changes\": 30")
        })
        .unwrap(),
        BOARD,
        0,
    )
    .unwrap();
    let place = (1..6).map(|x| part(PartKind::Belt, x, 7, Dir::East)).collect();
    free.apply(edit(&[], place)).unwrap();
    let mut world = open("kettle_line");
    assert_eq!(world.lay(free.solution()), Err(CommandError::EnoughChanged));
    assert_eq!(world.changes(), 0);
}

#[test]
fn the_edition_of_a_board_changes_with_the_board_alone() {
    let edition = |from: &str, to: &str| {
        let text = |path: &str| read(path).replace(from, to);
        Content::read_board("kettle_line", text).unwrap().edition()
    };
    let now = board("kettle_line").edition();
    assert_ne!(now, edition("\"most_changes\": 3", "\"most_changes\": 4"));
    assert_ne!(now, edition("\"day_seconds\": 60", "\"day_seconds\": 61"));
    assert_eq!(now, edition("\"solved\": 4", "\"solved\": 3"));
    let mut world = mended();
    play(&mut world);
    let changed = Content::read_board("kettle_line", |path: &str| {
        read(path).replace("\"day_seconds\": 60", "\"day_seconds\": 61")
    });
    assert_eq!(judge(&changed.unwrap(), BOARD, 0, &world.plan()), None);
}

#[test]
fn a_list_of_boards_with_a_mistake_is_refused() {
    let list = |drawers: &str| {
        let text = read("boards.json");
        let head = text.split("\"drawers\"").next().unwrap();
        Room::read(&format!("{head}\"drawers\": [{drawers}]}}")).map(|room| room.drawers.len())
    };
    let drawer = |solved, boards: &str| {
        format!(r#"{{"needs": "puddleton", "solved": {solved}, "boards": [{boards}]}}"#)
    };
    assert_eq!(list(&drawer(0, r#""one""#)), Ok(1));
    assert!(list(&drawer(1, r#""one""#)).is_err(), "nothing before the first drawer");
    assert!(list(&drawer(0, r#""one", "one""#)).is_err(), "the same twice");
}

/// So many of a hundred bags are odd at this flight, whatever is usual.
#[test]
fn a_flight_can_say_how_many_of_its_bags_are_odd() {
    let content = board("shampoo");
    let world = World::played(&content, BOARD, 0).unwrap();
    for (def, flight) in content.airport.flights.iter().zip(&world.flights.list) {
        let odd = flight.arrivals.iter().filter(|bag| bag.flagged).count();
        let all = flight.arrivals.len();
        assert_eq!(odd, if def.odd == Some(100) { all } else { 0 }, "{}", def.code);
    }
}
