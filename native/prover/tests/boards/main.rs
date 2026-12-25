//! What a board of the Model Room has to hold before anybody is asked to solve it. The answers of our bots
//! (`content/answers.json`) are played, not believed, and the machines in `machines/` show the thought of a
//! board: those called `not ...` are what comes to mind first, and they fail.

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

use prover::boards::answers::Answers;
use prover::boards::front::{front, ideas};
use prover::boards::search::{Aim, Found};
use prover::boards::steps::steps;
use prover::boards::table::{Machine, Table, ideas_in, machine_of, outcome};
use sim::Command;
use sim::content::board::Room;
use sim::scenario::{BOARD, judge};
use sim::world::World;

/// On so many boards of a hundred the cheapest, the smallest and the quickest machine are three (P1).
const DIFFERENT: usize = 88;
/// The first ones may have fewer than three ideas on the front (P2).
const EASY: usize = 2;
const IDEAS: usize = 3;
/// What an hour with the game has taught is enough for the first three boards.
const FIRST_STEPS: usize = 8;

fn content() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content")
}

fn read(path: &str) -> String {
    std::fs::read_to_string(content().join(path)).expect("content files exist")
}

fn room() -> Room {
    Room::read(&read("boards.json")).expect("the list of boards is valid")
}

fn table(id: &str) -> Table {
    Table::read(&content(), id).unwrap_or_else(|error| panic!("{id}: {error}"))
}

/// The answers of a board, each played now.
fn answers() -> BTreeMap<String, Vec<Found>> {
    let answers: Answers = serde_json::from_str(&read("answers.json")).expect("answers are valid");
    let play = |(id, answers): (String, Vec<prover::boards::answers::Answer>)| {
        let table = table(&id);
        let found = answers.iter().map(|answer| {
            let machine = answer.machine(&table).unwrap_or_else(|| panic!("{id}: does not fit"));
            let outcome = table.play(&machine).expect("it opens");
            assert!(outcome.is_solved, "{id}: {:?}", answer.numbers());
            assert_eq!(outcome.numbers, answer.numbers(), "{id}");
            Found { machine, outcome }
        });
        let found = found.collect();
        (id, found)
    };
    answers.into_iter().map(play).collect()
}

fn best(found: &[Found], aim: Aim) -> &Found {
    prover::boards::front::best(found, aim).expect("there is an answer")
}

/// Whether the best in price, room and time are three different machines.
fn is_a_choice(found: &[Found]) -> bool {
    let [price, room, time] = Aim::ALL.map(|aim| best(found, aim).outcome.numbers);
    price != room && room != time && price != time
}

#[test]
fn every_board_is_a_valid_airport_with_answers() {
    let answers = answers();
    for id in room().boards() {
        let table = table(id);
        assert_eq!(table.content().check(), Vec::<String>::new(), "{id}");
        assert!(answers.contains_key(id), "{id} has no answers");
    }
    assert_eq!(answers.len(), room().boards().count(), "answers of boards that are gone");
}

#[test]
fn cheapest_smallest_and_quickest_are_three_machines() {
    let answers = answers();
    let same: Vec<&String> =
        answers.iter().filter(|(_, found)| !is_a_choice(found)).map(|(id, _)| id).collect();
    println!("not three machines: {same:?}");
    assert!((answers.len() - same.len()) * 100 >= DIFFERENT * answers.len(), "{same:?}");
}

#[test]
fn nobody_is_first_in_everything_and_there_are_three_ideas() {
    let answers = answers();
    for (place, id) in room().boards().enumerate() {
        let found = &answers[id];
        assert_eq!(front(found.clone()).len(), found.len(), "{id} keeps a machine that is beaten");
        let numbers = Aim::ALL.map(|aim| aim.order(best(found, aim).outcome.numbers)[0]);
        assert!(found.iter().all(|one| one.outcome.numbers != numbers), "{id}: first in all three");
        let first = machine_of(&table(id).empty);
        let count = ideas(found, &first.parts);
        assert!(place < EASY || count >= IDEAS, "{id}: {count} ideas");
    }
}

#[test]
fn the_thought_solves_a_board_and_the_first_idea_does_not() {
    for id in room().boards() {
        let table = table(id);
        let file =
            Path::new(env!("CARGO_MANIFEST_DIR")).join(format!("tests/boards/machines/{id}.txt"));
        let text = std::fs::read_to_string(file).unwrap_or_else(|_| panic!("{id}: no machines"));
        let machines = ideas_in(&text);
        for (name, orders) in &machines {
            let machine =
                table.follow(orders).unwrap_or_else(|error| panic!("{id}, {name}: {error}"));
            let outcome = table.play(&machine).expect("it opens");
            assert_eq!(outcome.is_solved, !name.starts_with("not "), "{id}, {name}: {outcome:?}");
        }
        assert!(machines.iter().any(|(name, _)| !name.starts_with("not ")), "{id}: no thought");
        assert!(machines.iter().any(|(name, _)| name.starts_with("not ")), "{id}: too easy");
    }
}

#[test]
fn boards_begin_easy() {
    let answers = answers();
    for (place, id) in room().boards().enumerate() {
        let first = machine_of(&table(id).empty);
        let least = answers[id].iter().map(|one| steps(&one.machine, &first.parts)).min();
        let least = least.expect("there is an answer");
        println!("{:>2} {id}: {least} steps", place + 1);
        assert!(place > 2 || least <= FIRST_STEPS, "{id}: {least} steps");
    }
}

fn plan_of(table: &Table, machine: &Machine) -> Vec<u8> {
    let mut world: World = table.with(machine).expect("it fits");
    world.apply(Command::OpenDay).expect("it opens");
    world.run_until(u32::MAX);
    assert_eq!(world.scores().map(|scores| scores.len()), outcome(&world).is_solved.then_some(3));
    world.plan()
}

/// The jury plays an entry of a stranger again and says itself what it is worth.
#[test]
fn an_entry_counts_for_what_its_plan_is_worth() {
    let answers = answers();
    let ids: Vec<&String> = answers.keys().collect();
    for (place, id) in ids.iter().enumerate() {
        let table = table(id);
        let found = &answers[*id][0];
        let plan = plan_of(&table, &found.machine);
        let judged = judge(table.content(), BOARD, 0, &plan);
        assert_eq!(judged, Some(found.outcome.numbers.to_vec()), "{id}");
        // Not on another board, not another deal, not when a byte is another one.
        let other = self::table(ids[(place + 1) % ids.len()]);
        assert_eq!(judge(other.content(), BOARD, 0, &plan), None, "{id}");
        assert_eq!(judge(table.content(), BOARD, 1, &plan), None, "{id}");
        assert_eq!(judge(table.content(), BOARD, 0, &plan[..plan.len() - 4]), None, "{id}");
        // Nor when it solves nothing.
        let nothing = plan_of(&table, &machine_of(&table.empty));
        assert_eq!(judge(table.content(), BOARD, 0, &nothing), None, "{id}");
    }
}
