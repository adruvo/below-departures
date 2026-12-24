//! The floor plans the bot tries for the flights of tomorrow: every idea in every style.

use sim::part::{PartKind, PartSpec};
use sim::world::World;

use crate::bot::Mind;
use crate::comb::{self, Style};
use crate::grand;
use crate::machine::{self, Idea};
use crate::screened;

/// All plans that come into question, each of them once, with the idea behind it. Of equally good ones the
/// first is taken.
pub fn all(world: &World, mind: Mind) -> Vec<(Idea, Vec<PartSpec>)> {
    let ideas: Vec<Idea> = match mind {
        Mind::Open => Idea::ALL.into_iter().map(|(_, idea)| idea).collect(),
        // Until their parts are unlocked its friends get along like everybody else.
        Mind::Only(idea) if !idea.has_all(world) => idea.instead(),
        Mind::Only(idea) => vec![idea],
    };
    let styles = styles(world);
    let grand = styles.iter().map(|style| (Idea::Loop, grand::draw(world, *style)));
    let grand = grand.filter(|(idea, _)| ideas.contains(idea));
    let plain = styles.iter().map(|style| (Idea::Comb, draw(world, *style)));
    let plain = plain.filter(|(idea, _)| ideas.contains(idea));
    let whole = ideas
        .iter()
        .flat_map(|idea| machine::plans(world, *idea).into_iter().map(move |place| (*idea, place)));
    let mut plans: Vec<(Idea, Vec<PartSpec>)> = Vec::new();
    for (idea, place) in grand.chain(plain).chain(whole) {
        // Styles differ on paper only while there are few bags.
        if !place.is_empty() && plans.iter().all(|(_, known)| *known != place) {
            plans.push((idea, place));
        }
    }
    plans
}

fn styles(world: &World) -> Vec<Style> {
    let has = |part: &PartKind| world.books.parts.contains(part);
    let belts = [PartKind::Belt, PartKind::FastBelt, PartKind::ExpressBelt];
    let deepest = comb::deepest(world);
    let mut styles = Vec::new();
    for main in belts.into_iter().filter(has) {
        let plain = Style { main, branch: main, racks: false, depth: 1, split: false };
        let mut shapes = vec![plain];
        if has(&PartKind::Store) {
            shapes.push(Style { racks: true, ..plain });
            if deepest > 1 {
                shapes.push(Style { racks: true, depth: deepest, ..plain });
            }
        }
        if deepest > 1 {
            // Room for a main belt more goes with room for deep fans.
            shapes.extend(shapes.clone().into_iter().map(|style| Style { split: true, ..style }));
        }
        styles.extend(shapes);
    }
    styles
}

/// The reference plan for the flights of tomorrow.
fn draw(world: &World, style: Style) -> Vec<PartSpec> {
    if world.content.airport.security {
        screened::draw(world, style)
    } else {
        comb::draw(world, style)
    }
}
