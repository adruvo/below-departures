//! The picture of a big airport, which several threads work out together.

use std::path::Path;

use prover::stress;
use sim::batch::{Batch, FLOATS};
use sim::content::Content;
use sim::geometry::Window;
use sim::snapshot::{Look, Snapshot};

/// About 12,000 bags: enough for the threads to share.
const BLOCKS: i16 = 30;

fn content() -> Content {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    let airport = read("airports/puddleton.json");
    Content::parse(&read("parts.json"), &read("bags.json"), &read("airlines.json"), &airport)
        .expect("content is valid")
}

type Row = [u32; FLOATS];

fn rows(snapshot: &Snapshot) -> Vec<Row> {
    let all = snapshot.bags.iter().flat_map(Batch::rows);
    let mut rows: Vec<Row> = all.map(|row| row.map(f32::to_bits)).collect();
    rows.sort_unstable();
    rows
}

#[test]
fn a_picture_made_in_rounds_is_the_same_picture() {
    let mut world = stress::world(&content(), BLOCKS, None).expect("the machine fits");
    let look = Look::default();
    let (mut whole, mut shared) = (Snapshot::default(), Snapshot::default());
    for _ in 0..3 {
        world.step();
        whole.build(&world, &look, Window::EVERYTHING);
        let before = rows(&shared);
        // Somebody moves the camera, and the picture is started again.
        shared.build_round(&world, &look, Window::EVERYTHING, 0, 3);
        for round in 0..2 {
            shared.build_round(&world, &look, Window::EVERYTHING, round, 3);
            assert!(rows(&shared) == before, "the old picture stays until the new one is whole");
        }
        shared.build_round(&world, &look, Window::EVERYTHING, 2, 3);
        assert!(rows(&shared) == rows(&whole));
        assert_eq!(shared.belts, whole.belts);
    }
}

/// The airport goes on, or another one is opened, before the picture is whole.
#[test]
fn a_picture_that_was_disturbed_does_not_stop_the_airport() {
    let mut world = stress::world(&content(), BLOCKS, None).expect("the machine fits");
    let look = Look::default();
    let mut snapshot = Snapshot::default();
    snapshot.build_round(&world, &look, Window::EVERYTHING, 0, 3);
    snapshot.cut();
    world.step();
    snapshot.build_round(&world, &look, Window::EVERYTHING, 1, 3);
    snapshot.build_round(&world, &look, Window::EVERYTHING, 2, 3);
    assert!(!rows(&snapshot).is_empty());
}

#[test]
fn threads_leave_no_bag_out_and_show_none_twice() {
    let mut world = stress::world(&content(), BLOCKS, None).expect("the machine fits");
    let mut snapshot = Snapshot::default();
    snapshot.build(&world, &Look::default(), Window::EVERYTHING);
    world.step();
    snapshot.build(&world, &Look::default(), Window::EVERYTHING);
    let upstairs: usize = world.queues.iter().map(|queue| queue.len()).sum();
    let shown: usize = snapshot.bags.iter().map(Batch::count).sum();
    assert!(shown > 10_000);
    assert_eq!(shown, world.bags.len() - upstairs);
    let rows = || snapshot.bags.iter().flat_map(Batch::rows);
    let mut places: Vec<[u32; 3]> =
        rows().map(|bag| [bag[3].to_bits(), bag[7].to_bits(), bag[11].to_bits()]).collect();
    places.sort_unstable();
    places.dedup();
    assert_eq!(places.len(), shown, "two bags in one place");
    // Each thread knew where its bags were a step ago, whoever drew them then.
    assert!(rows().all(|bag| bag[16].hypot(bag[18]) < 0.5));
    assert!(rows().any(|bag| bag[16].hypot(bag[18]) > 0.01));
}
