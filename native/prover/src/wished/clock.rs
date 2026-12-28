//! The machines the bot knows for wishes about the hour.

use sim::hold::Until;
use sim::part::PartKind;
use sim::wish::Wish;

use super::block::{Piece, When};
use super::cookbook::{All, FERRY, racks, riders, towers};
use super::recipe::{Recipe, Stage};

/// Fields a cart rides that flies over a quiet place.
const FAR: i16 = 14;

pub(super) fn recipes(all: &All, best: PartKind, wish: &Wish) -> Vec<Recipe> {
    let through = |piece: Piece| vec![Stage::Through(piece)];
    let bar = |until: Until| Stage::Through(Piece::Bar { until });
    match wish {
        Wish::Teams { bags: team, .. } => {
            let ten = bar(Until::Bags(*team));
            vec![
                all("racks and a bar for a team", best, &|guest| {
                    vec![Stage::Through(racks(guest.bags())), ten.clone()]
                }),
                all("towers and a bar for a team", best, &|guest| {
                    vec![Stage::Through(towers(guest.bags())), ten.clone()]
                }),
                all("a loop and a bar for a team", best, &|guest| {
                    vec![Stage::Through(riders(guest.bags(), When::Open)), ten.clone()]
                }),
                all("racks and an express cart", best, &|guest| {
                    vec![
                        Stage::Through(racks(guest.bags())),
                        Stage::Through(Piece::Cart { fields: FERRY }),
                    ]
                }),
            ]
        }
        Wish::Show { from, .. } => vec![
            all("a bar for the hour and the glass", best, &|_| {
                vec![bar(Until::Hour(*from)), Stage::Over]
            }),
            all("a loop until the hour and the glass", best, &|guest| {
                vec![Stage::Through(riders(guest.bags(), guest.from(*from))), Stage::Over]
            }),
            all("a loop over the glass", best, &|guest| {
                vec![Stage::OverIn(riders(guest.bags(), When::Open))]
            }),
            all("over the glass and into racks", best, &|guest| {
                vec![Stage::Over, Stage::Through(racks(guest.bags()))]
            }),
        ],
        Wish::Hush { to, .. } => vec![
            all("a bar until the hour is over", best, &|_| vec![bar(Until::Hour(*to))]),
            all("racks until the gate opens", best, &|guest| through(racks(guest.bags()))),
            all("a cart over the quiet place", best, &|_| through(Piece::Cart { fields: FAR })),
        ],
        _ => vec![
            all("slow belts and racks", PartKind::Belt, &|guest| through(racks(guest.bags()))),
            all("a line of its own with racks", best, &|guest| through(racks(guest.bags()))),
            all("a line of its own with towers", best, &|guest| through(towers(guest.bags()))),
        ],
    }
}
