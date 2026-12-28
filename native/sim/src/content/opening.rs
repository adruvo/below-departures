//! A hole in the wall: where bags come in, and where they go out.

use serde::{Deserialize, Serialize};

use crate::grid::{Cell, Dir};

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Opening {
    pub id: String,
    pub cell: Cell,
    pub dir: Dir,
    /// Bags come in from the apron, from planes that have just landed.
    #[serde(default)]
    pub hatch: bool,
    /// Families wait here for those who come home. The door is their patience.
    #[serde(default)]
    pub reclaim: bool,
}
