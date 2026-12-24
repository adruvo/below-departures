# Store pictures and films

Everything on the Steam pages, made by scripts from the running game and from its own models. What each file is
for and by which rule: [docs/store-page.md](../docs/store-page.md).

```
python store/make.py --plates     plates, films and stills first, then every picture and screenshot, about 25 minutes
python store/make.py                 only draw again from what is there, 1 minute
python store/plates.py game          only the films and stills of the game, 10 minutes
python store/trailer.py              trailer, short cut, film of the demo and loops, 10 minutes
```

`tools\film.cmd summer carts` films single takes again. A fresh clone needs the kept nights first (below).

| Variable | Meaning |
|---|---|
| `STORE_WORK` | folder for plates, takes and films, about 10 GB, by default `out/store` |
| `FILM_SAVES` | folder with the nights that are filmed. `KEEP=<folder> cargo run --release --example career` in `native/prover` lets the solver bot build them, see [testing.md](../docs/testing.md) |
| `BLENDER_BIN`, `GODOT_BIN`, `FFMPEG_BIN` | the programs: Blender, Godot 4.7.2, ffmpeg |

Python needs numpy and Pillow. The films are not in git; the pictures are, in `pictures/` and `screenshots/`.

| File | What it does |
|---|---|
| `logotype.py` | draws the name, stroke by stroke, no typeface |
| `paint.py` | crop, light, shadow |
| `scenes/` | Blender scenes from the models of the game: two planes and their bags, the cut ground, the badges |
| `concepts.py` | the five ideas for the capsule |
| `capsule.py` | the chosen one in every shape |
| `achievements.csv` | names and descriptions as Steam wants them; a test compares them with the game |
| `make.py` | writes every picture |
| `../tools/film.gd` | plays and films the takes, with a real pointer where something is built |
| `cuts.py`, `trailer.py` | what is shown when, and the cutting |

## Why this capsule

A capsule has one second, mostly at 231x87 between other games. It has to say: an airport, and a huge machine of
suitcases under it. Five ideas were laid beside the capsules of five neighbours at 231x87, 184x69 and 120x45
(`pictures/concepts.png`; the capsules of other games are not in this repository).

| Idea | What it says in a second | Verdict |
|---|---|---|
| Planes above, their bags below: a mixed belt turns around, and each flight gets a belt of its own | the name of the game, and that it is a machine that sorts; orange bags belong to the orange plane | **chosen** |
| The whole machine from above, diagonal | the hugest of all, but the name covers it and small it is a pattern | second |
| One suitcase falls out of the light | a strong single thing, nothing about a machine | no |
| The ground cut open: planes above, belts below | says the title word for word, but too much for 231 pixels | no |
| A picture of the game | honest, and noise at this size | no |

The first version had straight rows of bags in many colours and looked like shelves. The turn, the diverter in it and
two flights a floor make it a machine; the planes stand in less light than the bags.

Known weak points: the smallest capsule has room for one floor, so it is less colourful than the others, and at
120x45 the planes are only white shapes.

## What was checked in the films

One frame in every second and both sides of every cut were looked at. Loudness by measurement (EBU R128): trailer
-15.9 LUFS with a peak of -1.5 dBTP, short cut -16.1, film of the demo -16.0. Nothing flashes over a large part of
the picture; while the camera flies back over the racks, fine patterns flicker in up to an eighth of it.

All takes were filmed twice: every mark lies on the same frame again, so the cuts stay right.

**Nobody has listened to them.** The mix was made by numbers. The camera of the films is led by a script and
goes nearer and further than a player's; the first suitcase is filmed at 40% of its speed.
