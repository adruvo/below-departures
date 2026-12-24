//! Saves from before the floors were redrawn. What was built then does not fit into the building
//! any more, so the career goes on from the night before the saved day with an empty floor and
//! the full price of the old machine in the till. The shop may sell other parts now, so all stamps
//! come back as well.

use std::sync::Arc;

use serde::Deserialize;

use crate::campaign::Signed;
use crate::content::Content;
use crate::part::PartKind;
use crate::save::LoadError;
use crate::world::World;

/// What of an older version still means something.
#[derive(Deserialize)]
pub(crate) struct OldSave {
    airport: String,
    seed: u64,
    clock: u32,
    books: OldBooks,
    parcels: Vec<bool>,
    parts: Vec<OldPart>,
}

#[derive(Deserialize)]
struct OldBooks {
    day: u32,
    money: u32,
    stamps: u32,
    groups: Vec<usize>,
    signed: Vec<OldSigned>,
    finished: bool,
    medals: [u8; 3],
}

#[derive(Deserialize)]
struct OldSigned {
    contract: String,
    met: bool,
    stamped: bool,
}

#[derive(Deserialize)]
struct OldPart {
    kind: PartKind,
}

pub(crate) fn load(content: Arc<Content>, save: OldSave) -> Result<World, LoadError> {
    if content.airport.id != save.airport {
        return Err(LoadError::WrongAirport);
    }
    let refund: u32 = save.parts.iter().map(|part| content.part(part.kind).cost).sum();
    let mut world = World::bare(content, save.seed);
    world.clock = save.clock;
    for id in
        (0..world.layout.owned_parcels().len()).filter(|id| save.parcels.get(*id) == Some(&true))
    {
        world.layout.own_parcel(id);
    }
    let books = &mut world.books;
    books.day = save.books.day;
    books.money = save.books.money + refund;
    books.stamps = save.books.stamps + save.books.groups.len() as u32;
    books.finished = save.books.finished;
    books.medals = save.books.medals;
    books.signed = save
        .books
        .signed
        .into_iter()
        .map(|OldSigned { contract, met, stamped }| Signed { contract, met, stamped, missed: 0 })
        .collect();
    books.forget_unknown(&world.content);
    world.assemble_all();
    world.prepare_day();
    Ok(world)
}
