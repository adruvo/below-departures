//! What a view needs to draw an airport, worked out from a [`sim::World`] that nobody changes here.
//!
//! The rules measure in whole units and know no float. Everything in here is floats, and nothing in here
//! decides anything: a mistake looks wrong and plays right.
//!
//! - [`snapshot`]: bags, trays, carts and belts after a tick
//! - [`models`]: which model stands where
//! - [`geometry`]: the lanes of the rules as points in space
//! - [`batch`]: rows of numbers for one MultiMesh

pub mod batch;
pub mod geometry;
pub mod models;
pub mod snapshot;
