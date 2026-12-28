//! What advice is worth: plays careers of average players and tries, evening by evening, what the page used to
//! say and what it says now. `cargo run --release -p prover --example advice -- [AIRPORT] [SEEDS]`

use std::collections::BTreeMap;
use std::path::Path;
use std::sync::Arc;
use std::time::Instant;

use prover::advised::{self, Said};
use sim::content::Content;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let only = words.first().map_or("", String::as_str);
    let seeds: u64 = words.get(1).and_then(|word| word.parse().ok()).unwrap_or(3);
    let start = Instant::now();
    let mut all: Vec<Said> = Vec::new();
    for airport in
        ["puddleton", "alpine_halt", "costa_mirage", "old_harbour", "fogmoor", "dune_gate"]
            .into_iter()
            .filter(|id| id.starts_with(only))
    {
        for seed in 1..=seeds {
            let content = Arc::new(Content::read(airport, read).expect("content is valid"));
            for said in advised::career(content, seed) {
                println!("{airport} {seed} {said}");
                all.push(said);
            }
        }
    }
    println!("{} s", start.elapsed().as_secs());
    println!("{}", advised::sum_up(&all));
    let mut ideas = BTreeMap::<String, u32>::new();
    all.iter().for_each(|said| *ideas.entry(format!("{:?}", said.now.0)).or_default() += 1);
    println!("{ideas:?}");
}

fn read(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    std::fs::read_to_string(root.join(path)).expect("content files exist")
}
