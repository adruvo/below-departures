//! Codes players send each other, and the schedule of the day.

use std::sync::Arc;

use godot::prelude::*;
use sim::content::index::Index;
use sim::part::PartSpec;
use sim::share::Shared;
use sim::world::World;

use crate::SimWorld;
use crate::convert::{from_variant, to_dictionary, to_variant};

/// Rows of parts as GDScript keeps them. A save that was changed by hand holds none.
fn parts_of(parts: &Array<Variant>) -> Vec<PartSpec> {
    from_variant(&parts.to_variant()).unwrap_or_default()
}

fn code_of(shared: Shared) -> GString {
    if shared.parts().is_empty() {
        return GString::new();
    }
    GString::from(shared.encode().as_str())
}

#[godot_api(secondary)]
impl SimWorld {
    /// The airport that is played on a date. `index` is the text of `content/index.json`.
    #[func]
    fn daily_airport(date: i64, index: GString) -> GString {
        let index = Index::read(&index.to_string()).expect("the index was checked");
        index.airport_of(date as u32).map(GString::from).unwrap_or_default()
    }

    /// Makes the airport that was read ready for a way to play, see `content/scenarios.json`. For the
    /// schedule of a day `deal` is its date. `begin` or `resume` follow.
    #[func]
    fn deal(&mut self, scenario: GString, deal: i64) {
        let content = self.content.take().expect("call read_content first");
        let dealt = content.dealt(&scenario.to_string(), deal as u64);
        self.content = Some(Arc::new(dealt.expect("there is such a scenario")));
    }

    /// How it was played, for the `Jury` of others.
    #[func]
    fn plan(&self) -> PackedByteArray {
        PackedByteArray::from(self.world().plan())
    }

    /// Scores can be compared as long as this is the same: it is another number when an update has
    /// changed the rules or the content.
    #[func]
    fn edition(&self) -> i64 {
        i64::from(self.content.as_ref().expect("call read_content first").edition())
    }

    /// The airport as a code for others.
    #[func]
    fn share_code(&self) -> GString {
        GString::from(self.world().share().encode().as_str())
    }

    /// Parts of this airport as a code, "" when they are no parts.
    #[func]
    fn blueprint_code(&self, parts: Array<Variant>) -> GString {
        code_of(Shared::blueprint(&self.world().content, parts_of(&parts)))
    }

    /// The same for parts as profiles kept them before version 4.
    #[func]
    fn old_blueprint_code(airport: GString, parts: Array<Variant>) -> GString {
        code_of(Shared::old_blueprint(&airport.to_string(), parts_of(&parts)))
    }

    /// What a code holds: `is`, `airport`, `parts` and more, see `sim::share::Shared`. Its numbers mean
    /// something in the code only. With `problem` alone when it cannot be used.
    #[func]
    fn read_code(code: GString) -> VarDictionary {
        match Shared::decode(&code.to_string()) {
            Ok(shared) => to_dictionary(&shared),
            Err(error) => {
                let mut answer = VarDictionary::new();
                answer.set("problem", error.code());
                answer
            }
        }
    }

    /// Opens the airport of a code as a guest. Returns what is wrong, or "".
    #[func]
    fn visit(&mut self, code: GString, seed: i64) -> GString {
        let content = self.content.clone().expect("call read_content first");
        let world = Shared::decode(&code.to_string())
            .and_then(|shared| World::visit(content, shared, seed as u64));
        match world {
            Ok(world) => {
                self.content = Some(Arc::clone(&world.content));
                self.world = Some(world);
                self.snapshot.cut();
                GString::new()
            }
            Err(error) => GString::from(error.code()),
        }
    }

    /// The parts of a code as they can stand here.
    #[func]
    fn parts_for_here(&self, code: GString) -> Array<Variant> {
        let shared = Shared::decode(&code.to_string());
        let parts = shared.map(|shared| self.world().fit_parts(shared)).unwrap_or_default();
        parts.iter().map(to_variant).collect()
    }

    /// Orders that build the machine of a code of this airport, as much of it as can be paid.
    #[func]
    fn orders_of(&self, code: GString) -> Array<Variant> {
        let shared = Shared::decode(&code.to_string());
        let orders = shared.map(|shared| self.world().orders_of(shared)).unwrap_or_default();
        orders.iter().map(to_variant).collect()
    }
}
