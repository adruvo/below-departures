# Below Departures - art bible

This document describes the look and sound the game has today, read from the code, the content
files, the build scripts in `art/` and the autoplay screenshots in `out/autoplay`. Where the game and
the intent in [gdd.md](gdd.md) disagree, the disagreement is listed in "Open gaps" at the end instead
of being smoothed over. The file named next to a value is the place to change it, and whoever changes
the look changes this page in the same commit.

## Purpose and mood

A warm, toy-like diorama of an airport cut open: bright terminal and apron on top, the baggage
machine below in amber work light, thousands of small suitcases as the only strong colour.
Calm and readable first, busy second: the player should be able to watch it like an aquarium and
still see at once which bag is in trouble.

## Palette

Colours are sRGB hex unless marked "linear". Shader constants are linear values; their sRGB
equivalent is given so they can be compared with the rest.

### UI (src/ui/theme/palette.gd)

| Name | Hex | Where |
| --- | --- | --- |
| BACKGROUND_DEEP | 0b0c0f | board panels (93% alpha), menu gradient, flap divider line, label outlines |
| BACKGROUND | 121418 | screen backgrounds |
| SURFACE | 17191e | dialog panels, disabled buttons, flap cells |
| SURFACE_RAISED | 24272e | buttons, rows (55% alpha), keycaps, toasts, board border |
| OUTLINE_BRIGHT | 6b7280 | hover border, keycap border, scroll grabber |
| TEXT | f6f5f0 | all body text |
| TEXT_DIM | a8adb8 | secondary text, column heads, gone flights |
| ACCENT | ffc72c | yours to press, choose or buy: primary buttons, focus ring, the chosen thing, tip card, ground prices. Nothing else is yellow |
| ACCENT_TEXT | 17140a | ink on yellow |
| ALARM | ff3322 | too late or stuck: bags that miss their plane, jams, closing status |
| SUSPECT | e23bd2 | a bag that the scanner stopped |
| positive() | 5fd38d, colour-safe 4cc9f0 | boarding status, checks |
| negative() | ff6b6b, colour-safe f77f00 | lost counts, failures |

Boot splash and clear colour: 0e0f12 (`project.godot`). Main menu shade: 0b0c0f at 78% to 50% to
0% alpha from left to right (`src/game/menu/main_menu.gd`).

### Flights (content/airports/*.json, src/airport/flight_colors.gd)

Bags are the only saturated thing in the hall. Every flight has a colour of its own with a chroma of
at least 0.135 (OKLab), so white, grey and beige never stand for a flight, and none is the yellow of a
choice. `test/unit/content_test.gd` checks every pair of flights that is below at the same time: they
never share a symbol, and their colours differ by more than 0.05 in OKLab. With the colour-safe palette
the same distance holds for simulated protanopia, deuteranopia and tritanopia as well
(`test/fixtures/color_sight.gd`); without it a colour-blind player tells some pairs apart by symbol and
code only. No flight comes near a signal colour. Colours come back only when their first flight has left.

Colour-safe set (`FlightColors.SAFE`, handed out in check-in order): 30 colours, Okabe and Ito
without their yellow first, then tones found by search that stay apart in all four kinds of sight.
Ink on a flight plate is ACCENT_TEXT when the colour's luminance is above 0.45, else TEXT
(`FlightColors.ink_on`).

An unread bag carries a grey tag with a question mark and a pale strap, a pattern that no flight has.
The reader replaces it with the flight colour and the symbol.

### Bags (art/blender/bags.py, src/game/view/shaders/bag.gdshaderinc)

The body is the coat its owner bought, one of eight dull ones (linear in the shader): near black,
slate, dark brown, grey, olive, sand, taupe, dark green. None reaches the chroma of a flight. Fixed
paints from the scripts (`bag_paints.gdshaderinc`) are muted the same way: card, tape, goose feathers,
beak, steel.

States on a bag. Every signal colour has one meaning:

| State | Look |
| --- | --- |
| cannot reach its gate any more | the whole bag glows ALARM red and pulses; strap and tag keep the flight |
| held (suspicious) | glows SUSPECT magenta, two tapes in black and white around it |
| trouble (a bag that rattles) | pale blink, shakes a little |
| priority | black and white chequered rim around the tag |
| late overlay | ALARM red, bag 35% larger |
| hurry overlay | warm white, bag 35% larger |

The flow is the brightest thing in every picture. The global `overview` runs from 0 (camera nearer than
24 fields) to 1 (62 and more, `AirportView`). With it bags grow a little wider and higher, the lids shine
in the color of their flight, and floor, machines and furniture keep 60% of their light.
What is white among them (rails, frames, lines on the floor) keeps only 60% of that: from afar white belongs to signs
and to the tags on bags. Near by, a patch of sun makes steel brighter only up to half of a white tag (`MODEST`).

Red belongs to the bag that will really miss its plane: the simulation compares the way to the gate on
the quickest belt with the time left (`FLAG_LATE` in `native/sim/src/snapshot.rs`). Its neighbours on the same
flight that still make it stay calm.

### Belts and machines (art/blender/kit.py, art/blender/machines.py, surface.gdshaderinc)

Machines are graphite, steel, white and black, never a colour. What a machine does is told by its form:

| Part | How it is told |
| --- | --- |
| normal, fast, express belt | one, two, three chevrons on the side rail and on the rubber; the faster, the paler are both |
| reader | white arch with a scan slit |
| diverter, exit | white posts and an arm |
| splitter | white disc with arrows |
| hold bar | a pole across the belt, white with dark rings, that stands up when it is open; its tie is broken white paint on the floor |
| foil wrapper | a white hoop over the belt, a roll of foil on an arm that swings around the bag, an amber lamp; a bag in foil is pale, with slanted turns |
| rack | steel lattice |
| scanner | long white housing with a screen |
| lost and found, second look | white room with a sign and people |
| lamps | white; green 57ffb0 only on screens and gate slots |
| hazard stripes | dull d9a92a-like yellow on black, only where a thing ends or moves |

### Jams

A jam is a place where a queue begins: at least five bags whose first has stood for four seconds,
racks and stores excluded (`native/sim/src/jam.rs`). Its belts turn red along the edges, stronger the
longer it stands (full after ten seconds), and a pin with the number of bags behind it stands over the
head of the queue (`jam_view.gd`, `pin.gdshader`). Pins that would touch are one with the sum. Only the
longest queue has a red one, the others are smaller and dark with a red rim: one alarm at a time. A pin
grows for 140 ms and then stands still; a click on it opens the part below.

### Build tools (src/game/build/build_view.gd, ghost_view.gd)

Pointer ffc72b at 90%, erase ff5245, copy 54d6ff; ghost fits 53d6ff, ghost refused ff5147.

### Overlays (overlay.gdshaderinc, src/ui/shell/overlay_legend.gd)

Everything else turns near black (luminance x 0.13 over 0.01) at 94%. Heat ramp: 306fad cold,
30c4bc, ffc430, ff3f27 hot; the legend uses the same four stops (2f6fb0, 2fc4bb, ffc02f, ff3f24).
Late ff3f24, hurry warm white.

### Airports (content/looks/*.json)

| Airport | Floor low / high | Bare floor | Gloss | Sun noon / low | Pit lamps, pool night / noon | Roof, shade / window |
| --- | --- | --- | --- | --- | --- | --- |
| puddleton | 78736b / a79e8e | 534e4a / 746d66 | 0.7 | fffbf3 / ffcf9e | ffc27a, 2.4 / 2.2 | sheds, 0.58 / 1.6 |
| alpine_halt | 565c64 / 7a7f84 | 6b5240 / 8e6f55 | 0.35 | eaf3ff / ffc7a6 | ffd39c, 2.2 / 2.0 | dormers, 0.7 / 2.6 |
| costa_mirage | b9a27f / dcc7a0 | a58f6c / c5ae87 | 0.6 | fff3dc / ffcb9a | ffdcac, 2.1 / 1.6 | blinds, 0.84 / 0.98 |
| old_harbour | 4a4b50 / 6c6a69 | 4b4038 / 6c5a4d | 0.95 | eef0ee / ffbe8a | ffcf96, 2.3 / 2.2 | portholes, 0.78 / 2.3 |
| fogmoor | 69695f / 97947f | 4f4130 / 6f6046 | 0.95 | f3f1e6 / ffa92e | ffd29a, 2.2 / 2.4 | nave, 0.64 / 1.6 |
| dune_gate | 6e675d / 9b9182 | a58b60 / c2a878 | 0.75 | fff6e4 / ffa566 | ffd6a0, 2.3 / 1.5 | lattice, 0.5 / 1.5 |
| aurora_north | 6f7d87 / 9aa8b0 | 9fb4c4 / dbe7ef | 0.55 | ffd093 / ff8f4a | ffdcb4, 2.1 / 1.7 | low_sun, 0.56 / 2.7 |
| meridian | 4a505c / 686d79 | 5c5852 / 7d776e | 0.9 | fffaf0 / ffc58f | ffe6c6, 2.0 / 1.2 | arches, 0.5 / 2.0 |

Land, table, sky and scenery are in the same files. The floor is low in chroma everywhere: warm or
cold, never coloured, so that bags stand out on it.

### Warnings

Warning icon (`assets/icons/warning.svg`): dark triangle on a pale plate. Smoke over a failing motor:
4c4c54 soft puffs. Trouble words on the board are plain text beside the icon. What needs a hurry is
ALARM red, what went wrong in the books is `negative()`.

## Colour-blind safety of bags and tags

What carries a flight, by distance (`BagView.REACH`: close under 30, mid under 58, far beyond;
24 and 50 when more than 2,500 bags are shown):

- close and mid models: coloured strap plus a tag with the flight symbol in black or white ink
  (luminance above 0.17 gets black ink);
- far models: a flight-coloured lid with the symbol of the flight over all of it;
- over every gate: a lit board with colour, symbol, two-letter code and a bar for what is on board
  (`gate_board_view.gd`), pale until the gate opens;
- rule signs over diverters: plates in the flight colour with symbol and code (`rule_sign.gd`);
- the departures board in the terminal and the one on the screen: plate with colour, symbol and code.

30 symbols for flights exist (`art/symbols/01_circle.svg` to `30_*.svg`, plus `31_question.svg` for
lost and found), packed into an 8 x 4 atlas `assets/textures/symbols.png` (1024 x 512) by
`tools/build_symbols.cmd`.

Colour-safe mode (`Settings > Colour-safe palette`, off by default) swaps flight colours to the
SAFE set and turns positive/negative into blue/orange. Signals do not need it: late glows and pulses,
held bags wear a tape in black and white, unread ones a grey tag with a question mark, priority is a
chequered rim, a jam has a plate with a picture.

## Shape language

- World: chunky, bevelled boxes and tubes (`kit.box` bevel 0.015 by default, bags 0.06 to 0.085
  with 3 to 4 segments), a toy scale with oversized wheels, rubber corner caps and handles. Bags
  are a little wider than the belt and each kind has its own silhouette: upright ribbed cabin case,
  big trolley with four corner balls, sagging duffel, card box with tape, cello-shaped instrument,
  pram, long skis, pet crate with a goose head, sealed pouch, soaked box.
- Machines read by their outline and by white parts on dark steel, see the table above. Hazard stripes
  mark ends and caps.
- The guests of the last evening have models of their own (`art/blender/friends.py`, `assets/models/friends.glb`): one thing each that one knows them by from
  above, a tuba, a hat as wide as a table, a giraffe. The nameless are the people of the halls, two of their poses are only for here: kneeling and lying on the glass.
- People are small round figures (`person()` in `art/blender/machines.py`), the crew with vests and helmets; they
  never matter to the rules. Legs with a knee, arms, head and case are numbered (`LIMBS` in `kit.py`), and
  `people.gdshaderinc` moves them: a foot on the ground never slides, cases roll behind, heads turn to the board now
  and then. What somebody holds is a model of its own in the place of the hands (`art/blender/people.py`).
- Pictograms: filled white silhouettes on a 100 x 100 grid, no strokes, rounded, one idea each
  (circle, triangle, square, diamond, star, plus, crescent, heart, drop, bolt, leaf, anchor, crown,
  umbrella, sun, fish, key, bell, cup, flag, wave, mountain, goose, snowflake).
- UI icons (`assets/icons/*.svg`): simple white line icons, round caps, one weight.
- UI: rectangles with small radii (buttons 6, rows and toasts 8, dialogs 12), 2 px borders, soft
  drop shadows, pill sliders and switches drawn in code (`theme_icons.gd`).

## Lighting and post-processing

Owned by `src/game/view/day_light.gd`; one `WorldEnvironment` built in code, no `.tres`.

- Renderer Forward+, `project.godot`: MSAA 3D default 4x, directional shadow atlas 4096, soft shadow
  filter quality 3, ambient occlusion quality 2.
- Tone mapping AgX, exposure 1.12. Adjustments on: contrast 1.06, saturation 1.2, and a split
  tone (`SPLIT_TONE`): shadows a little cool, lights a little warm.
- Glow on: intensity 0.55, bloom 0.04, HDR threshold 1.1.
- Sky: shader `sky.gdshader`, radiance 128, ambient light from the sky. Below the horizon the sky
  draws a flat "table" (table_day by day, linear 0.012, 0.016, 0.03 at night) the model stands on.
- Sun: `DirectionalLight3D`, shadows on, two splits at 0.5, bias 0.03, normal bias 1.2. Rises 5.6 h,
  sets 20.3 h; pitch 24 to 58 degrees with the sun's height, yaw 100 to -25 degrees, always over
  the open side of the pit so walls never shade the machine. Colour blends low to noon from the
  look, moon 809eff at night. Energy 0.2 at night up to the look's strength (Puddleton 1.5, Alpine
  1.3, Costa 1.75, Harbour 1.05), minus 45% in thick fog. Ambient energy 0.4 at night up to the
  look's shade (0.6 to 0.78).
- The hall lies below (`roof_light.gd`, `roof_light.gdshaderinc`, group `roof` of a look): by day floor,
  machines and furniture get `dim` times the light, in the colour `shade`, and `sun` more in the colour
  `window` where the sun falls through a roof that is never drawn. The windows of a roof are one picture that
  repeats (`art/light/roofs.py` -> `assets/textures/roofs`), another one for every airport, so that each can
  be told by the light on its floor alone. With `lamps` the lamps go down by day. The light wanders with the
  sun, it fades out from 2.4 up to the eaves at 4.6, and yards in the open have none of it. At night
  only half of the sky reaches the floor, a little blue (`NIGHT`).
- The light on the floor has to be the figure, not the shade between: about a third of the floor in the sun, shapes of 5
  fields and more that stand apart. Two do otherwise: Costa Mirage is the sunniest hall of all, 85% of its cream tiles
  lie in the sun, with a few beams and one blind between; Old Harbour has a dark floor with a row of small slanted
  portholes. Whoever knows the airports should tell them by the light alone: bands Puddleton,
  small pairs Alpine, open sun with beams Costa, a row of portholes Harbour, one wide band Fogmoor, stars Dune, long slanting panes
  Aurora, great arches Meridian.
- Bags are never darker than they would be in the open: they keep all of the lamps and get `bags` times the
  light, never less than 1 (`roof_light_test.gd`). `tools/bag_light.py` measures it on the bags of a picture.
  Darker floors are a means to let bags stand out, not a style: sunny airports reach it with pale stone, cool
  shade and patches of sun, not with brown.
- Floors get darker under and beside what stands on them (`contact`), from a map with one texel a field.
- Shadow distance: twice the camera distance, in steps of 20, capped by quality at 80, 120, 160.
- SSAO: radius 0.7, intensity 2.6, light affect 0.15; on for Medium and High while the camera is
  nearer than 200 tiles.
- No SSR. It took 0.65 ms of the card at 2560x1440 and changed the picture by one step of 255 on average, in the
  dense hall and at night from 14 tiles away (2026-12-24). Puddles and wet ground draw their own mirror of sky and lamps.
- Fog: exponential, density 0, used only as height fog: height 3.4 (apron level 5.0 minus 1.6),
  height density -0.022 times the fog share, fades in and out at 0.5 per second, sky affect 1.0, light
  colour 333d57 at night to a8b5c2 by day. Fog lies upstairs, the pit stays clear. It takes less than a
  tenth of the colour of a plane: the apron is what the player sees in the upper third of every picture.
- Pit lamps (`lamp_view.gd`, `pit_light.gdshaderinc`, decision 10): not engine lights. A lamp every
  8 tiles at height 3.5 on a short cord, a light cone 3.1 wide, pool and fill strengths per airport
  (night, noon), lamps over unbought land at 12%. Fittings show at dusk and at night, and only while the
  camera is 40 to 56 away: nearer they hide the bags, from afar and by day they are pale spots over them.
- Night in the hall is for building, so it has to be cosy: below every lamp a warm island (`NIGHT_POOL`, narrower
  than by day), between them half of the light and that a little blue (`NIGHT_FILL`). One or two islands of furniture
  that a look calls `cosy` have a pool of their own (`nook_light.gd`), and the crew has its coffee beside them. All
  of this leaves out the bags: they keep the whole light of the lamps (`pit_shine`) and half as much moon again.
- Apron masts: real `SpotLight3D` per stand, ffedcc, range 17, angle 40, energy 12 at night, off by day.
- Emissive: lamp material colour x (1.6 + 7 x flash) with a flash that decays at 5 per second when a
  machine acts; windows ffd499-ish x 1.5 at night; screens with scan lines.

## Materials

All models share three materials: bags (`bag.gdshader`), machines (`machine.gdshader`), trays and
props; the material kind is a number in UV2 y (`MAT` in `art/blender/kit.py`, `surface_of` in
`surface.gdshaderinc`). Two-floor airports use `_two_floors` variants that veil the other floor.

| Kind | Roughness, metallic, specular | Detail |
| --- | --- | --- |
| paint | 0.42 to 0.62, 0, 0.5 | two-octave cloud noise in albedo |
| metal | 0.28 to 0.5, 0.92 | brushed streaks (6 x 90 noise) when near |
| rubber, strap | 0.82, spec 0.3 | |
| belt | 0.68 | ribs every 0.1 tile, pale chevron each tile, moves with `belt_travel` |
| cloth | 0.9, spec 0.2 | fine weave noise when near |
| shell (hard cases) | 0.26 to 0.44 | glossy |
| glass | 0.05 | |
| window | 0.08, metallic 0.4 | warm emission at night |
| brick | 0.88 | running bond with mortar when near |
| wood | 0.62 to 0.77 | grain along the long side, rings |
| hazard | default | 45-degree yellow-black stripes |
| lamp, screen, symbol, arm, car | | emissive, scan lines, atlas lookup, animated hinge, lift car |

"Near" means the screen-space grain is under 0.12 per pixel; farther away every surface becomes
flat colour on purpose: grain that is finer than a pixel only flickers. Bricks and planks are large
enough and fade later. Floors (`floor_pattern.gdshaderinc`, pattern 0 to 3 per airport), apron
(`apron.gdshader`), pit floor (`pit_floor.gdshader`) and ground are separate shaders fed by the look.

## VFX

- Fog: a day of fog is told by the country and by the ground, never by a veil over the planes. The land
  or the sea around the airport goes under in banks (`fog_share` in `surround.gdshader`), three thin sheets
  creep round the wheels up to 0.8 over the concrete (`fog` in `WeatherView.DRIFTS`), and the height fog
  of `DayLight` is only a breath. Planes, their colours and the vehicles stay clear at 62 and 95 fields.
- Weather (`weather_view.gd`): snow (0.14 flakes, 2.6 per field, 1.25 speed) at Alpine Halt, rain
  (0.018 x 0.62 streaks, bfd6e6 at 34%, speed 15) at Old Harbour City, only over the apron; speed
  follows the game pace up to 2x and stops when paused.
- Dust: up to 400 specks (0.035) in the pit air, 14 s life, visible in the lamp cones at night.
- Smoke: a failing motor emits 60 soft grey puffs (1.5 size, 3.6 s, rising and drifting) plus a
  billboard warning icon (1.1) that ignores depth (`trouble_view.gd`).
- Trouble of the day: gate change sign at the gate with "CODE > gate", pickets in front of the
  desks for a strike, football team in the crowd.
- Mishaps (`mishap_view.gd`): white 3D words with dark outline rise 0.9 and fade over 3 s where a
  bag was harmed or lost; at most 12 at once, one per cell.
- Jams: red belt edges and a plate with the number of bags, see above. The heat overlay (H) shows
  afterwards where they stood.
- Machines: diverter arms swing, lamps flash on action, lift cars ride, belts scroll.
- Celebrations (`celebration_view.gd`): paper in the colour of the flight bursts over a gate whose plane
  left with every bag. When an airport reaches its goal, nine seconds of fireworks in the colours of
  its flights light the picture where the player looks, all gates throw paper, and the name of the
  airport falls into place on a board of flaps at the bottom (`goal_moment.gd`); the panels are gone meanwhile, any key goes on, the camera never moves.
  With reduced motion a quarter of it is left. Medals become cups in the terminal (`cup_view.gd`).
- Build feedback: ghost model in cyan or red, drag path, price label, erase and copy rectangles.

## Airports and their visual identity

Every airport is data in `content/looks/<id>.json` plus its own GLB (`assets/models/<set>.glb`
built by `art/blender/<set>.py`); `AirportLook` hands the values to the shaders. Postcards for the
airport picker are `assets/textures/airports/*.png` (1120 x 400).

- Puddleton Regional: municipal and friendly. Grey terrazzo pit with a gloss of 0.7, cream hall,
  green tiled wainscot, orange-red kerb, cables, pipes and posters on the walls, plants and pallets,
  yellow desks and a yellow hangar, control tower and windsock on green grass. Clear sky.
- Alpine Halt: timber chalet. Brown timber front and braced walls with windows, ski racks, heaters,
  barrels, logs and sleds, snowy land and snow heaps, a cable car and mountains, red desks, cream
  letters on brown. Cooler sun (eaf3ff), more ambient (0.72), snow falling.
- Costa Mirage: whitewashed resort. Sand-coloured tiled floor, arches, shutters, sun emblems and surf
  boards on the walls, parasols, deckchairs, amphorae and oranges, palms, a villa and a blue
  lighthouse by turquoise water. Strongest sun (1.75), blue letters on cream.
- Old Harbour City: brick port warehouse. Glossy wet dark floor (0.95), brick arches, portholes,
  boilers and anchors, ropes, buoys, lobster pots and bollards, an iron front, warehouse, dock crane,
  ship and red lighthouse on dark water; checkered terminal floor, two floors with lift and spiral.
  Weakest sun (1.05), most ambient (0.78), rain.

- Fogmoor International: a grand old station in the moor, green iron and brass under permanent low haze,
  lamps like small suns, a radar and a lighthouse of a tower.
- Whoever waits for somebody who comes home stands at the carousel: `wall_family` in front of it, `welcome` in the yard. A carousel has a letter
  and a small house on its sign, a gate has a number.
- Dune Gate Hub: a sand palace with patterned tiles, falcons, a fountain and carpets, dunes and rock
  outside, long orange evenings.
- Aurora North: a research station, pale plywood and orange tape, radar pictures, wooden gratings, snow
  to the horizon, a sun that never climbs and northern lights after it. Warm inside: stoves, hides,
  huskies in baskets, crates of an expedition; upstairs a wooden floor, a shop, a carved bear and glass
  from the floor to the roof with the icy sea behind.
- Meridian Intercontinental: white halls with blue glass, a clock wall and a dome, four piers over one floor
  of dark blue stone with a net of brass: on it twenty lines of colour show from far away. It gets ready
  for its opening: the airport as a model under glass, a grand piano under a cloth, a wall for the press,
  trolleys with parts of brass. Ultramarine carpet and an orrery upstairs, a marble concourse with queues,
  palms and taxis in the south.

### The first day

A player starts with nothing built, so the room has to carry the picture.

- The first look shows the first check-in opening, the gate next to it and three or four furnished islands,
  never the whole empty hall. The way of the first belt is free.
- Islands with a place of their own (`at`) stand around that way, the largest where the eye lands first.
- The emblem in the middle of the first land stays clear; only an island with a place of its own may stand
  on it.
- The floor tells a story in three quiet layers: worn ways, painted zones that say what will stand here,
  and light through windows above. Marks only shade the floor (a factor on its colour, never a colour of
  their own), are worn off in places, have no arrows, and never lie where a hint would be. They
  may not look like a part of the machine.
- Props in the pit stay under about 1,500 triangles and go through `calm`; only the pieces a hall is
  remembered by (piano, orrery, shop, bar) have more.

### Roads, pipes and the fuse

What the floor asks must be read on the first evening, before anything is built.

- **Road** (`TunnelView`): dark asphalt (454750) with a dashed line, kerbs in yellow and black, amber lamps in
  the kerb, a mouth of concrete at both ends. Tugs with two carts drive on it all day, one lane each way. The
  only dark strip across a pale floor: nobody takes it for floor. A belt over it is refused in red.
- Express carts: a white rail on bows. All rails set their bows on the same lines, 6 fields apart, and one bow
  stands for every rail within 2.4 fields of it. A bow for each rail made a fence that hid the belts below.
  Rails that run beside each other are a bundle (`RailView`): from afar only the longest is drawn, half as
  wide and at 30%, its bows at 14%. Around a riding cart, 2.5 fields and 5 more to fade, and under the
  pointer a rail is whole. Rule plates with words are dark, so that only flights have a color.
- **Pipes** (`DuctView`): a bundle every nine fields and striped bars along the rim. They fade to a tenth while a
  part is in the hand, and to a quarter from 45 fields away.
- **Fuse**: the gauge at the top has a groove that fills while the wires heat. When it goes, the lamps are out,
  belts stand and red lamps glow along the walls, for eight seconds; the picture itself never moves or flashes.

### The apron (src/game/view/ramp, art/blender/ramp.py)

- A stand is 6 fields wide and no plane is wider: wings end 2.9 from the middle. From the hall to the runway: the front
  road, noses, stands, the road behind the tails, the taxiway. One way for all vehicles, east in front, west behind.
- What a plane goes through, in this order: a man with two lights, blocks at the wheel and cones, stairs, those who
  arrive, fuel at the west wing and food at the east one, those who leave, a tractor on a bar, stairs away, push back.
  The number of people on board follows the bags on board.
- Vehicles come from a garage in the west and go back to it. None appears or vanishes in sight.
- People come up through a glass booth beside their gate and stand in line to the stairs, never on a road.
- Vehicles are ivory, white or yellow with one coloured band (fuel red, food blue, power and bus green): calmer than
  the tails, which carry the colours of the airlines.
- Nothing stands on a road or under the wings of a rolling plane: `ramp_timetable_test.gd` checks the scenery too.

- The ground (`apron.gdshader`) stays darker than planes and vehicles: by day its middle brightness, white
  planes and all, is at most .63 on a clear day and .66 in fog (2026-12-24, Harbour .38, Meridian .54), so
  `slab_low` and `slab_high` of a look are chosen from pictures, not from the color card. Plates of 3 fields differ in
  age, a few were poured in halves. The road is patched asphalt with white lines and lies exactly where vehicles drive
  (`RampRoad` gives the shader its place). Rubber on the way to every stand, yellow for planes, red for keep out.
- Where it rains (`wet`), a few puddles lie long and flat along the slabs, dark, with the sky and the lamps in them.
  Pale ones with a hard shore look like stains. The masts come on while the sun goes down, so dusk has warm pools of light before the night has them.
- No stand looks like the next one: a bench with a break, a broom, tools, a chat beside boxes, goods of the place, or
  nothing. Loaders wait at different angles, every third stand has no power unit.
- Paper flies only for a flight that left with every bag: 26 pieces, two seconds, one gate at a time.
- The number of a stand is painted beside its booth, 1.2 fields high, white, readable from the usual distance.

### The departures halls (src/game/view/people, art/blender/people.py)

- Six models of passengers, and everybody has a jacket and a case of their own out of twelve muted colours (`dress` in
  `walk.gdshaderinc`). Never the same model twice in a row in a line. Up to two children wait on a suitcase beside a
  grown-up in every terminal.
- By day two of three seats are taken. People read, look at a phone, knit, sleep or drink coffee; those who stand talk
  in twos and threes; some have a child or a dog. Now and then somebody gets up and somebody else sits down.
- Every opening has two desks, a rope between its lines, carpets from the door to the desks and stairs down to the
  gates behind them. Low, so that nothing hides the machine: no walls or arches at the edge of the pit.
- A band in the color of the house runs around the floor (`hall_band` in `apron.gdshader`), the carpets are the same
  color mixed with the floor. Cafe, ropes and rails of the stairs take it too.
- Players come close and take pictures: hair goes into the head without a gap, in six cuts, and the grip of a case is
  where the hand is (`CASE_ARM` in `walk.gdshaderinc`).

### Landmarks (content/looks, group `works`)

What money buys because it is lovely. They stand in the departures hall upstairs, in the yard or beside the
apron, never over the machine, and clear of the lines at the desks (`airport_look_test.gd` checks that). Up
there they may wear full color; the people and the bags below stay the strongest thing in the pit. Each has
one silhouette that is read from the play camera, something alive in it, a joke for who comes closer, and
lamps, so that it is a warm island at night. A landmark stays under 12,000 triangles, one with a moving part
that much for each of its two parts.

| Airport | Landmark | Silhouette, life, joke |
| --- | --- | --- |
| puddleton | `duck_pond` | willow and red bridge; ducklings in a row; one duck wants bread |
| alpine_halt | `ice_rink` | fir under strings of lights; skaters; a goose without skates |
| costa_mirage | `water_slide`, `beach_bar`, `orange_court` | slide around a striped tower, swimmers, somebody at the top who thinks about it; straw roofs and deck chairs; a fountain among orange trees and white walls |
| old_harbour | `carousel` | striped roof that turns; horses and boats; a balloon |
| fogmoor | `radar`, `flap_board`, `tea_garden`, `moor_farm`, `stone_circle` | the tower with the turning dish (a small mast stands there before); the old flap board on a rug; round tables under lamps; a long roof and sheep behind a dry wall; a ring of old stones in heather |
| dune_gate | `courtyard`, `tug_crew`, `underpass`, `caravan`, `water_garden` | fountain and rugs; shelter with tea and two tugs; a ramp that leads below the hall; sails, tents and resting camels; two fountains between long channels and palms |
| aurora_north | `well`, `batteries`, `rebooking`, `greenhouse`, `husky_yard`, `star_station` | hot well with steam; a row of batteries in the snow, with lights that say how full they are; a counter with a stamp and a clerk; the green dome; sleds and huskies; a red station with a dish |
| meridian | `dome_1` to `dome_3`, `underpass`, `boiler_house`, `wing_a` to `wing_d` | the great dome in three stages, each instead of the one before; on the one site beside the runway a ramp or a brick house with two copper boilers and the pipes of the hall in its yard, both on a pier of marble (`site_pier`); carpet, rope and glass vault with the letter of the pier |

`art/blender/works.py` has the first four, the shelter and the rebooking counter, `meridian_wing.py` the wings of Meridian,
`meridian_site.py` what may stand on its site, the others are in the file of their airport.

### Colours of the house (content/looks, `liveries`; `AirportView.paint_house`)

Every airport sells two colours of its own, each at least 0.1 (OKLab) away from every flight of that airport. A colour covers the skirts of the belts at half its brightness,
so that bags stay the brightest things below, tints the cream of rails and machines, and replaces the yellow of
vehicles and gear and the kerb around the hall. Bags, flights, warnings and the floor never take it.

### Yards and the shape of the floor

A late airport must not be a small machine on a huge floor. The halls of Costa Mirage, Fogmoor, Dune Gate and
Aurora North go around a yard in the open: a garden by the sea, a moor, an oasis, a snow field. It is there
from the first day, half empty, and its landmarks come one after the other, so late money is seen from the
play camera. Until then its plot is used: a dig, a camp fire with camels and beds of young palms at Dune Gate, a snow
fort, an igloo and a hole for fishing at Aurora. Paths lead along it, stalls and an ice rink stay for good.
The yard is one step lower, has the ground of its landscape and no lamps of the hall, and
nothing in it looks like a part. Meridian has no yard: it is the one hall that fills up with machine.

### Small things to find

Two for each airport (`finds` in the look), silent, never over a bag, no points. A goose leads her young over the
apron of Puddleton at noon and every vehicle waits; a duckling follows a guest. A husky in a crate at Alpine looks at
the pointer, and snow slides from the wings at push back. A guest of Costa wears a flamingo ring every seventh day, and
the bar has its strings of lamps. The cat of the harbour sleeps on a warm scanner, a guest rolls a cello. The Ministry of
Fogmoor sends one parcel back a day (down the loader after the last bag), and a lamp in the fog is the marshaller. A falcon goes from mast to mast at
Dune Gate, where the roof draws stars. Somebody pulls a sledge along the yard of Aurora, and at night its machines turn
green. The planets of the orrery in Meridian stand where the real ones do, and the traveller has another case every
day. Everywhere: the crew has a coffee together after two minutes without a jam.

### The shelf of the lost and found (art/blender/keepsakes.py)

- Twelve finds that nobody came for, each with one joke that is read at the size of a thumb: the sandwich with a tag,
  one left shoe, the cup for the second place, the flamingo that is tired. They stand on the floor at 0, look to the
  viewer and are at most half a field wide, one third deep. Pictures for the pages: `assets/textures/finds`.
- Twelve more came from the sea, for Costa Mirage and Old Harbour (`finds_sea.py`), six from the moor, for Fogmoor
  (`finds_moor.py`), six from the sand, for Dune Gate (`finds_dune.py`), and six from the north, for Aurora North (`finds_north.py`).
  All are built by the same script.
- The shelf has twelve places, four by three (`PLACES`): x -0.78, -0.26, 0.26 and 0.78, z 0.02, height 1.24 for the
  open row on top, then 0.72 and 0.2. The tall finds belong on top.
- What the stories need: the trolley case of Quill, the violin case, crate eleven with its goose, a ribbon that is tied
  on a lid (its origin is the foot of the knot; beside the tag, never over it), and red and white tape with its posts.
- Floor of glass is one field: brass between two dark lines, so that it is found on a pale and on a dark floor. The
  glass is painted, nothing shows through it. Belts stand above it on their feet.
- Writing on things is made of strokes (`paper.py`): large signs can be read, handwriting is loops and says nothing.

### The people who sign (art/blender/signers.py)

- Everybody with a name has a picture, `assets/textures/people/<id>.png`: the figure of the halls from close by, so
  with a face. One light, one eye a little above and aside, the head always at the same height, cut below the chest.
- Three things tell them apart at 96 pixels: the outline of the hat, the colour of the coat and one thing in
  the hand. The face adds one mood, not more.
- The people of Costa Mirage and Old Harbour stand in `signers_sea.py`, those of Fogmoor in `signers_moor.py`, those of Dune Gate in
  `signers_dune.py`, those of Aurora North in `signers_north.py`. All are built by the same script.
- The models are not in the game. After a change: `signers.py` in Blender, then `tools\build_keepsakes.cmd`.

### What is in the way

- Small props stand along walls, open edges and beside pillars. In the open there are only furnished islands,
  one for about 120 free fields and at most two of a kind.
- With a tool in the hand all decoration sinks into the floor. Pillars stay and get a rim in black and yellow
  stripes. So nobody has to guess what can be built over.
- Land for sale is bare in the middle; what the last owner left is stacked along its rim.

## The departures board

In the north of every terminal stands a real one, five flights high (`hall_board_view.gd`): time, plate, destination, gate and status
in letters that turn over three at a time. It leans back a little so that it can be read from above. The rail and the long board of the
interface (`src/ui/shell`) say the same words (`src/airport/flight_status.gd`).

- Letters on flaps (`flap_text.gd`): Overpass Mono 700 at 78% of a cell of 0.64 x its height, two halves with a hinge. Only a letter
  that is new falls, in at most six steps of 90 ms, each cell 12 ms after the one before it. Reduced motion shows the end at once. The
  alphabet includes Slovak letters.
- The terminal also carries a name board per airport (board and letters colours from
  the look, `terminal_view.gd`) and a gate sign when the gate changed.

## Materials of the interface

Paper decides, flaps report, paint belongs to the floor, and a dark tool case is what the hand holds. Yellow
(`GO`) is what can be pressed or is chosen, and nothing else; red is only bad. Colours, sizes and times stand in
`src/ui/theme/tokens.gd`, the styles made of them in `material_styles.gd` and `button_styles.gd`; `tools\build_theme.cmd` writes both into the
theme. `--styles=C:/shots/styles scale=1.5` takes a picture of all of them on one page (`tools/style_sheet.gd`).

| Material | Styles | Stands for |
| --- | --- | --- |
| Paper | `PaperPanel`, `PaperSlip`, `PaperInset`, `PaperRow`, `TroubleNote`, `WoodPanel` under it | everything that is read or decided |
| Flaps | `FlapText` | what changes by itself: clock, board, sums of the evening |
| Case | `CasePanel`, `CaseBar`, `CaseTip`, `RoundButton`, `CaseButton` | tools and speeds |
| Card | `CardButton` | parts: belts are dark and would vanish on a dark tile |
| Stamp, pin | `StampMark`, `PinPanel` | signed; trouble at a place in the hall |

- Paper has no texture photo, no handwriting, no curled corner. It tilts at most 1.8 degrees, and only a letter or a
  note, never what is worked with while the clock runs.
- Texts are named by what they stand on: `Paper...` is ink on paper, `Case...` is cream on the case. Every pair has a
  contrast of at least 4.5 to 1 in both palettes, `theme_and_locale_test.gd` measures them.
- The focus is a white ring with dark on both sides (`FocusRing`), so that it is seen on paper, on the case and over
  the hall.
- Motions are short, start at once and hold no input up. Nothing shakes. "Reduced motion" turns them into a fade of
  80 ms.
- Icons: a box of 96, one line of 7 with round ends, white, tinted where they are used.

## Typography

| File | Licence | Use |
| --- | --- | --- |
| `assets/fonts/Overpass-Variable.ttf` | SIL Open Font License 1.1, Copyright 2021 The Overpass Project Authors (`assets/fonts/OFL.txt`) | everything that is worked with |
| `assets/fonts/OverpassMono-Variable.ttf` | same | numbers and flaps |
| `assets/fonts/Bitter-Variable.ttf` | SIL Open Font License 1.1, Copyright 2011 The Bitter Project Authors (`assets/fonts/Bitter-OFL.txt`) | headings on paper, letters, notes |

Overpass is a highway-signage typeface (after Highway Gothic), which fits wayfinding. Weights are
variable instances: regular 400, medium 550, bold 750, mono 600 (`theme_builder.gd`). The OFL texts
are exported inside the pack, and Credits in the main menu shows them together with the licence of the
engine and of every library (`credits_page.gd`, `content/libraries.txt` from `tools/build_credits.py`).

Sizes at the 1920 x 1080 base (stretch mode canvas_items, aspect expand; at 1280 x 800 everything
is two thirds, before the UI scale setting). The smallest text of the new materials is 18, so 12 px there; in a smaller window the interface keeps to the
scale that this needs, whatever the setting says (`SettingsData.legible_scale`); their sizes
stand in `MaterialStyles.LABELS`.

3D text (`Prop.text`, `Label3D`): mishap words on a dark plate, the same reason at the same place only once
with a count ("x4"), gate sign 0.5, airport name 1.5. They grow with camera distance so that they stay
readable, up to a largest size, and never cover each other, a panel or the edge of the picture.

## UI style

- The shell (`src/ui/shell`): purse as a paper tag top left, a rail with a tag for each flight, clock and speeds in a dark case top
  right, one paper note bottom left with the worst thing that goes wrong, the tool case with seven groups bottom centre. Yellow is only
  what is pressed or chosen, red only what is bad, always with a sign or a number. Below 1600 units of width purse, clock and note get
  shorter and the note lies over the case. By day it covers less than 12% of the picture at 100% and nothing in the middle 60%; at 150%
  less than 20%.
- Pages (`src/ui/pages`): one sheet on a clipboard, or loose sheets that tilt a little when there is something to choose from. One yellow
  button at the lower right is the way on, "Back" stands at the left. What stands at the foot never scrolls away. A question
  (`ConfirmDialog`) is a luggage tag over the hall; when its yes takes something away, yes is red and the no is yellow and in focus.
- Buying takes two steps: choose, then press the yellow button that names the price. A landmark can be looked at in its place first,
  see-through like every plan.
- The main menu is a departures board under the name of the game, before the airport of the last save at work.
  To go on is a flight of a second from there to the machine, any press ends it at once.
- Every screen sets a first focus and opens through `UiOverlay`, which gives the focus back. The parts of the pages come 60 ms apart,
  any key shows them all.
- The picture stands still in ordinary play: no camera shake, sway or freeze for anything (rule and
  its one exception in gdd.md). Celebrations and warnings move things in the world, never the camera.
- Motion (`src/core/juice.gd`): pop 0.22 s with back ease from 0.8, punch 0.18 s, fades 0.2 s, slide
  in 0.28 s cubic out; main menu fades in over an airport at work, seen by a
  camera that stands still; scene fades 0.22 s (half with reduced motion); report percentage counts up. Reduced motion makes
  pops and slides jump, keeps fades, stops the sign bounce and the flaps.
- Controller: radial build menu (`radial_menu.gd`) with ACCENT wedge for the selection and name and
  price in the hub. Keys are keycaps with letters (`KeycapPanel`: SURFACE_RAISED, 5 px bottom border).
  Buttons of a pad are drawn pictures (`pad_glyph.gd`) in four families, told by the name of the pad:
  Xbox (letters, LB, RT), PlayStation (cross, circle, square, triangle, L1, R2), Steam Deck (letters,
  L1, R2) and any other pad (four dots, the right one filled). Hint bar, build bar and key settings
  switch with the device that was used last.
- Toasts: SURFACE_RAISED with a 2 px ACCENT border.

## Audio direction

The machine is a percussion band, and the music of the airport is the band it plays in. Everything is made by
`python art/audio/build.py`: it fetches free recordings (CC0, [LICENCES.md](../art/audio/LICENCES.md)), checks their
checksums, plays the scripts on them and writes `assets/audio`, `content/bank` and `content/music`. The same scripts
give the same bytes. The recordings stay out of the repository.

- **Bodies.** What moves makes a sound of wood, rubber or air at once with the picture: two in a tenth of a second at
  most, the heavy and the rare ones first. What comes all the time gets quieter, what comes in crowds a little louder,
  what is outside the picture is silent. Every sound has two to six takes, and all of them have their turn.
- **Voices.** Some movements also have a tone. It belongs to the chord of the moment and falls on a step of the bar
  that a mask leaves open, so many bags become a figure and not rain. `Settings > The machine sounds like: a workshop`
  leaves the tones away.
- **Ranks** (`SoundRule.Rank`): trouble, the hand of the player, interface, airport, machine. Each has players of its own
  (32 together), so no crowd takes the voice of an alarm. Trouble is heard wherever the camera is, the band and the
  machine step back for it. A gong or a plane is never cut; the airport would rather say nothing.
- **Gongs.** A gate opens with the first three notes of one tune, and only when every bag is aboard the last note
  answers. A gate that closes too early leaves it open. Nobody is scolded.
- **A jam** takes the drums out of the band, the belts sink, and something knocks on every second beat, softer each time.
  When it clears, six tones run upwards.
- **Beds.** Three belt beds (empty, busy, full) fade into one another, one for the hall and one for the night.
- **Music.** A piece is a handful of layers that play as one stream: the calm one always, bass and drums from 6 percent of a
  full hall, more from 35, the tune in one round of three. About a third of a quiet day and more than half of the
  night are silent. In a rush every second rest is given up and the next piece follows at once. While the clock stands only the calm
  layer plays; after a day and at a goal the band waits. `MusicLog` remembers when each tune was heard: none comes twice in
  twenty minutes, wherever the player goes.
- **Every airport has its band**, with two day pieces in four layers, a night, a goal, a gong, a room and instruments for
  the machine (`content/sounds.json`, "stages"). All tunes hold the same four notes, 6 5 2 1, which are the gong.

  | Airport | Day | Night | Sounds like |
  | --- | --- | --- | --- |
  | Puddleton | Two Gates and a Kettle (F, 104, swing), Bicycle to the Apron (B flat, 116) | Kettle Off | upright piano, wood blocks, strumstick, harmonica; a small dry room |
  | Alpine Halt | Snow on the Timetable (G, 3/4, 96), Halfway Station (E minor, 88) | Last Train Down | psaltery, small bells, recorder; wood |
  | Costa Mirage | Second Suitcase (D, 126), Terrace at Six (G, 104) | Pool Lights | nylon guitar, marimba, vibraphone; open, short |
  | Old Harbour | Under the Crane (A minor, 112), Lamps on the Quay (D minor, 3/4, 132) | Ropes | accordion, guitar, box; brick |
  | Fogmoor | Visibility Forty Metres (C minor, 84, swing), The Late Announcement (F minor, 92) | Somewhere a Ship | glasses, electric piano, brushes; soft and dark |
  | Dune Gate | Shade at Noon (D, 7/8), Wells and Runways (E, 100) | Cold Sand | harp, thumb piano, frame drum; large and dry |
  | Aurora North | Lights Under the Ice (E minor, 72), Breath on the Window (B minor, 3/4, 66) | Six Months of This | glass, harp, chimes; long and cold |
  | Meridian | All Connections (D, 120), Twelve Time Zones (B minor, 96) | Three Cleaners and a Piano | everybody, and each quotes home; very large |

- **Nights** are a ground of eight chords, hardly there, and twelve single phrases. The game sets one at the bar for which
  it was written, with at least four seconds of silence before it, two in a round, none twice in twenty minutes.
- **The menu** has "Before Departures". **The ending** is "Everybody Home": the gong asks, a piano takes it up, one
  instrument of every airport comes in and quotes home, and all together give the answer, three minutes, once.
- **Written, not generated by chance.** A piece is text (`art/audio/pieces`): chords, tunes and who plays. `band.py` plays
  it: nobody plays a bar twice in the same way or two notes equally loud. `check_music.py` is the strict teacher: no
  long note rubs against its chord, no bar is a copy, no seam, one loudness, the spectrum falls 4 to 6 dB an octave.
- **Announcements.** A voice out of hall loudspeakers in a language that does not exist, made by a formant synthesiser
  (`voice.py`); nobody was recorded and nobody is imitated. Only the last call for a flight that still waits for bags, a
  moved gate and trouble, at most one in 90 seconds, after the gong. Its words are always on the screen: as a caption, or as
  a toast for whoever has captions off. Its own volume may be 0.
- **Interface.** Dry and close to the ear, never in the room of the hall. A row of belts climbs a scale. The stamp has
  air before it and paper after it.
- **For everybody.** Six volumes, mono, a compressor for quiet nights, and captions for the sounds of trouble and of
  the airport, with an arrow when the place is outside the picture.
- **Levels.** Around -20 LUFS in a full hall, highest true peak under -1 dB, every short file begins and ends below
  -60 dB, no more than 6 dB lost on a laptop. `check.py` measures the files, `tools\sound_film.cmd` and
  `art/audio/scenes.py` the game itself.
- Mood words: an empty airport at night, warm, unhurried, never a siren.

## Quality levels

`Settings > Quality` (`SettingsData.Quality`, default High), applied in `DayLight`:

| | Low | Medium | High |
| --- | --- | --- | --- |
| Pixels of the world | 75%, FSR 1 | all | all |
| MSAA 3D | off | 2x | 4x |
| Screen-space AA | FXAA | off | off |
| SSAO (near 200) | off | on | on |
| Glow | off | on | on |
| Shadow maps, sun and lamps | 2048 | 4096 | 4096 |
| Sun shadow reach cap | 80 | 120 | 160 |
| Snow, rain, blown snow, mist, dust | 40% | all | all |

Text and panels are always drawn with every pixel. Fixed at every level: soft shadow filter 3, fog,
dust, weather, bag LOD reaches. Other settings that change the picture: UI scale, reduced motion,
colour-safe palette, vsync. Reduced motion also stops every pulse and blink on bags and belts (global
shader value `calm`).

## References and comparables for screenshot review

Compare, do not copy: no layouts, icons, palettes or UI frames taken from these games.

- Mini Motorways: how few hues are on screen and how instantly a colour means "destination".
  Compare our zoomed-out frame: can a viewer name which bags go to which gate without the HUD?
  Compare restraint: their ground and roads are almost colourless.
- shapez 2: the factory as a pattern from far away, belts that read at every zoom, a clean bevelled
  industrial look, LOD that keeps shapes legible. Compare our far LOD bags and machine outlines.
- Airport CEO: credibility of the airport itself (stands, vehicles, terminal life, signage).
  Compare whether our apron and terminal read as an airport in one second.
- Mini Metro: UI restraint and motion; compare our HUD density and the noise of key hints.
- Two Point Hospital and Two Point Campus: warm toy-like diorama, humour in props, not in the UI.
  Compare our props, people and the goose.

## Screenshot review checklist

Take every shot with `tools/autoplay.cmd` at 1920 x 1080 and again at 1280 x 800, plus
`--shot=` for chosen hours. Look at the full frame first, then crop. Every item is yes or no.

### Every milestone

- Does the camera stay where the player left it through jams, alarms, trouble and departures?
- One look at the frame says "airport, bags, machine underneath" without reading text.
- The flights are the brightest saturated things in the pit; machines, racks and coats are not.
- Two flights below at the same time can be told apart at the play distance, also through a
  deuteranopia and protanopia simulation, and with the colour-safe palette.
- A late or troubled bag is found in under two seconds.
- No text under 16 px at 1280 x 800; key hints do not overlap.
- Focus is visible on every screen, with mouse, keyboard and pad.
- Night shots: bags under lamps keep their flight colour and symbol (no white clipping).
- Nothing reads as a rendering error (stray lines, flicker, z-fighting, floating props).
- The HUD covers less than a fifth of the frame during the day.

### Milestone 1: the core (Puddleton)

- First night shot: the one wrong belt and the missing diverter are visible without a hint.
- Yellow PH bags on the yellow-accent UI: the flight plate is not mistaken for a button.
- The departures board is readable folded and unfolded; flap text is legible.
- Heat map: the hottest belt is obvious; the world is grey enough.
- Build shots: ghost green/red meaning is clear; price is readable over the floor.

### Milestone 2: the promised airports

- Each airport is recognisable from a 320 x 180 thumbnail of the pit alone (floor, walls, light).
- Weather (snow, rain, fog) never hides a bag; fog stays upstairs.
- Old Harbour City: the floor that is not shown is clearly secondary; lift and spiral read as links.
- Costa Mirage evening wave: 2,000 bags read as a pattern, not as noise; racks do not dominate.
- Trouble: smoke, gate sign and pickets are found in one look and their cause is on the board.
- Postcards in the airport picker match the real look of each airport.

### Milestone 3: a game that lasts, demo and store

- Capsule and the first screenshot sell the three-second clip: cutaway, planes above, a river of
  coloured bags, the goose.
- Endless and daily pages share the style of the other pages.
- Steam Deck: every screen at 1280 x 800 on the device, with pad glyph pictures.
- A celebration exists that is worth a GIF (perfect day, goal reached).
- Trailer frames hold at 1080p without HUD.

## Open gaps

- Nobody has listened to the music, the voice and the sounds; they were checked by numbers and spectrograms only.
- The colours were checked by simulated colour blindness, not by colour-blind people.
- Bags burn less under the night lamps since the pools went down to 2.0 to 2.4; on glossy dark floors
  a black bag still gets a bright spot.
