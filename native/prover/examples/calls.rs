//! What it costs to say yes on the telephone: for every call of an airport the evening after the first answer
//! minus the one after the last, over machines that are big enough and some that are not. An amount is
//! worth a thought when the middle of these is close to nothing.
//! `cargo run --release -p prover --example calls -- costa_mirage phone_test,early_ship`

use prover::asked;
use prover::evening;

const DAYS: [u32; 4] = [3, 5, 7, 8];
const CROWDS: [u32; 5] = [100, 130, 160, 200, 250];
const MOMENTS: [u32; 2] = [90, 150];

fn main() {
    let mut words = std::env::args().skip(1);
    let airport = words.next().expect("an airport");
    let calls = words.next().expect("calls with a comma between them");
    let nights: Vec<_> = DAYS.iter().map(|day| evening::before(&airport, *day)).collect();
    for call in calls.split(',') {
        let mut gains = Vec::new();
        for night in &nights {
            for percent in CROWDS {
                let busy = asked::with_bags(night, percent);
                for at in MOMENTS {
                    let ways = asked::answers(&busy, call, at);
                    if let [first, .., last] = &ways[..] {
                        gains.push(first.money - last.money);
                    }
                }
            }
        }
        gains.sort_unstable();
        let at = |percent: usize| gains.get(gains.len() * percent / 100).copied().unwrap_or(0);
        let wins = gains.iter().filter(|gain| **gain > 0).count();
        println!(
            "{call}: the first answer is better {wins} times of {}, by {} {} {} {} {}",
            gains.len(),
            at(10),
            at(25),
            at(50),
            at(75),
            at(90)
        );
    }
}
