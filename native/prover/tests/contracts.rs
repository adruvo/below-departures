//! Every contract in the game can be won, and every airport can be finished.

use std::path::Path;
use std::sync::Arc;

use prover::bot;
use sim::content::Content;

fn content(airport: &str) -> Arc<Content> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    let airport = read(&format!("airports/{airport}.json"));
    let content =
        Content::parse(&read("parts.json"), &read("bags.json"), &read("airlines.json"), &airport);
    Arc::new(content.expect("content is valid"))
}

fn each_contract_is_met(airport: &str, seed: u64) {
    let content = content(airport);
    let mut problems = Vec::new();
    for contract in &content.airport.contracts {
        let career = bot::play(Arc::clone(&content), seed, Some(&contract.id), 16);
        let met = career
            .reports
            .iter()
            .flat_map(|report| &report.contracts)
            .any(|report| report.contract == contract.id && report.met);
        if !met {
            problems.push(contract.id.clone());
        }
    }
    assert!(problems.is_empty(), "never on target: {problems:?}");
}

#[test]
fn every_contract_of_puddleton_can_be_won() {
    each_contract_is_met("puddleton", 1);
    each_contract_is_met("puddleton", 2);
}

#[test]
fn every_contract_of_alpine_halt_can_be_won() {
    each_contract_is_met("alpine_halt", 1);
    each_contract_is_met("alpine_halt", 2);
}

#[test]
fn both_airports_can_be_finished() {
    for (airport, days) in [("puddleton", 16), ("alpine_halt", 1)] {
        for seed in 1..=5 {
            let career = bot::play(content(airport), seed, None, days);
            for report in &career.reports {
                let met = report.contracts.iter().filter(|contract| contract.met).count();
                println!(
                    "{airport} seed {seed} day {}: {met}/{} on target, {}/{} bags, {} on time, \
                     compact {}, energy {}, medals {:?}, money {}",
                    report.day,
                    report.contracts.len(),
                    report.delivered,
                    report.planned,
                    report.on_time,
                    report.compact,
                    report.energy,
                    report.medals,
                    career.world.books.money,
                );
            }
            println!("{airport} seed {seed}: open for {} minutes", career.open_ticks / 1200);
            assert!(career.world.books.finished, "{airport} seed {seed} was not finished");
        }
    }
}
