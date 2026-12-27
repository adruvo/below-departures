//! What content.md of the plan calls T1, S1 and S2: no answer on the telephone and nobody on shift is always the
//! right one, and a machine that is much too small loses whoever is called.

use std::collections::BTreeMap;

use prover::asked::{self, Way};
use prover::evening;

/// Percent of the bags for which the machine was built.
const CROWDS: [u32; 5] = [100, 130, 160, 200, 250];

fn best(ways: &[Way]) -> &str {
    let most = ways.iter().rev().max_by_key(|way| way.money);
    most.map_or("", |way| way.choice.as_str())
}

/// The best man pays with a stamp against money, so he is not in here: what a stamp is worth is for the player.
#[test]
fn no_answer_on_the_telephone_is_always_the_right_one() {
    for call in ["phone_test", "captain", "early_ship", "ice_cart"] {
        let mut times = BTreeMap::<String, u32>::new();
        for day in [3, 5, 7, 9, 12] {
            let night = evening::before("costa_mirage", day);
            for (percent, at) in CROWDS.iter().flat_map(|percent| [(percent, 90), (percent, 150)]) {
                let ways = asked::answers(&asked::with_bags(&night, *percent), call, at);
                if ways.len() > 1 {
                    *times.entry(best(&ways).to_owned()).or_default() += 1;
                }
            }
        }
        let states: u32 = times.values().sum();
        println!("{call}: {times:?} of {states}");
        // A busy hall is not rung at, so many of these states have no call at all.
        assert!(states >= 20, "{call} rings in {states} of 50 states");
        let most = times.values().max().copied().unwrap_or(0);
        assert!(most * 100 <= states * 80, "{call}: {times:?}");
    }
}

/// Takes a few minutes: `cargo test --release -p prover --test hands -- --ignored`.
#[test]
#[ignore = "takes minutes, run it when somebody on shift changes"]
fn everybody_on_shift_is_the_best_somewhere_and_nobody_everywhere() {
    let people = ["bo_larkin", "ines_vidal", "gustav_rehn", "harold", "mrs_pell"];
    let mut times = BTreeMap::<String, u32>::new();
    let mut states = 0;
    for (airport, day) in [
        ("alpine_halt", 5),
        ("alpine_halt", 8),
        ("costa_mirage", 5),
        ("costa_mirage", 9),
        ("old_harbour", 5),
        ("fogmoor", 5),
    ] {
        let night = evening::before(airport, day);
        for percent in CROWDS {
            let ways = asked::calls(&asked::with_bags(&night, percent), &people);
            let nobody = &ways[0];
            if percent == 250 {
                let most = ways.iter().map(|way| way.delivered).max().unwrap_or(0);
                let is_little = most * 100 <= nobody.delivered * 115;
                assert!(is_little, "{airport} {day}: {most} instead of {}", nobody.delivered);
            }
            *times.entry(best(&ways).to_owned()).or_default() += 1;
            states += 1;
        }
    }
    println!("{times:?} of {states}");
    for who in people {
        let share = times.get(who).copied().unwrap_or(0) * 100 / states;
        assert!((1..=50).contains(&share), "{who}: {times:?} of {states}");
    }
}
