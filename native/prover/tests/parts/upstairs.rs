//! The hall upstairs of Fogmoor on the evenings of its calendar. Every piece is the best answer once and a
//! mistake somewhere else, for machines that people do build.

use std::cell::RefCell;
use std::sync::{Arc, LazyLock};

use prover::bot::Mind;
use prover::evening::{self, Outcome};
use prover::machine::Idea;
use prover::{calendar, hall};
use sim::Command;
use sim::upstairs::{Piece, Stall};
use sim::world::World;

const FINALE: &str = "thickest_fog";
const MOST: usize = 9;

static LOOP: LazyLock<Vec<World>> = LazyLock::new(|| nights("fogmoor", Idea::Loop));
static HOLD: LazyLock<Vec<World>> = LazyLock::new(|| nights("fogmoor", Idea::Hold));
static TRUNK: LazyLock<Vec<World>> = LazyLock::new(|| nights("fogmoor", Idea::Trunk));

/// Every night of a career with one idea, everything built and nothing upstairs.
pub(super) fn nights(airport: &str, idea: Idea) -> Vec<World> {
    let nights = RefCell::new(Vec::new());
    let start = World::career(Arc::new(evening::content(airport)), 1);
    calendar::play_with(start, 0, Mind::Only(idea), MOST, |world| {
        let mut bare = world.clone();
        let cleared = bare.apply(Command::Upstairs { stalls: Vec::new() });
        assert!(cleared.is_ok() || bare.books.upstairs.is_empty());
        nights.borrow_mut().push(bare);
    });
    nights.into_inner()
}

pub(super) fn evening_of<'a>(nights: &'a [World], card: &str) -> &'a World {
    let is_it = |world: &&World| {
        let tonight = world.books.diary.as_ref().and_then(|diary| diary.tonight.as_ref());
        tonight.is_some_and(|played| played.card == card)
    };
    nights.iter().find(is_it).expect("this evening was dealt")
}

fn with(world: &World, hall: u8, piece: Piece, flight: Option<&str>) -> Outcome {
    let mut world = world.clone();
    let stalls = vec![Stall { hall: hall - 1, piece, flight: flight.map(str::to_owned) }];
    world.apply(Command::Upstairs { stalls }).expect("it is for sale and there is room");
    evening::play(&world).1
}

/// Bags and contracts more than without it.
pub(super) fn worth(world: &World, hall: u8, piece: Piece, flight: Option<&str>) -> (i64, i64) {
    let (plain, day) = (evening::play(world).1, with(world, hall, piece, flight));
    let bags = i64::from(day.delivered) - i64::from(plain.delivered);
    let met = day.met as i64 - plain.met as i64;
    println!("{piece:?} in hall {hall}: {bags:+} bags, {met:+} contracts");
    (bags, met)
}

/// Nothing else that can stand anywhere that night brings more.
pub(super) fn is_the_best(world: &World, hall: u8, piece: Piece, flight: Option<&str>) {
    let mine = with(world, hall, piece, flight);
    for other in hall::choices(world).into_iter().filter(|other| other.piece != piece) {
        let mut trial = world.clone();
        if trial.apply(Command::Upstairs { stalls: vec![other.clone()] }).is_ok() {
            let day = evening::play(&trial).1;
            assert!((day.met, day.delivered) <= (mine.met, mine.delivered), "{other:?} is better");
        }
    }
}

#[test]
fn tea_saves_a_contract_on_the_evening_it_comes() {
    let world = evening_of(&TRUNK, "a_cup_of_tea_first");
    let (bags, met) = worth(world, 1, Piece::TeaStall, None);
    assert!(bags >= 10 && met == 1);
    is_the_best(world, 1, Piece::TeaStall, None);
}

/// The last third runs into the closing door.
#[test]
fn tea_is_a_mistake_where_every_second_counts() {
    let (bags, met) = worth(evening_of(&HOLD, FINALE), 3, Piece::TeaStall, None);
    assert!(bags <= -20 && met <= -1);
}

#[test]
fn a_rope_calms_the_hall_in_front_of_a_loop() {
    let world = evening_of(&LOOP, "the_clocks_go_back");
    let (bags, _) = worth(world, 1, Piece::RopeQueue, None);
    assert!(bags >= 15);
    is_the_best(world, 1, Piece::RopeQueue, None);
}

/// Three planes come out of one hall. Two bags a second are not enough for them.
#[test]
fn a_rope_strangles_the_fullest_hall() {
    let (bags, met) = worth(evening_of(&HOLD, FINALE), 2, Piece::RopeQueue, None);
    assert!(bags <= -200 && met <= -2);
}

#[test]
fn a_signpost_takes_the_right_flight_out_of_the_way() {
    let held = worth(evening_of(&HOLD, FINALE), 3, Piece::Signpost, Some("WI"));
    let round = worth(evening_of(&LOOP, FINALE), 3, Piece::Signpost, Some("LA"));
    assert!(held.0 >= 50 && held.1 == 1 && round.0 >= 80 && round.1 == 1);
    is_the_best(evening_of(&HOLD, FINALE), 3, Piece::Signpost, Some("WI"));
}

/// The next hall has planes of its own.
#[test]
fn a_signpost_for_the_wrong_flight_loses_more_than_it_saves() {
    let (bags, met) = worth(evening_of(&HOLD, FINALE), 2, Piece::Signpost, Some("ME"));
    assert!(bags <= -100 && met <= -2);
}
