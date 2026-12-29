//! The bot plays the campaign.

mod advice;
mod calendars;
mod confused;
mod contracts;
mod daily;
mod evenings;
mod finds;
mod homecoming;
mod ideas;
mod mender;
mod quiet;

use std::path::Path;
use std::sync::{Arc, LazyLock};

use sim::content::Content;
use sim::content::index::Index;

fn read(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    std::fs::read_to_string(root.join(path)).expect("content files exist")
}

fn content(airport: &str) -> Arc<Content> {
    Arc::new(Content::read(airport, read).expect("content is valid"))
}

/// Every airport of the career, in the order of `content/index.json`.
fn airports() -> impl Iterator<Item = &'static str> {
    static ALL: LazyLock<Vec<String>> = LazyLock::new(|| {
        let index = Index::read(&read("index.json")).expect("the index is valid");
        index.airports.into_iter().map(|airport| airport.id).collect()
    });
    ALL.iter().map(String::as_str)
}
