//! What a day was, as two numbers. The first takes in everything that decides something: every
//! bag that moved, money, contracts, tomorrow. The second takes in what the game says about it:
//! why bags were lost and what could be better. Names go in and never the numbers of a list or the
//! form of a save, so that both can change and the days stay the same.

use serde::Serialize;
use sim::Event;
use sim::content::Content;
use sim::event::Loss;
use sim::flight::Arrival;
use sim::grid::Cell;
use sim::world::World;

/// FNV-1a, 64 bits. It goes on over the whole run: a day that ends alike by chance changes what
/// comes after it.
#[derive(Clone, Copy)]
struct Sum(u64);

impl Sum {
    fn byte(&mut self, byte: u8) {
        self.0 = (self.0 ^ u64::from(byte)).wrapping_mul(0x0000_0100_0000_01b3);
    }

    fn number(&mut self, number: impl Into<i64>) {
        number.into().to_le_bytes().into_iter().for_each(|byte| self.byte(byte));
    }

    fn word(&mut self, word: &str) {
        word.bytes().for_each(|byte| self.byte(byte));
        self.byte(0xff);
    }

    fn cell(&mut self, cell: Cell) {
        self.number(cell.x);
        self.number(cell.y);
    }
}

pub struct Digest {
    outcome: Sum,
    words: Sum,
}

impl Default for Digest {
    fn default() -> Self {
        let start = Sum(0xcbf2_9ce4_8422_2325);
        Self { outcome: start, words: start }
    }
}

/// The word a value has in a file.
fn name(value: &impl Serialize) -> String {
    let value = serde_json::to_value(value).expect("it is plain data");
    value.as_str().map_or_else(|| value.to_string(), str::to_owned)
}

fn flight(content: &Content, id: u8) -> &str {
    &content.airport.flights[usize::from(id)].code
}

/// Halls and gates are known by the field they are on.
fn stand(content: &Content, id: u8) -> Cell {
    content.airport.stands[usize::from(id)].cell
}

impl Digest {
    /// Takes in what happened in the tick that is just over.
    pub fn watch(&mut self, world: &mut World, tick: u32) {
        let content = &world.content.clone();
        for event in world.drain_events() {
            self.event(content, tick, &event);
        }
        for motion in world.drain_motions() {
            self.outcome.number(tick);
            self.outcome.cell(motion.cell);
            self.outcome.number(motion.what as u8);
        }
    }

    fn event(&mut self, content: &Content, tick: u32, event: &Event) {
        let sum = &mut self.outcome;
        let mut at = |what: &str, cell: Cell| {
            sum.number(tick);
            sum.word(what);
            sum.cell(cell);
        };
        match event {
            Event::FuseBlown { cell } => at("fuse", *cell),
            Event::PowerBack => at("power", Cell::default()),
            Event::Delivered { flight: id, bag, serial, cell, ticks } => {
                at(flight(content, *id), *cell);
                at(&name(bag), *cell);
                sum.number(*serial);
                sum.number(*ticks);
            }
            Event::Lost { flight: id, reason, cell, why } => {
                at(flight(content, *id), *cell);
                at(&name(reason), *cell);
                self.words.word(&name(&why.cause));
                self.words.cell(why.place);
            }
            Event::Harmed { flight: id, reason, cell } => {
                at(flight(content, *id), *cell);
                at(&name(reason), *cell);
            }
            Event::SpecialBag { bag, cell } => at(&name(bag), *cell),
            Event::Incident { incident, stage, cell, .. } => {
                at(incident, *cell);
                at(&name(stage), *cell);
            }
            Event::Marked { flight: id, end, cell } => {
                at(flight(content, *id), *cell);
                at(&name(end), *cell);
            }
            // The hour of a plane shows in its bags, the rest in the books.
            Event::GateCalled { flight: id, stand: gate } => {
                at(flight(content, *id), stand(content, *gate));
            }
            Event::Rings { incident } => at(incident, Cell::default()),
            Event::Answered { incident, choice } => {
                at(incident, Cell::default());
                at(choice, Cell::default());
            }
            Event::Opened { .. }
            | Event::PlaneArrived { .. }
            | Event::ChuteOpened { .. }
            | Event::ChuteClosed { .. }
            | Event::PlaneLeft { .. }
            | Event::DayStarted { .. }
            | Event::DayEnded { .. }
            | Event::ContractSigned { .. }
            | Event::GoalReached { .. } => {}
        }
    }

    /// Takes in the evening: the books, the machine and the board of tomorrow.
    pub fn close(&mut self, world: &World) {
        let (content, books) = (&world.content, &world.books);
        let sum = &mut self.outcome;
        for number in [books.day, books.money, books.stamps, books.owed, books.endless.growth] {
            sum.number(number);
        }
        for number in [books.endless.record, books.carried, u32::from(books.finished)] {
            sum.number(number);
        }
        for signed in &books.signed {
            sum.word(&signed.contract);
            sum.number(signed.met);
            sum.number(signed.stamped);
            sum.number(signed.missed);
        }
        let works = books.works.iter().chain(&books.offers).chain(&books.stamped_before);
        works.for_each(|word| sum.word(word));
        books.parts.iter().for_each(|kind| sum.word(&name(kind)));
        books.medals.iter().for_each(|medal| sum.number(*medal));
        for id in world.layout.sorted_ids() {
            let spec = &world.layout.part(id).spec;
            sum.word(&name(&spec.kind));
            sum.cell(spec.cell);
            sum.number(spec.dir as u8);
        }
        self.report(world);
        self.board(content, world);
    }

    fn report(&mut self, world: &World) {
        let report = world.report().expect("the day is over");
        let sum = &mut self.outcome;
        let numbers = [
            report.planned,
            report.delivered,
            report.income,
            report.fines,
            report.rewards,
            report.on_time,
            report.compact,
            report.energy,
        ];
        numbers.into_iter().for_each(|number| sum.number(number));
        for (reason, bags) in &report.losses {
            sum.word(&name(reason));
            sum.number(*bags);
        }
        for line in &report.flights {
            sum.word(flight(&world.content, line.flight));
            sum.number(line.planned);
            sum.number(line.loaded);
            sum.number(line.seconds);
        }
        for line in &report.contracts {
            sum.word(&line.contract);
            sum.number(line.percent);
            sum.number(line.stamps);
        }
        if let Some((cell, seconds)) = report.slowest {
            sum.cell(cell);
            sum.number(seconds);
        }
        for damage in &report.damages {
            self.words.word(&name(&damage.why.cause));
            self.words.cell(damage.why.place);
            self.words.number(damage.bags);
        }
        self.words.number(report.tip.is_some());
    }

    fn board(&mut self, content: &Content, world: &World) {
        let sum = &mut self.outcome;
        for (id, line) in world.flights.active() {
            sum.word(flight(content, id));
            sum.cell(stand(content, line.stand));
            sum.number(line.open);
            sum.number(line.close);
            sum.number(line.announced);
            for Arrival { tick, kind, priority, flagged, team, marked, source } in &line.arrivals {
                sum.number(*tick);
                sum.word(&name(kind));
                sum.number(
                    u8::from(*priority)
                        | u8::from(*flagged) << 1
                        | u8::from(*team) << 2
                        | u8::from(*marked) << 3,
                );
                sum.cell(content.airport.sources[usize::from(*source)].cell);
            }
        }
    }

    /// The day in one line: both numbers, and enough to see what kind of day it was.
    pub fn line(&self, name: &str, world: &World) -> String {
        let report = world.report().expect("the day is over");
        let lost = |loss: Loss| report.losses.get(&loss).copied().unwrap_or(0);
        format!(
            "{name} day {:02} outcome {:016x} words {:016x} bags {}/{} late {} money {}",
            report.day,
            self.outcome.0,
            self.words.0,
            report.delivered,
            report.planned,
            lost(Loss::Late),
            world.books.money,
        )
    }
}
