//! Machines for those who ask how their bags are packed.

use sim::node::BOX_BAGS;
use sim::part::PartKind;
use sim::units::TICKS_PER_SECOND;
use sim::wish::Wish;

use super::block::Piece;
use super::cookbook::{All, FERRY};
use super::recipe::{Guest, Recipe, Stage};
use crate::yard::TOWER;

/// Seconds in which a whole plane is packed.
const PACKING: u32 = 45;
/// Seconds before the door opens in which loose bags come out of their towers.
const ON_THE_WAY: u32 = 8;

fn packer(guest: &Guest) -> Stage {
    // Whoever comes while the door is open does not wait.
    let boxes = guest.bags().div_ceil(BOX_BAGS) as i16;
    Stage::Through(Piece::Packer { boxes })
}

/// For wishes that say nothing of boxes: what is asked for, and then the box.
pub(super) fn beside(all: &All, belt: PartKind, wish: &Wish) -> Vec<Recipe> {
    match wish {
        Wish::Window {} => vec![
            all("over the glass and into boxes", belt, &|guest| vec![Stage::Over, packer(guest)]),
            all("boxes over the glass", belt, &|guest| vec![packer(guest), Stage::Over]),
        ],
        Wish::KidGloves { .. } => {
            vec![all("into boxes and nobody pushes", belt, &|guest| vec![packer(guest)])]
        }
        _ => Vec::new(),
    }
}

pub(super) fn recipes(all: &All, belt: PartKind, wish: &Wish) -> Vec<Recipe> {
    let towers = |guest: &Guest, lead: u32| {
        Stage::Through(Piece::Towers { count: guest.bags().div_ceil(TOWER), lead })
    };
    let cart = || Stage::Through(Piece::Cart { fields: FERRY });
    let way = |name: &'static str, stages: &dyn Fn(&Guest) -> Vec<Stage>| all(name, belt, stages);
    match wish {
        Wish::Loose {} => vec![
            way("towers and nobody packs", &|guest| vec![towers(guest, ON_THE_WAY)]),
            way("two ways of towers", &|guest| {
                let half = || {
                    let count = guest.bags().div_ceil(2 * TOWER);
                    vec![Stage::Through(Piece::Towers { count, lead: ON_THE_WAY })]
                };
                let first = super::recipe::First::Turns;
                vec![Stage::Part { by: None, right: half(), on: half(), first }]
            }),
            way("a loop until the door opens", &|guest| {
                let second = (guest.flight.open / TICKS_PER_SECOND).saturating_sub(ON_THE_WAY);
                let bends = crate::yard::bends(guest.bags());
                vec![Stage::Through(Piece::Loop { bends, when: guest.from(second) })]
            }),
        ],
        _ => vec![
            way("a machine behind the desk", &|guest| vec![packer(guest)]),
            way("a machine and a cart for its boxes", &|guest| vec![packer(guest), cart()]),
            way("towers and a machine", &|guest| vec![towers(guest, PACKING), packer(guest)]),
        ],
    }
}
