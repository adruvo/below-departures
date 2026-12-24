//! Puts saves on the disk beside the game. The picture only waits for a copy of the airport; what
//! takes long, the text and the disk, is done in a thread of its own, one file after the other.
//!
//! A file is never half written: the new text goes beside it, is read back, and only then takes its
//! place. The text before it stays as `.bak`.

use std::ffi::OsString;
use std::fs::{self, File};
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::thread::{self, JoinHandle};

use godot::prelude::*;
use sim::save::Save;

use crate::SimWorld;

enum Content {
    Text(String),
    World(Box<Save>),
}

struct Order {
    paths: Vec<PathBuf>,
    content: Content,
}

/// Takes orders from the game and calls back what went wrong with each, "" when nothing did.
#[derive(GodotClass)]
#[class(init, base = RefCounted)]
struct Scribe {
    desk: Option<Desk>,
    /// Orders that are not on the disk yet.
    open: usize,
    problems: Vec<String>,
}

struct Desk {
    /// Empty once nothing more comes.
    orders: Option<Sender<Order>>,
    answers: Receiver<Result<(), String>>,
    writer: Option<JoinHandle<()>>,
}

impl Desk {
    fn new() -> Self {
        let (orders, inbox) = channel::<Order>();
        let (tell, answers) = channel();
        let writer = thread::spawn(move || {
            for order in inbox {
                // The game listens as long as there is a desk.
                let _ = tell.send(carry_out(order));
            }
        });
        Self { orders: Some(orders), answers, writer: Some(writer) }
    }
}

impl Drop for Desk {
    /// The program may end right after this: what was ordered is written first.
    fn drop(&mut self) {
        self.orders = None;
        if let Some(writer) = self.writer.take() {
            let _ = writer.join();
        }
    }
}

impl Scribe {
    fn order(&mut self, paths: Vec<PathBuf>, content: Content) {
        let desk = self.desk.get_or_insert_with(Desk::new);
        let is_taken = desk
            .orders
            .as_ref()
            .is_some_and(|orders| orders.send(Order { paths, content }).is_ok());
        if is_taken {
            self.open += 1;
        } else {
            self.problems.push("nobody is there to write".into());
        }
    }

    fn note(&mut self, answer: Result<(), String>) {
        self.open -= 1;
        self.problems.extend(answer.err());
    }
}

#[godot_api]
impl Scribe {
    /// Writes a text to a path of the system.
    #[func]
    fn write(&mut self, path: GString, text: GString) {
        self.order(vec![path.to_string().into()], Content::Text(text.to_string()));
    }

    /// Writes the airport as it is now to each of the paths. One that has broken down is no save.
    #[func]
    fn write_world(&mut self, paths: PackedStringArray, sim: Gd<SimWorld>) {
        let sim = sim.bind();
        if sim.failure.is_some() {
            return;
        }
        let paths = paths.as_slice().iter().map(|path| path.to_string().into()).collect();
        self.order(paths, Content::World(Box::new(sim.world().save())));
    }

    /// Whether everything is on the disk. Never waits.
    #[func]
    fn is_done(&mut self) -> bool {
        while let Some(answer) = self.desk.as_ref().and_then(|desk| desk.answers.try_recv().ok()) {
            self.note(answer);
        }
        self.open == 0
    }

    /// Waits until everything is on the disk.
    #[func]
    fn finish(&mut self) {
        while self.open > 0 {
            match self.desk.as_ref().map(|desk| desk.answers.recv()) {
                Some(Ok(answer)) => self.note(answer),
                _ => {
                    self.open = 0;
                    self.problems.push("the writer has given up".into());
                }
            }
        }
    }

    /// What went wrong since the last question.
    #[func]
    fn problems(&mut self) -> PackedStringArray {
        std::mem::take(&mut self.problems).iter().map(GString::from).collect()
    }
}

fn carry_out(order: Order) -> Result<(), String> {
    let text = match order.content {
        Content::Text(text) => text,
        Content::World(save) => serde_json::to_string(&save).map_err(|error| error.to_string())?,
    };
    for path in &order.paths {
        replace(path, text.as_bytes()).map_err(|error| format!("{}: {error}", path.display()))?;
    }
    Ok(())
}

fn beside(path: &Path, ending: &str) -> PathBuf {
    let mut name = OsString::from(path);
    name.push(ending);
    name.into()
}

fn replace(path: &Path, bytes: &[u8]) -> io::Result<()> {
    if let Some(folder) = path.parent() {
        fs::create_dir_all(folder)?;
    }
    let (fresh, before) = (beside(path, ".tmp"), beside(path, ".bak"));
    let written = put_down(&fresh, bytes);
    if written.is_err() {
        // Nothing to save here: the file before it still stands.
        let _ = fs::remove_file(&fresh);
        return written;
    }
    if path.exists() {
        fs::rename(path, &before)?;
    }
    fs::rename(&fresh, path).inspect_err(|_| {
        // The player never ends up without a save.
        let _ = fs::copy(&before, path);
    })
}

/// Only a text that comes back as it was is on the disk.
fn put_down(path: &Path, bytes: &[u8]) -> io::Result<()> {
    let mut file = File::create(path)?;
    file.write_all(bytes)?;
    file.sync_all()?;
    drop(file);
    if fs::read(path)? == bytes { Ok(()) } else { Err(io::Error::other("it reads back otherwise")) }
}
