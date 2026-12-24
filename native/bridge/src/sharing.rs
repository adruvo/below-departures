//! Codes players send each other, and the schedule of the day.

use std::sync::Arc;

use godot::prelude::*;
use sim::daily;
use sim::part::PartSpec;
use sim::share::Shared;
use sim::world::World;

use crate::SimWorld;
use crate::convert::{from_variant, to_dictionary, to_variant};

/// Rows of parts as GDScript keeps them. A save that was changed by hand holds none.
fn parts_of(parts: &Array<Variant>) -> Vec<PartSpec> {
    from_variant(&parts.to_variant()).unwrap_or_default()
}

#[godot_api(secondary)]
impl SimWorld {
    /// The airport that is played on a date, out of `airports`.
    #[func]
    fn daily_airport(date: i64, airports: PackedStringArray) -> GString {
        let ids: Vec<String> = airports.as_slice().iter().map(GString::to_string).collect();
        daily::airport_of(date as u32, &ids).map(GString::from).unwrap_or_default()
    }

    /// Turns the content that was read into the schedule of a date. `begin` or `resume` follow.
    #[func]
    fn plan_daily(&mut self, date: i64) {
        let content = self.content.take().expect("call read_content first");
        self.content = Some(Arc::new(daily::schedule(&content, date as u32)));
    }

    /// How this day was played, for the `Jury` of others.
    #[func]
    fn plan_of_day(&self) -> PackedByteArray {
        PackedByteArray::from(self.world().plan_of_day())
    }

    /// Contracts that have to be on target on one day.
    #[func]
    fn goal(&self) -> i64 {
        i64::from(self.world().content.airport.goal)
    }

    /// The airport as a code for others.
    #[func]
    fn share_code(&self) -> GString {
        GString::from(self.world().share().encode().as_str())
    }

    /// Some parts as a code, "" when they are no parts.
    #[func]
    fn blueprint_code(airport: GString, parts: Array<Variant>) -> GString {
        let parts = parts_of(&parts);
        if parts.is_empty() {
            return GString::new();
        }
        let shared = Shared::Blueprint { airport: airport.to_string(), parts };
        GString::from(shared.encode().as_str())
    }

    /// What a code holds: `is`, `airport`, `parts` and more, see `sim::share::Shared`. With
    /// `problem` alone when it cannot be used.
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
                self.world = Some(world);
                self.snapshot.cut();
                GString::new()
            }
            Err(error) => GString::from(error.code()),
        }
    }

    /// The longest start of a list of parts that can stand here and be paid.
    #[func]
    fn affordable(&self, parts: Array<Variant>) -> Array<Variant> {
        self.world().affordable(parts_of(&parts)).iter().map(to_variant).collect()
    }

    /// Parts copied at some airport as they can stand here.
    #[func]
    fn fit_parts(&self, airport: GString, parts: Array<Variant>) -> Array<Variant> {
        let parts = self.world().fit_parts(&airport.to_string(), parts_of(&parts));
        parts.iter().map(to_variant).collect()
    }
}
