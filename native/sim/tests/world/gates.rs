//! Who leaves from where: the game never moves a flight that the player sent somewhere, and a new one
//! goes where a belt from its hall leads.

use std::sync::Arc;

use crate::table::{Table, bare, content};
use sim::gates::Berth;
use sim::part::PartKind;
use sim::world::World;
use sim::{Command, CommandError};

fn sign(world: &mut World, contract: &str) {
    world.books.offers = vec![contract.into()];
    world.apply(Command::SignContract { contract: contract.into() }).unwrap();
}

fn stand_of(world: &World, code: &str) -> u8 {
    world.flights.get(world.content.flight_id(code).unwrap()).stand
}

#[test]
fn a_new_contract_moves_no_gate_that_the_player_chose() {
    let mut table = Table::new(bare());
    let world = &mut table.world;
    let contracts: Vec<String> =
        world.content.airport.contracts.iter().map(|contract| contract.id.clone()).collect();
    let mut chosen: Vec<(u8, u8)> = Vec::new();
    for contract in contracts {
        if world.books.has_signed(&contract) {
            continue;
        }
        sign(world, &contract);
        for (flight, stand) in &chosen {
            assert_eq!(world.flights.get(*flight).stand, *stand, "{contract} moved a gate");
        }
        // Send the newest one somewhere else by hand.
        let new = world.flights.active().find(|(_, flight)| flight.berth == Berth::Dealt);
        let Some((flight, now)) = new.map(|(id, flight)| (id, flight.stand)) else { continue };
        let stands = 0..world.content.airport.stands.len() as u8;
        let moved = stands
            .filter(|stand| *stand != now)
            .find(|stand| world.apply(Command::MoveFlight { flight, stand: *stand }).is_ok());
        chosen.extend(moved.map(|stand| (flight, stand)));
    }
    assert!(chosen.len() >= 5, "{chosen:?}");
}

#[test]
fn a_new_flight_takes_the_gate_its_hall_has_a_belt_to() {
    let mut table = Table::new(bare());
    let home = {
        let mut other = Table::new(bare());
        sign(&mut other.world, "mail_run");
        stand_of(&other.world, "PP")
    };
    let flight = &table.world.content.airport.flights;
    let source = flight.iter().find(|flight| flight.code == "PP").unwrap().source;
    let from = table.world.content.airport.sources[usize::from(source)].clone();
    let led = 3_u8;
    assert_ne!(led, home);
    let to = table.world.content.airport.stands[usize::from(led)].cell;
    let first = from.cell.step(from.dir);
    table.belts(PartKind::Belt, &[(first.x, first.y), (to.x, first.y), (to.x, to.y + 1)]);
    sign(&mut table.world, "mail_run");
    assert_eq!(stand_of(&table.world, "PP"), led);
}

#[test]
fn undo_gives_a_flight_its_old_gate_back() {
    let mut table = Table::new(bare());
    table.world.apply(Command::MoveFlight { flight: 0, stand: 3 }).unwrap();
    table.world.apply(Command::Undo).unwrap();
    assert_eq!(table.world.flights.get(0).stand, 0);
    let taken = Command::MoveFlight { flight: 0, stand: 200 };
    assert_eq!(table.world.check(&taken), Err(CommandError::NothingThere));
}

/// The hall of these flights and their pier share a parcel that nobody bought yet. A gate at the other
/// end of the house would be no help.
#[test]
fn a_flight_waits_at_the_pier_whose_land_its_hall_needs() {
    let mut content = content("meridian");
    content.airport.signed = vec!["back_north".into(), "port_songs".into()];
    let world = World::new(Arc::new(content), 1);
    for (id, flight) in world.flights.active() {
        let home = world.content.airport.flights[usize::from(id)].stand;
        assert!(world.content.pier_of(home).contains(&flight.stand), "{id} at {}", flight.stand);
    }
}
