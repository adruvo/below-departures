//! The building around the machine: its land, its power, its works, its stands and halls.

use godot::prelude::*;
use sim::part::PartKind;
use sim::units::TICKS_PER_SECOND;

use crate::SimWorld;

#[godot_api(secondary)]
impl SimWorld {
    /// The fuse of the building: `limit`, 0 where power does not matter, `draw` and `peak` of the day,
    /// `heat` in thousandths of what it takes, `dark` seconds until the light is back.
    #[func]
    fn fuse(&self) -> VarDictionary {
        let world = self.world();
        let limit = world.power_limit().unwrap_or(0);
        vdict! {
            "limit" => i64::from(limit),
            "draw" => i64::from(world.fuse.draw),
            "peak" => i64::from(world.fuse.peak),
            "heat" => i64::from(world.fuse.heat_permille(limit, world.fuse_patience())),
            "dark" => f64::from(world.fuse.dark) / f64::from(TICKS_PER_SECOND),
        }
    }

    /// How many more of a kind may be built, -1 for as many as fit.
    #[func]
    fn left_of(&self, kind: i64) -> i64 {
        let world = self.world();
        let kind = PartKind::ALL[kind as usize];
        let left = |most: u32| i64::from(most.saturating_sub(world.layout.count(kind)));
        world.most(kind).map_or(-1, left)
    }

    /// What the next part of a kind costs here: a machine that came as a building work is paid.
    #[func]
    fn price_of(&self, kind: i64) -> i64 {
        i64::from(self.world().price_of(PartKind::ALL[kind as usize]))
    }

    /// Stamps a work takes besides its price.
    #[func]
    fn stamps_for(&self, id: GString) -> i64 {
        i64::from(self.world().stamps_for(&id.to_string()))
    }

    #[func]
    fn has_work(&self, id: GString) -> bool {
        self.world().has_work(&id.to_string())
    }

    /// The work that was built where `id` could have stood, "" while its site is free.
    #[func]
    fn chosen_instead(&self, id: GString) -> GString {
        self.world().chosen_instead(&id.to_string()).map_or_else(GString::new, |w| (&w.id).into())
    }

    /// Per road through the hall: 1 when it goes below the floor.
    #[func]
    fn covered_tunnels(&self) -> PackedByteArray {
        let world = self.world();
        let tunnels = 0..world.content.airport.tunnels.len() as u8;
        tunnels.map(|tunnel| u8::from(world.is_tunnel_covered(tunnel))).collect()
    }

    /// Per low ceiling: 1 when its pipes are gone.
    #[func]
    fn raised_ceilings(&self) -> PackedByteArray {
        let world = self.world();
        let low = 0..world.content.airport.low.len() as u8;
        low.map(|low| u8::from(world.is_ceiling_raised(low))).collect()
    }

    /// Whether the great contract of this airport was on target once.
    #[func]
    fn has_star(&self) -> bool {
        let world = self.world();
        world.books.has_star(&world.content)
    }

    /// Per stand: 1 when its bridge is there.
    #[func]
    fn built_stands(&self) -> PackedByteArray {
        let world = self.world();
        let stands = 0..world.content.airport.stands.len() as u8;
        stands.map(|stand| u8::from(world.is_stand_built(stand))).collect()
    }

    /// Per check-in hall or hatch: 1 when bags come down there.
    #[func]
    fn built_sources(&self) -> PackedByteArray {
        let world = self.world();
        let sources = 0..world.content.airport.sources.len() as u8;
        sources.map(|source| u8::from(world.is_source_built(source))).collect()
    }

    /// Per cell, the upper floor after the lower one: 0 solid, 1 for sale, 2 usable.
    #[func]
    fn ground(&self) -> PackedByteArray {
        self.world().layout.ground_codes().into()
    }

    /// Per cell: 1 where a heated grate is in the floor.
    #[func]
    fn warm_ground(&self) -> PackedByteArray {
        self.world().layout.warm_codes().into()
    }

    /// Per cell: 1 where the ceiling is too low for tall machines.
    #[func]
    fn low_ground(&self) -> PackedByteArray {
        self.world().layout.low_codes().into()
    }

    /// Per cell of the upper floor: 0 nothing, 1 for sale, 2 usable, 3 a part goes through it.
    #[func]
    fn deck(&self) -> PackedByteArray {
        let layout = &self.world().layout;
        let below = layout.cell_count() / usize::from(layout.floors());
        let mut deck = layout.ground_codes();
        for (_, part) in layout.iter().filter(|(_, part)| part.spec.kind.joins_floors()) {
            for index in part.spec.cells().filter_map(|cell| layout.index(cell)) {
                deck[index] = 3;
            }
        }
        deck[below..].into()
    }

    /// Per cell: 1 where the player may walk and build and nothing stands yet.
    #[func]
    fn free_ground(&self) -> PackedByteArray {
        let layout = &self.world().layout;
        let mut free = layout.ground_codes();
        free.iter_mut().for_each(|code| *code = u8::from(*code == 2));
        for (_, part) in layout.iter() {
            for index in part.spec.cells().filter_map(|cell| layout.index(cell)) {
                free[index] = 0;
            }
        }
        free.into()
    }

    /// Per parcel of land: 1 when it belongs to the player.
    #[func]
    fn owned_parcels(&self) -> PackedByteArray {
        self.world().layout.owned_parcels().iter().map(|owned| u8::from(*owned)).collect()
    }

    /// Smallest rectangle around everything the player built.
    #[func]
    fn machine_area(&self) -> Rect2i {
        let (from, to) = self.world().layout.built_bounds();
        Rect2i::from_position_end(
            Vector2i::new(from.x.into(), from.y.into()),
            Vector2i::new(to.x.into(), to.y.into()),
        )
    }
}
