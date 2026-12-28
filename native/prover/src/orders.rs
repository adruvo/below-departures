//! What a player does with the mouse, written as text, one order in a line:
//!
//! ```text
//! belt fast_belt 1,5 10,5 10,1    a belt dragged from corner to corner, `east` behind it turns its end
//! put store 14,4 west left        a machine, `left` for the other side
//! take 3,4 5,6
//! rule 8,5 flights EB ST          also `gates 1 2`, `late`, `kind skis`, each after `except`
//! rule 8,5 flights EB full        only while the way ahead is full, or `full` alone for everybody
//! add 8,5 EB                      one more flight on the sign, or `drop` for one less
//! lead 3,8 30                     a store that lets bags go 30 seconds early
//! hold 9,5 bags 10               a hold bar, also `hour 120`, `gate 3`, `field 12,5`
//! first 6,3 left                  who goes first where belts meet, or the way a splitter prefers
//! cart 3,8 20,8 east              a cart from one station to the other
//! ring 4,2 7,5 clockwise          a sorter loop between two corners, or `back`
//! exit 7,3 left                   an exit on a loop
//! gate LC 4                       a click on the board
//! up 1 tea_stall 2 signpost EB    all that stands in front of the desks of the first and the second hall
//! ```

use serde::de::DeserializeOwned;
use sim::grid::{Cell, Dir};
use sim::hold::Until;
use sim::order::Order;
use sim::part::{Config, PartKind, PartSpec};
use sim::planner;
use sim::rule::{Condition, Rule, Status, TravelClass};
use sim::upstairs::{Piece, Stall};
use sim::world::World;
use sim::{Command, CommandError};

/// Carries out all orders. An order nobody can read is a mistake in the test that wrote it.
pub fn follow(world: &mut World, orders: &str) -> Result<(), (String, CommandError)> {
    for line in orders.lines().map(str::trim).filter(|line| !line.is_empty()) {
        for command in read(world, line) {
            world.apply(command).map_err(|error| (line.to_owned(), error))?;
        }
    }
    Ok(())
}

fn read(world: &World, line: &str) -> Vec<Command> {
    let words: Vec<&str> = line.split_whitespace().collect();
    match words[..] {
        ["belt", kind, ref corners @ ..] => {
            let is_place = |word: &&str| word.contains(',');
            let end = corners.last().filter(|word| !is_place(word)).map(|word| named(word));
            let places = corners.iter().filter(|word| is_place(word));
            let corners: Vec<Cell> = places.map(|word| cell(word)).collect();
            let mut path = vec![corners[0]];
            for pair in corners.windows(2) {
                path.extend(planner::route(pair[0], pair[1], true).into_iter().skip(1));
            }
            let mut place = planner::belts(&world.layout, named(kind), &path, Dir::East);
            // The last one may be left out, when what stands there takes the bags already.
            let last = place.last_mut().filter(|part| Some(&part.cell) == corners.last());
            if let (Some(last), Some(end)) = (last, end) {
                last.dir = end;
            }
            vec![Command::Edit { remove: Vec::new(), place }]
        }
        ["put", kind, at, dir, ref more @ ..] => {
            let kind: PartKind = named(kind);
            let mut spec = PartSpec::new(kind, cell(at), named(dir)).mirrored(more == ["left"]);
            if kind == PartKind::HoldBar {
                spec.config = Config::Hold(Until::default());
            }
            vec![Command::Edit { remove: Vec::new(), place: vec![spec] }]
        }
        ["take", ref cells @ ..] => {
            let remove = cells.iter().map(|word| cell(word)).collect();
            vec![Command::Edit { remove, place: Vec::new() }]
        }
        ["hold", at, what, value] => {
            let until = match what {
                "bags" => Until::Bags(number(value)),
                "hour" => Until::Hour(number(value)),
                "gate" => Until::Gate(number::<u8>(value) - 1),
                _ => Until::Field(cell(value)),
            };
            vec![Command::Configure { cell: cell(at), config: Config::Hold(until) }]
        }
        ["rule", at, ref rule @ ..] => {
            vec![Command::Configure {
                cell: cell(at),
                config: Config::Rule(read_rule(world, rule)),
            }]
        }
        [change @ ("add" | "drop"), at, code] => {
            let (at, flight) = (cell(at), flight(world, code));
            let old = world.layout.part_at(at).and_then(|part| part.spec.rule().cloned());
            let mut rule = old.unwrap_or_default();
            if !matches!(rule.condition, Condition::Flight { .. }) {
                rule.condition = Condition::Flight { flights: Vec::new() };
            }
            if let Condition::Flight { flights } = &mut rule.condition {
                flights.retain(|known| *known != flight);
                if change == "add" {
                    flights.push(flight);
                    flights.sort_unstable();
                }
            }
            vec![Command::Configure { cell: at, config: Config::Rule(rule) }]
        }
        ["lead", at, seconds] => {
            vec![Command::Configure { cell: cell(at), config: Config::Lead(number(seconds)) }]
        }
        ["order", at, ref order @ ..] => {
            let lead = world.layout.part_at(cell(at)).map_or(0, |part| part.spec.lead());
            let order = match *order {
                ["first", kind] => Order::First(named(kind)),
                ["last", kind] => Order::Last(named(kind)),
                _ => Order::AsTheyCame,
            };
            vec![Command::Configure { cell: cell(at), config: Config::Order { lead, order } }]
        }
        ["first", at, side] => {
            vec![Command::Configure { cell: cell(at), config: Config::First(Some(named(side))) }]
        }
        ["ring", from, to, way] => {
            let place = planner::ring(cell(from), cell(to), way == "clockwise");
            vec![Command::Edit { remove: Vec::new(), place }]
        }
        ["exit", at, ref more @ ..] => {
            let track = world.layout.part_at(cell(at)).expect("an exit is on a loop");
            let spec = PartSpec::new(PartKind::SorterExit, cell(at), track.spec.dir);
            let place = vec![spec.mirrored(more == ["left"])];
            vec![Command::Edit { remove: Vec::new(), place }]
        }
        ["cart", from, to, dir] => {
            let turns = [Dir::East, Dir::South, Dir::West, Dir::North];
            let turns = turns.iter().position(|one| *one == named(dir)).unwrap_or(0);
            let place = planner::cart(cell(from), cell(to), turns);
            vec![Command::Edit { remove: Vec::new(), place }]
        }
        ["gate", code, gate] => {
            let stand = number::<u8>(gate) - 1;
            vec![Command::MoveFlight { flight: flight(world, code), stand }]
        }
        ["up", ref words @ ..] => {
            let is_hall = |word: &&str| word.parse::<u8>().is_ok();
            let mut stalls: Vec<Stall> = Vec::new();
            for word in words {
                match stalls.last_mut() {
                    _ if is_hall(word) => {
                        let hall = number::<u8>(word) - 1;
                        stalls.push(Stall { hall, piece: Piece::TeaStall, flight: None });
                    }
                    Some(stall) if word.contains('_') || *word == "signpost" => {
                        stall.piece = named(word);
                    }
                    Some(stall) => stall.flight = Some((*word).to_owned()),
                    None => panic!("no hall: {line}"),
                }
            }
            vec![Command::Upstairs { stalls }]
        }
        _ => panic!("no such order: {line}"),
    }
}

fn read_rule(world: &World, words: &[&str]) -> Rule {
    let (except, words) = match words {
        ["except", rest @ ..] => (true, rest),
        _ => (false, words),
    };
    let (full, words) = match words {
        [rest @ .., "full"] => (true, rest),
        _ => (false, words),
    };
    let condition = match words {
        [] => Condition::None,
        ["flights", codes @ ..] => {
            let mut flights: Vec<u8> = codes.iter().map(|code| flight(world, code)).collect();
            flights.sort_unstable();
            Condition::Flight { flights }
        }
        ["gates", gates @ ..] => {
            Condition::Gate { gates: gates.iter().map(|gate| number::<u8>(gate) - 1).collect() }
        }
        ["late"] => Condition::Status { status: Status::Late },
        ["early"] => Condition::Status { status: Status::Early },
        ["priority"] => Condition::Class { class: TravelClass::Priority },
        ["left", seconds] => Condition::TimeLeft { seconds: number(seconds) },
        ["kind", kind] => Condition::Kind { kind: named(kind) },
        _ => panic!("no such rule: {words:?}"),
    };
    Rule { condition, except, full }
}

fn flight(world: &World, code: &str) -> u8 {
    world.content.flight_id(code).unwrap_or_else(|| panic!("no flight {code}"))
}

fn cell(word: &str) -> Cell {
    let (x, y) = word.split_once(',').unwrap_or_else(|| panic!("no place: {word}"));
    Cell::new(number(x), number(y))
}

fn number<T: std::str::FromStr>(word: &str) -> T {
    word.parse().unwrap_or_else(|_| panic!("no number: {word}"))
}

/// A name as it stands in the content files.
fn named<T: DeserializeOwned>(word: &str) -> T {
    let name = serde::de::value::StrDeserializer::<serde::de::value::Error>::new(word);
    T::deserialize(name).unwrap_or_else(|_| panic!("unknown name: {word}"))
}
