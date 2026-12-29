//! The advice of the evening over careers of an average player.

use prover::advised;
use prover::evening;

use crate::content;

#[test]
fn an_advice_brings_more_bags_than_untried_words() {
    let mut all = Vec::new();
    for airport in evening::airports() {
        for seed in 1..=2 {
            all.extend(advised::career(content(airport), seed));
        }
    }
    println!("{}", advised::sum_up(&all));
    assert!(!all.is_empty(), "no evening with an advice");
    all.iter().for_each(|said| assert!(said.is_true(), "{said}"));
}
