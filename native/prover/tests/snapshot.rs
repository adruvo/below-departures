//! The picture of a big airport, which several threads work out together.

use std::path::Path;

use prover::stress;
use sim::batch::Batch;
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

#[test]
fn threads_leave_no_bag_out_and_show_none_twice() {
    let mut world = stress::world(&content(), BLOCKS).expect("the machine fits");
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
