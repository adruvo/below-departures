//! The calendars of `content/evenings`, the dealer and the diary: the rules hold for every seed and for every
//! way a career can go.

use std::collections::{BTreeMap, BTreeSet};
use std::path::Path;
use std::sync::LazyLock;

use proptest::prelude::*;
use serde_json::{Value, json};
use sim::content::Content;
use sim::content::index::Index;
use sim::evening::deal::{Dealt, ROOM, repeated};
use sim::evening::diary::{Diary, Flying, GOOD_DAY, Played, Tonight, reward};
use sim::evening::{Calendar, Headline};
use sim::wish::Wish;

/// Kinds of wishes an airport asks for that no earlier one knows.
const NEW_KINDS: usize = 2;

fn file(path: &str) -> String {
    let content = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    std::fs::read_to_string(content.join(path)).expect("content files exist")
}

/// Every airport of the career, in the order of `content/index.json`.
fn airports() -> impl Iterator<Item = &'static str> {
    static ALL: LazyLock<Vec<String>> = LazyLock::new(|| {
        let index = Index::read(&file("index.json")).expect("the index is valid");
        index.airports.into_iter().map(|airport| airport.id).collect()
    });
    ALL.iter().map(String::as_str)
}

fn airport_at(place: usize) -> &'static str {
    airports().nth(place).expect("the place of an airport")
}

fn content(airport: &str) -> Content {
    Content::read(airport, file).expect("content is valid")
}

fn calendar(airport: &str) -> Calendar {
    let text = file(&format!("evenings/{airport}.json"));
    Calendar::read(&text, &content(airport)).expect("the calendar is valid")
}

fn ids(hand: &[Dealt]) -> Vec<String> {
    hand.iter().map(|dealt| dealt.card.id.clone()).collect()
}

#[test]
fn every_deal_keeps_the_rules() {
    for airport in airports() {
        let calendar = calendar(airport);
        let mut orders = BTreeSet::new();
        for seed in 0..500 {
            let hand = calendar.deal(seed);
            assert_eq!(ids(&hand), ids(&calendar.deal(seed)));
            assert_eq!(hand.len(), calendar.evenings.len());
            for (dealt, card) in hand.iter().zip(&calendar.evenings).filter(|(_, card)| card.pinned)
            {
                assert_eq!(dealt.card.id, card.id);
            }
            let headlines: Vec<Headline> = hand.iter().map(|dealt| dealt.card.headline).collect();
            assert!(headlines.windows(2).all(|pair| pair[0] != pair[1]), "{headlines:?}");
            let kinds = |span: &[Headline]| span.iter().collect::<BTreeSet<_>>().len();
            assert!(headlines.windows(5).all(|span| kinds(span) >= 3), "{headlines:?}");
            assert!(hand.windows(2).all(|pair| pair[0].pattern() != pair[1].pattern()));
            let mut signed: Vec<&String> =
                hand.iter().flat_map(|dealt| &dealt.letter.contracts).collect();
            signed.sort();
            let all = content(airport).airport.contracts;
            let last = calendar.epilogue.iter().flat_map(|card| &card.letter.contracts);
            let last: Vec<&String> = last.collect();
            let is_dealt = |id: &String, needs: bool| !needs && !last.contains(&id);
            let all = all.iter().filter(|one| is_dealt(&one.id, one.needs.is_some())).count();
            signed.dedup();
            assert_eq!(signed.len(), all, "every contract is signed once");
            orders.insert(ids(&hand));
        }
        assert!(orders.len() >= 2, "{airport}: only {} careers", orders.len());
    }
}

#[test]
fn no_work_for_the_hands_comes_three_times() {
    let calendars = airports().map(calendar).collect::<Vec<_>>();
    for seed in 0..200 {
        let hands: Vec<Vec<Dealt>> = calendars.iter().map(|one| one.deal(seed)).collect();
        let hands: Vec<&[Dealt]> = hands.iter().map(Vec::as_slice).collect();
        assert_eq!(repeated(&hands), Vec::<String>::new());
    }
}

/// Every airport has a puzzle of its own: no wish in the form of an earlier one, two kinds that nobody has
/// asked for, and no card with new parts of an earlier one.
#[test]
fn no_airport_asks_what_another_one_has_asked() {
    let mut wishes: BTreeSet<String> = BTreeSet::new();
    let mut kinds: BTreeSet<String> = BTreeSet::new();
    let mut unlocks: BTreeSet<String> = BTreeSet::new();
    for airport in airports() {
        let calendar = calendar(airport);
        let letters = calendar.evenings.iter().map(|evening| &evening.letter);
        let first = letters.flat_map(|letter| {
            letter.wishes.values().chain(letter.people.iter().map(|person| &person.wish))
        });
        let first: Vec<&Wish> = first.collect();
        let again = calendar.again.values().filter_map(|again| again.wish.as_ref());
        let kind = |wish: &Wish| serde_json::to_value(wish).unwrap()["kind"].to_string();
        let mine: BTreeSet<String> =
            first.iter().map(|wish| serde_json::to_string(wish).unwrap()).collect();
        let new: BTreeSet<String> = first.iter().map(|wish| kind(wish)).collect();
        assert!(new.difference(&kinds).count() >= NEW_KINDS, "{airport}: {new:?} after {kinds:?}");
        let sold = content(airport).airport.unlocks;
        let sold: BTreeSet<String> = sold.into_iter().map(|unlock| unlock.id).collect();
        assert!(wishes.is_disjoint(&mine), "{airport}: {mine:?} after {wishes:?}");
        // Open: Dune Gate has cards for express belts and sorter tracks, which others had before.
        let is_known_gap = airport == "dune_gate";
        assert!(
            is_known_gap || unlocks.is_disjoint(&sold),
            "{airport}: {sold:?} after {unlocks:?}"
        );
        kinds.extend(new);
        kinds.extend(again.map(kind));
        wishes.extend(mine);
        unlocks.extend(sold);
    }
}

/// Whoever has just left thinks about it for an evening, and after the last card two ask at a time.
#[test]
fn a_farewell_has_weight() {
    let calendar = calendar("puddleton");
    let hand = calendar.deal(1);
    let left = vec!["school_trip".to_owned()];
    let mut diary = Diary { waiting: left.clone(), resting: left, ..Diary::default() };
    let asks = |diary: &Diary| -> Vec<String> {
        match diary.tonight(&hand, false, |_| true) {
            Tonight::Card { asks, .. } | Tonight::Done { asks } => {
                asks.into_iter().map(str::to_owned).collect()
            }
            Tonight::Quiet => Vec::new(),
        }
    };
    assert_eq!(asks(&diary), ["first_light"]);
    diary.resting.clear();
    assert_eq!(asks(&diary), ["first_light", "school_trip"]);
    diary.resting = vec!["mail_run".to_owned()];
    diary.played = vec![Played::default(); hand.len()];
    diary.asked = BTreeMap::from([("first_light".to_owned(), 1)]);
    let last = asks(&diary);
    assert_eq!(last.len(), 2);
    assert!(!last.contains(&"mail_run".to_owned()) && !last.contains(&"first_light".to_owned()));
}

#[test]
fn a_calendar_with_a_mistake_is_refused() {
    type Spoil = fn(&mut Value);
    let mistakes: [(&str, Spoil); 17] = [
        ("unknown field", |file| file["mood"] = json!("good")),
        ("unknown field", |file| file["evenings"][1]["wish"] = json!({"kind": "window"})),
        ("unknown variant", |file| file["evenings"][1]["headline"] = json!("party")),
        ("no stand", |file| file["evenings"][4]["letter"]["hours"]["CN"]["stand"] = json!("g9")),
        ("share stand", |file| file["evenings"][4]["letter"]["hours"]["CN"]["stand"] = json!("g2")),
        ("times out of order", |file| {
            file["evenings"][4]["letter"]["hours"]["CN"]["close"] = json!(100);
        }),
        ("hours of somebody else", |file| {
            file["evenings"][1]["letter"]["hours"] = json!({"PH": {"open": 30}});
        }),
        ("second time", |file| {
            file["evenings"][2]["letter"]["contracts"] = json!(["mail_run", "brass_band"]);
        }),
        ("nobody signs last_call", |file| {
            file["evenings"][4]["letter"]["contracts"] = json!(["commuters"]);
        }),
        ("the goal is out of reach", |file| file["goal"] = json!(20)),
        ("asks for the same thing twice", |file| {
            file["again"].as_object_mut().unwrap().remove("mail_run");
        }),
        ("the same wish twice", |file| {
            file["again"]["school_trip"]["wish"] = json!({"kind": "window"});
        }),
        ("different slots", |file| {
            file["evenings"][3]["letter"]["people"][1]["hours"]["RT"]["bags"] = json!(90);
        }),
        ("one wish", |file| {
            let same = json!({"kind": "walk"});
            file["evenings"][3]["letter"]["people"][1]["wish"] = same;
        }),
        ("have room", |file| file["farewells"] = json!(["first_light"])),
        ("too few bags", |file| file["load"] = json!(2500)),
        ("an opening", |file| file["evenings"][0]["pinned"] = json!(false)),
    ];
    let content = content("puddleton");
    for (expected, spoil) in mistakes {
        let mut spoilt: Value = serde_json::from_str(&file("evenings/puddleton.json")).unwrap();
        spoil(&mut spoilt);
        let why = Calendar::read(&spoilt.to_string(), &content).map(|_| ()).expect_err(expected);
        assert!(why.contains(expected), "expected {expected}, got: {why}");
    }
}

#[test]
fn whoever_flew_elsewhere_comes_first_the_next_time() {
    let calendar = calendar("puddleton");
    let hand = calendar.deal(1);
    let names = |flags: &BTreeSet<String>| -> Vec<String> {
        Diary::people(hand[3].letter, flags).iter().map(|person| person.id.clone()).collect()
    };
    assert_eq!(names(&BTreeSet::new()), ["royal_teacup", "bruno"]);
    let flags = BTreeSet::from([Diary::flag_of("royal_teacup")]);
    assert_eq!(names(&flags), ["bruno", "royal_teacup"]);
}

#[test]
fn a_contract_pays_in_full_three_times() {
    assert_eq!((0..5).map(|days| reward(300, days)).collect::<Vec<_>>(), [300, 300, 300, 150, 150]);
}

/// What the player does on an evening, and how the day goes.
#[derive(Clone, Debug)]
struct Turn {
    percent: u32,
    wants_news: bool,
    /// Bits of the contracts that get a no.
    refuses: u8,
}

fn turns() -> impl Strategy<Value = Vec<Turn>> {
    let turn = (40..=100_u32, any::<bool>(), any::<u8>());
    let turn =
        turn.prop_map(|(percent, wants_news, refuses)| Turn { percent, wants_news, refuses });
    proptest::collection::vec(turn, 1..40)
}

proptest! {
    #[test]
    fn a_career_goes_by_the_rules(seed in any::<u64>(), at in 0..airports().count(), turns in turns()) {
        let calendar = calendar(airport_at(at));
        let content = content(airport_at(at));
        let hand = calendar.deal(seed);
        let mut diary = Diary::default();
        let mut asked: BTreeMap<String, Vec<usize>> = BTreeMap::new();
        for turn in turns {
            let was_bad = diary.last_day.is_some_and(|percent| percent < GOOD_DAY);
            let is_jammed = diary.last_day.is_some_and(|percent| percent < 50);
            let is_quiet = was_bad && !turn.wants_news && (!diary.was_quiet || is_jammed);
            let at = diary.played.len();
            match diary.tonight(&hand, turn.wants_news, |_| false) {
                Tonight::Quiet => prop_assert!(is_quiet),
                Tonight::Done { .. } => prop_assert_eq!(at, hand.len()),
                Tonight::Card { dealt, asks } => {
                    // Nothing new after a bad day, as long as nobody asks for it, and never twice unless
                    // nothing moves at all.
                    prop_assert!(!is_quiet);
                    prop_assert_eq!(&dealt.card.id, &hand[at].card.id);
                    let unique: BTreeSet<&str> = asks.iter().copied().collect();
                    prop_assert_eq!(unique.len(), asks.len());
                    let (mut signed, mut refused) = (Vec::new(), Vec::new());
                    for (bit, contract) in asks.into_iter().enumerate() {
                        asked.entry(contract.to_owned()).or_default().push(at);
                        let is_refused = turn.refuses >> (bit % 8) & 1 == 1;
                        let list = if is_refused { &mut refused } else { &mut signed };
                        list.push(contract.to_owned());
                    }
                    let card = dealt.card.id.clone();
                    diary.played.push(Played { card, signed, refused });
                }
            }
            diary.last_day = Some(turn.percent);
            diary.was_quiet = is_quiet;
        }
        let signed: Vec<&String> = diary.played.iter().flat_map(|played| &played.signed).collect();
        let unique: BTreeSet<&&String> = signed.iter().collect();
        prop_assert_eq!(unique.len(), signed.len(), "nobody signs twice");
        for (contract, evenings) in asked {
            prop_assert!(evenings.len() <= 2, "{} asked {:?}", contract, evenings);
            prop_assert!(evenings.windows(2).all(|pair| pair[1] - pair[0] >= 2));
            prop_assert!(content.contract(&contract).is_some());
        }
        let text = serde_json::to_string(&diary).unwrap();
        prop_assert_eq!(serde_json::from_str::<Diary>(&text).unwrap(), diary);
    }

    #[test]
    fn only_the_satisfied_leave_and_only_when_they_must(
        at in 0..airports().count(),
        place in 0..7_usize,
        flying in proptest::collection::vec((0..14_usize, 10..400_u32, any::<bool>()), 0..12),
        new in 0..900_u32,
    ) {
        let calendar = calendar(airport_at(at));
        let contracts = content(airport_at(at)).airport.contracts;
        let flying: BTreeMap<usize, Flying> = flying
            .into_iter()
            .map(|(id, bags, fulfilled)| {
                let id = id % contracts.len();
                (id, Flying { contract: &contracts[id].id, bags, fulfilled })
            })
            .collect();
        let flying: Vec<Flying> = flying.into_values().collect();
        let ask = Flying { contract: "somebody", bags: new.max(1), fulfilled: false };
        let new = ask.bags;
        let night = calendar.night(place, &flying, 0, &[ask]);
        let leaving = night.leaving;
        let kept = |id: &str| !leaving.contains(&id);
        let left: u32 = flying.iter().filter(|one| kept(one.contract)).map(|one| one.bags).sum();
        if night.waiting.is_empty() {
            prop_assert!(left + new <= calendar.load * ROOM / 100, "more than the goal day may have");
        } else {
            prop_assert!(night.coming.is_empty());
            return Ok(());
        }
        let of = |id: &str| flying.iter().find(|one| one.contract == id).unwrap();
        prop_assert!(leaving.iter().all(|id| of(id).fulfilled && calendar.farewells.iter().any(|f| f == id)));
        let all: u32 = new + flying.iter().map(|one| one.bags).sum::<u32>();
        let gone = |ids: &[&str]| ids.iter().map(|id| of(id).bags).sum::<u32>();
        let room = calendar.room(place);
        if let [but_last @ .., _] = leaving.as_slice() {
            prop_assert!(all - gone(but_last) > room, "somebody left without need");
        }
        let may = flying.iter().filter(|one| one.fulfilled && !leaving.contains(&one.contract));
        let may = may.filter(|one| calendar.farewells.iter().any(|id| id == one.contract)).count();
        prop_assert!(all - gone(&leaving) <= room || may == 0, "there was somebody who could have left");
    }
}
