//! Towers that hand out the bags of a flight by kind.

use std::collections::BTreeMap;

use crate::table::{Table, at, bare, flight};
use sim::bag::BagKind::{self, Box, Trolley};
use sim::event::Event;
use sim::grid::{Cell, Dir};
use sim::order::Order;
use sim::part::{Config, PartKind};
use sim::{Command, CommandError};

const TOWER: Cell = Cell::new(3, 5);

/// Trolleys and boxes of PH, mixed as they come, all of them in a tower long before the gate opens.
fn table(order: Order) -> Table {
    let mut content = bare();
    let ph = flight(&mut content, "PH");
    (ph.checkin, ph.open, ph.close, ph.bags) = ((1, 20), 60, 120, 40);
    ph.mix = BTreeMap::from([(Trolley, 1), (Box, 1)]);
    flight(&mut content, "GG").checkin = (300, 310);
    let mut table = Table::new(content);
    table.belts(PartKind::Belt, &[(1, 5), (8, 5), (8, 1)]);
    let mut tower = at(PartKind::Tower, TOWER.x, TOWER.y, Dir::East);
    tower.config = Config::Order { lead: 0, order };
    table.place(vec![at(PartKind::Reader, 2, 5, Dir::East), tower]);
    table.open();
    table
}

fn loaded(table: &mut Table) -> Vec<BagKind> {
    table.run_until(|world| world.flights.get(0).loaded == 40);
    let kinds = table.events.iter().filter_map(|event| match event {
        Event::Delivered { flight: 0, bag, .. } => Some(*bag),
        _ => None,
    });
    kinds.collect()
}

/// How often the kind changes from one bag to the next.
fn changes(kinds: &[BagKind]) -> usize {
    kinds.windows(2).filter(|pair| pair[0] != pair[1]).count()
}

#[test]
fn a_kind_goes_first_or_last() {
    let first = loaded(&mut table(Order::First(Box)));
    assert_eq!((first.len(), first[0], changes(&first)), (40, Box, 1));
    let last = loaded(&mut table(Order::Last(Box)));
    assert_eq!((last.len(), last[0], changes(&last)), (40, Trolley, 1));
}

/// Somebody who comes when the gate is open does not ride past those who go first.
#[test]
fn nobody_overtakes_who_goes_first() {
    let mut table = table(Order::First(Box));
    table
        .world
        .apply(Command::Configure {
            cell: TOWER,
            config: Config::Order { lead: 60, order: Order::Last(Box) },
        })
        .unwrap();
    let kinds = loaded(&mut table);
    assert_eq!(kinds.len(), 40);
    assert_eq!(table.lost(), []);
}

#[test]
fn a_save_in_between_goes_on_in_the_same_order() {
    let mut table = table(Order::First(Box));
    table.run_until(|world| world.flights.get(0).loaded == 7);
    let text = table.world.to_json();
    let mut again = sim::world::World::from_json(table.world.content.clone(), &text).unwrap();
    again.run_until(u32::MAX);
    table.world.run_until(u32::MAX);
    assert_eq!(again.to_json(), table.world.to_json());
}

#[test]
fn only_a_crane_can_reach_every_bag_and_the_setting_has_its_evening() {
    let mut content = bare();
    content.airport.arrives.clear();
    let mut table = Table::new(content);
    table.place(vec![at(PartKind::Tower, 3, 5, Dir::East), at(PartKind::Store, 3, 12, Dir::East)]);
    let set = |cell, order| Command::Configure { cell, config: Config::Order { lead: 0, order } };
    let rack = table.world.apply(set(Cell::new(3, 12), Order::First(Box)));
    assert_eq!(rack, Err(CommandError::WrongConfig));
    assert_eq!(table.world.apply(set(TOWER, Order::First(Box))), Err(CommandError::Locked));
    assert_eq!(table.world.apply(set(TOWER, Order::AsTheyCame)), Ok(()));
}
