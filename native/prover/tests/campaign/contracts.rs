//! Every contract in the game can be won.

use std::sync::Arc;
use std::thread;

use prover::bot::{self, Aim, Mind};
use prover::machine::Idea;
use sim::content::ContractDef;

use crate::content;

/// What a small airport of the second half has to spend when its contracts come up.
const PURSE: u32 = 40_000;
/// The same at Meridian, where the land alone costs more than half of it.
const BIG_PURSE: u32 = 160_000;
/// Days within which the bot has to reach every goal.
const DAYS: u32 = 16;

fn each_contract_is_met(airport: &str, seed: u64) {
    let content = content(airport);
    let is_never_won = |contract: &&str| {
        let is_won = |keeps_room: &bool| {
            let aim = Aim { contract, keeps_room: *keeps_room };
            let career = bot::play(Arc::clone(&content), seed, Some(aim), Mind::Open, DAYS);
            let mut reports = career.reports.iter().flat_map(|report| &report.contracts);
            reports.any(|report| report.contract == *contract && report.met)
        };
        let room = [false, true].into_iter().find(is_won);
        println!("{airport} seed {seed}: {contract} won with room kept {room:?}");
        room.is_none()
    };
    let problems: Vec<&str> = thread::scope(|scope| {
        let careers: Vec<_> = content
            .airport
            .contracts
            .iter()
            .filter(|contract| contract.needs.is_none())
            .map(|contract| contract.id.as_str())
            .map(|contract| scope.spawn(move || is_never_won(&contract).then_some(contract)))
            .collect();
        careers.into_iter().filter_map(|career| career.join().expect("the bot plays on")).collect()
    });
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
fn every_contract_of_costa_mirage_can_be_won() {
    each_contract_is_met("costa_mirage", 1);
    each_contract_is_met("costa_mirage", 2);
}

#[test]
fn every_contract_of_old_harbour_can_be_won() {
    each_contract_is_met("old_harbour", 1);
    each_contract_is_met("old_harbour", 2);
}

/// The second half has too many contracts for a career each. One night and one day have to do:
/// everything is unlocked, the purse is an ordinary one, and nothing else is signed.
fn each_contract_can_be_met_alone(airport: &str, purse: u32, is_meant: fn(&ContractDef) -> bool) {
    let whole = content(airport);
    let is_missed = |contract: &str| {
        let mut content = (*whole).clone();
        content.airport.money = purse;
        content.airport.signed = vec![contract.to_owned()];
        // Nothing has to be built first.
        content.airport.works.clear();
        content.airport.arrives.values_mut().for_each(|day| *day = 1);
        // The first day of the airport file has next to no power. By the calendar no evening is like that.
        let evenings = content.calendar.iter().flat_map(|calendar| &calendar.evenings);
        if let Some(fuse) = evenings.filter_map(|evening| evening.stays.fuse).next_back() {
            (content.airport.power, content.airport.first_power) = (Some(fuse), None);
        }
        content.airport.parts.extend(content.airport.most.keys());
        content.airport.most.clear();
        let unlocks = content.airport.unlocks.iter().flat_map(|unlock| unlock.parts.clone());
        content.airport.parts.extend(unlocks);
        let career = bot::play(Arc::new(content), 1, None, Mind::Open, 1);
        let report = &career.reports[0];
        let percent = report.contracts.iter().find(|report| report.contract == contract);
        println!("{airport}: {contract} alone {percent:?}, lost {:?}", report.losses);
        percent.is_none_or(|report| !report.met)
    };
    let missed: Vec<&str> = thread::scope(|scope| {
        let contracts = whole.airport.contracts.iter().filter(|contract| is_meant(contract));
        let contracts = contracts.map(|contract| contract.id.as_str());
        let days: Vec<_> = contracts
            .map(|contract| scope.spawn(move || is_missed(contract).then_some(contract)))
            .collect();
        days.into_iter().filter_map(|day| day.join().expect("the bot plays on")).collect()
    });
    assert!(missed.is_empty(), "{airport}: never on target: {missed:?}");
}

#[test]
fn every_contract_of_the_second_half_can_be_won() {
    each_contract_can_be_met_alone("fogmoor", PURSE, |_| true);
    each_contract_can_be_met_alone("dune_gate", PURSE, |_| true);
    each_contract_can_be_met_alone("aurora_north", PURSE, |_| true);
    each_contract_can_be_met_alone("meridian", BIG_PURSE, |_| true);
}

#[test]
fn every_great_contract_can_be_won() {
    let airports = [
        "puddleton",
        "alpine_halt",
        "costa_mirage",
        "old_harbour",
        "fogmoor",
        "dune_gate",
        "aurora_north",
    ];
    for airport in airports {
        each_contract_can_be_met_alone(airport, PURSE, |contract| contract.needs.is_some());
    }
}

#[test]
fn the_first_half_can_be_finished() {
    for airport in ["puddleton", "alpine_halt", "costa_mirage", "old_harbour"] {
        for seed in 1..=5 {
            let career = bot::play(content(airport), seed, None, Mind::Open, DAYS);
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

/// The last contract asks for the finished dome. That takes nearly all the last airport earns: the
/// site beside the runway or a wing on top of it means some days more.
#[test]
fn homecoming_can_be_won_and_the_money_is_not_left_over() {
    let aim = Aim { contract: "homecoming", keeps_room: false };
    let mix = Mind::Only(Idea::Mix(0));
    let career = bot::play(content("meridian"), 1, Some(aim), mix, 28);
    let books = &career.world.books;
    println!("Homecoming on day {}, {} in the till, {:?}", books.day - 1, books.money, books.works);
    let last = career.reports.last().expect("days were played");
    assert!(last.contracts.iter().any(|line| line.contract == "homecoming" && line.met));
    assert!(books.money < 100_000, "{} is left over", books.money);
}
