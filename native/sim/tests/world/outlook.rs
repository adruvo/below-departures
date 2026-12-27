//! What a letter warns of before anybody signs, and the board until it is built.

use sim::grid::Dir;
use sim::outlook::Outlook;
use sim::part::{PartKind, PartSpec};
use sim::{Command, world::World};

use crate::calendar::evening_of;
use crate::table::at;

fn lay(world: &mut World, parts: Vec<PartSpec>) {
    world.books.money = 100_000;
    world.apply(Command::Edit { remove: Vec::new(), place: parts }).unwrap();
}

#[test]
fn a_letter_names_the_minute_that_one_scanner_cannot_take() {
    let (_, mut world) = evening_of("alpine_halt", "smoke_below");
    let told = world.outlook("ski_school", "").rushes;
    assert_eq!(told.len(), 1);
    assert_eq!((told[0].hall, told[0].takes, told[0].scanners), (1, 75, 3));
    assert!(told[0].peak > 150, "{told:?}");
    assert_eq!(
        world.outlook("husky_express", ""),
        Outlook::default(),
        "nobody asks for that tonight"
    );
    assert_eq!(world.outlook_now(), Outlook::default(), "nobody has signed yet");
    world.apply(Command::SignContract { contract: "ski_school".to_owned() }).unwrap();
    assert_eq!(world.outlook_now().rushes, told, "the board says what the letter said");
    let scanners = (0..5).map(|row| at(PartKind::Scanner, 24, 9 + row, Dir::East));
    lay(&mut world, scanners.collect());
    assert_eq!(world.outlook_now(), Outlook::default(), "enough of them stand there");
}

#[test]
fn a_letter_with_animals_counts_them_and_the_warm_places() {
    let (_, mut world) = evening_of("alpine_halt", "forty_dogs");
    let beds = world.outlook("husky_express", "").beds.unwrap();
    assert_eq!((beds.stores, beds.warm), (4, 0));
    assert!((35..45).contains(&beds.animals), "{beds:?}");
    world.apply(Command::SignContract { contract: "husky_express".to_owned() }).unwrap();
    // One over the grate, one half beside it.
    let store = |x, y| at(PartKind::Store, x, y, Dir::East);
    lay(&mut world, vec![store(27, 3), store(23, 5)]);
    assert_eq!(world.outlook_now().beds.unwrap().warm, 1);
    lay(&mut world, vec![store(28, 4), store(27, 5), store(28, 6)]);
    assert_eq!(world.outlook_now().beds, None);
}

#[test]
fn nobody_warns_where_there_is_no_security_and_no_cold() {
    let (_, world) = evening_of("puddleton", "two_planes_one_minute");
    for offer in &world.books.offers {
        assert_eq!(world.outlook(offer, ""), Outlook::default());
    }
}
