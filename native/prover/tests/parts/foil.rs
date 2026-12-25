//! Trays tip what is fragile, so a sorter loop at Meridian loses every instrument. Foil saves them, if they
//! have a lane of their own: in the way of all others the wrapper holds up the whole hall.

use prover::bot;
use prover::evening::{self, Outcome};
use prover::machine::{self, Idea};
use sim::bag::BagKind;
use sim::part::{PartKind, PartSpec};
use sim::rule::{Condition, Rule};
use sim::world::World;
use sim::{Command, CommandError};

/// Fields of a lane beside the belt.
const LANE: usize = 7;

fn night(day: u32) -> World {
    let mut world = evening::before("meridian", day);
    world.books.money += 100_000;
    world
}

/// The best machine of one idea for the evening.
fn best(world: &World, idea: Idea) -> Vec<PartSpec> {
    let plans = machine::plans(world, idea);
    plans.into_iter().max_by_key(|plan| play(world, plan).profit).expect("a plan that can be paid")
}

fn play(world: &World, plan: &[PartSpec]) -> Outcome {
    let mut world = world.clone();
    world.apply(bot::rebuild(&world, plan.to_vec())).expect("it can be built");
    evening::play(&world).1
}

/// Belts from the loop back to the hall, the ones that lead onto a tray first.
fn feeders(plan: &[PartSpec]) -> Vec<Vec<PartSpec>> {
    let is_track =
        |part: &&PartSpec| matches!(part.kind, PartKind::SorterTrack | PartKind::SorterExit);
    let tracks: Vec<_> = plan.iter().filter(is_track).map(|part| part.cell).collect();
    let ends = plan
        .iter()
        .filter(|part| part.kind.is_belt() && tracks.contains(&part.cell.step(part.dir)));
    let before = |here: &PartSpec| {
        let leads_here =
            |part: &&PartSpec| part.kind.is_belt() && part.cell.step(part.dir) == here.cell;
        plan.iter().find(leads_here).cloned()
    };
    ends.map(|end| std::iter::successors(Some(end.clone()), before).take(120).collect()).collect()
}

/// Puts what `draw` makes of a straight piece of belt into every way onto the loop, where it fits first.
fn with(
    world: &World,
    plan: &[PartSpec],
    draw: impl Fn(&PartSpec, bool) -> (usize, Vec<PartSpec>),
) -> Vec<PartSpec> {
    let mut plan = plan.to_vec();
    for way in feeders(&plan) {
        let straight =
            way.windows(LANE).filter(|run| run.iter().all(|part| part.dir == run[0].dir));
        let tries = straight.flat_map(|run| [(run, false), (run, true)]);
        let found = tries.into_iter().find_map(|(run, mirrored)| {
            let (gone, new) = draw(&run[LANE - 1], mirrored);
            let gone: Vec<_> = run[LANE - gone..].iter().map(|part| part.cell).collect();
            let kept = plan.iter().filter(|part| !gone.contains(&part.cell)).cloned();
            let plan: Vec<PartSpec> = kept.chain(new).collect();
            let fits = world.check(&bot::rebuild(world, plan.clone()));
            assert_ne!(fits, Err(CommandError::TooExpensive));
            fits.is_ok().then_some(plan)
        });
        plan = found.unwrap_or(plan);
    }
    plan
}

/// A sign sends the instruments into a lane with a wrapper, and back behind it.
fn lane(first: &PartSpec, mirrored: bool) -> (usize, Vec<PartSpec>) {
    let condition = Condition::Kind { kind: BagKind::Instrument };
    let sign = PartSpec::new(PartKind::Diverter, first.cell, first.dir).mirrored(mirrored);
    let sign = sign.with_rule(Rule { condition, ..Rule::default() });
    let side = sign.exit_side().1;
    let beside =
        |step, kind, dir| PartSpec::new(kind, first.cell.step(side).offset(first.dir, step), dir);
    let wrapper = beside(1, PartKind::FoilWrapper, first.dir);
    (1, vec![sign, beside(0, first.kind, first.dir), wrapper, beside(4, first.kind, side.back())])
}

/// The wrapper stands in the way of everybody.
fn inline(first: &PartSpec, _: bool) -> (usize, Vec<PartSpec>) {
    (3, vec![PartSpec::new(PartKind::FoilWrapper, first.cell, first.dir)])
}

/// Bags on time, contracts and dollars of the best loop, and of the same with `draw` before it.
fn compare(day: u32, draw: impl Fn(&PartSpec, bool) -> (usize, Vec<PartSpec>)) -> [Outcome; 2] {
    let world = night(day);
    let plan = best(&world, Idea::Loop);
    let both = [play(&world, &plan), play(&world, &with(&world, &plan, draw))];
    println!("day {day}: {both:?}");
    both
}

#[test]
fn a_lane_with_foil_makes_the_loop_a_machine_for_meridian() {
    for day in 5..=9 {
        let [plain, foil] = compare(day, lane);
        assert!(foil.met > plain.met && foil.delivered > plain.delivered, "day {day}");
        assert!(foil.profit * 100 > plain.profit * 115, "day {day}");
    }
}

/// It gives the loop a chance, not the crown: the machine of the career has no trays under its instruments.
#[test]
fn the_best_machine_does_not_need_it() {
    let world = night(8);
    let own = evening::play(&world).1.profit;
    assert!(own > compare(8, lane)[1].profit + 1000);
}

#[test]
fn in_the_way_of_everybody_it_holds_up_the_hall() {
    for day in 8..=10 {
        let [plain, foil] = compare(day, inline);
        assert!(foil.delivered + 100 < plain.delivered, "day {day}");
    }
}

/// On the belts of a machine without trays there is nothing to save, and much to hold up.
#[test]
fn where_nothing_tips_it_is_only_in_the_way() {
    for day in [6, 8, 10, 12, 14, 16] {
        let world = night(day);
        let plain = evening::play(&world).1.profit;
        let layout = &world.layout;
        let is_belt = |cell, dir| {
            layout
                .part_at(cell)
                .is_some_and(|part| part.spec.kind.is_belt() && part.spec.dir == dir)
        };
        let is_free = |part: &PartSpec| {
            (0..3).all(|step| is_belt(part.cell.offset(part.dir, step), part.dir))
        };
        let places = layout.sorted_where(is_free);
        let mut worst = 0;
        for id in places.iter().step_by(places.len().div_ceil(12)) {
            let spec = &layout.part(*id).spec;
            let place = vec![PartSpec::new(PartKind::FoilWrapper, spec.cell, spec.dir)];
            let mut other = world.clone();
            if other.apply(Command::Edit { remove: Vec::new(), place }).is_ok() {
                let profit = evening::play(&other).1.profit;
                assert!(profit <= plain, "day {day}: {:?} helps", spec.cell);
                worst = worst.max(plain - profit);
            }
        }
        assert!(worst > 1000, "day {day}: {worst}");
    }
}
