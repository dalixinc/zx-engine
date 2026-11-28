# Trigon

Trigon is the second game. Atlantis ends at the city: its last screen
gives the player a code and tells them to load Trigon, and Trigon's menu
asks for that code before level 1. It has its own tape and snapshot
(`build/trigon.tap`, `build/trigon.sna`) and its own web page, at
[play/trigon/](play/trigon/).

![Trigon's loading screen](images/trigon-loading.png)

## One game, built twice

Trigon is the Atlantis game assembled with `TRIGON` defined
(`src/trigon/main.asm`), not a copy of it. The frame loop, the sprites,
the scroll, the sound, the pre-shifting and the 2-pixel diver all come
from the same files. What Trigon changes sits under `IFDEF TRIGON`, with
Atlantis's own code in the other half, so Atlantis assembles to the same
bytes as before:

- **Its numbers:** `src/trigon/config.asm`, in place of Atlantis's: the
  levels, the colours, and the sea.
- **Its art:** Erin's sprites (`gfx/trigon/`): a piranha with a snapping
  jaw, an armoured angler with a flashing lure, the pulsar as a Trigon T
  between a burst and a ring, a fat torpedo with the T cut in it (in
  Atlantis's spinning wheel's place), and an angular
  missile. Each is the same size, frames and facings as the Atlantis one
  it stands in for, and `tools/gfx2raw.py` writes it under the same
  names, so the same draws, buffers and tables take it. The diver and
  the torpedo are Atlantis's.
- **Its menu:** TRIGON in the tall letters (R, G and O drawn to match
  the Atlantis ones), and the code first (below).
- **Its words:** the story typed before level 1, and the keys its level
  codes are made with, so no Atlantis code opens a Trigon level.
- **Its loading screen:** `tools/mkloadscreen.py --trigon` draws the
  Atlantis scene again in Trigon's dark colours, with Erin's sprites,
  TRIGON for the title, and its own version (`src/trigon/VERSION`).
- **No city:** Trigon has no interlude.

`make trigon` builds it, `make run-trigon` loads its tape in Fuse, and
`make` builds both games. Its packed tape is `src/atlantis/tape.asm`
assembled with `-DTRIGON`; `make unpack-check-trigon` proves it as
`make unpack-check` does Atlantis's.

## The code

Trigon's menu has no "Start game". Option 1 asks for six letters:

- **The Trigon code**, from the Atlantis ending, starts level 1, with
  the story first.
- **A Trigon level code** (shown on the banners, as in Atlantis) starts
  that level.
- **Anything else** buzzes, says BAD CODE, and asks again. Space gives
  up.

Once a code has been typed, or a game has reached level 2 or more, the
line opens with that code already on it, as in Atlantis: Enter takes
it, a letter starts a new one, `0` rubs it out. A bad code is not
offered again. (`code_text` moved to the hot code to make the cold
block's room for it.)

The attract demo still plays level 1 by itself. The testers' switch on
the menu works as it does in Atlantis.

## Colours

Trigon's sea is **black**, which sets it apart from Atlantis at once.
Its borders keep the dark colours Atlantis left for it, and everything
on the water is bright:

- **Borders:** blue, red and magenta for its three levels; black is
  kept for the next.
- **Bombs:** the dark set, from the level table: a magenta pulsar
  (black ink would vanish on the black sea), then a red and a magenta
  fat torpedo.
- **Fish and missiles:** a splash of colour against them: a cyan
  angler, a yellow piranha, and bright blue missiles. A sprite has no
  colour of its own on the Spectrum, so `trigon_paint`
  (`src/trigon/theme.asm`) paints the fish's cells and a flying
  missile's, and gives the cells they leave back to the water. The
  bomb's cells are left alone, so where they meet the bomb keeps its
  colour. Another sprite in a painted cell takes its colour for a
  moment: the Spectrum's colour clash.
- **The seabed:** Erin's ominous plants in red, with the silo domes in
  their row (`CFG_WEED_INK`; Atlantis keeps its own, green), the yellow
  sand, and the ground under it black on yellow (`CFG_GROUND_ATTR`). A red
  ground was tried and dropped: the yellow has more impact with the red
  weed.
- **The diver stays white.**
- **The flashes still show:** a death flashes white and black
  (`CFG_HIT_INK`; red would vanish against a red border), a new level
  white and black, and a special bomb cyan or yellow.

## The sea is one setting

`CFG_SEA` in `src/trigon/config.asm`: every colour on the water is an
ink on its paper (`SEA`, `layout.asm`). Black is the game's; the dark
blue that was tried beside it is still there to compare, with the
first plan's colours (black, red and magenta fish and missiles, and
everything dimmer, as the bright bit belongs to the whole cell).
`make trigon-seas` builds both:

| Black (`CFG_SEA equ BLACK`), the game's | Dark blue (`CFG_SEA equ BLUE`) |
|---|---|
| ![The black sea](images/trigon-sea-black.png) | ![The dark blue sea](images/trigon-sea-dark.png) |
| `build/trigon-sea-black.sna` | `build/trigon-sea-dark.sna` |

## The levels

Twenty levels, each its own fight, then the end. Each is a step on from
the last. They are shorter than they were, the early ones most, as
Atlantis's are, and the same progress bar fills along the top row,
after the word DONE, in each level's border colour. Levels 1 to 10 use the movements Atlantis built; 11 to 20 add
new ones (`CFG_LEVELS` and
`TB_TABLE` in `src/trigon/config.asm`):

| Level | Bomb | Its fight | Border |
|---|---|---|---|
| 1 | the pulsar, on a wave | the fish's: mostly a bomb and a fish | blue |
| 2 | the fat torpedo, hunting | the pairs': two bombs more often than not | red |
| 3 | the torpedo, hunting harder | the hunters': fewer pairs, both hunting; the missiles home in | magenta |
| 4 | the pulsar again, quick, on a wave | the Lance's: pairs to line up on the beam | green |
| 5 | the torpedo, hunting, faster | the hunters back, a straight fish | cyan |
| 6 | the torpedo on a wave | the swarm: nearly always pairs | yellow |
| 7 | the pulsar, hunting | the fish's revenge: a fast fish worth 2 | white |
| 8 | the torpedo, hunting hardest | double hunters: both of a pair hunt | red |
| 9 | the torpedo on a wave | the storm: pairs almost always, missiles close | magenta |
| 10 | the fastest torpedo, hunting hardest | Trigon's guard: pairs nearly always, both hunting | blue |
| 11 | the torpedo, zigzag or wave | sharp diagonals | green |
| 12 | the torpedo, stop-start or hunting | dash and stop dead | cyan |
| 13 | the pulsar, a tall swell or zigzag | the swell | yellow |
| 14 | the torpedo, hunting or stop-start | the hunters' return | white |
| 15 | the torpedo, the zinger or a wave | the zinger: cruises, then darts to his depth | red |
| 16 | the torpedo, zigzag or zinger | | magenta |
| 17 | the torpedo, a tall swell or zigzag | | blue |
| 18 | the torpedo, stop-start or zinger | | green |
| 19 | the torpedo, the zinger or zigzag | | cyan |
| 20 | the torpedo, the zinger or a full-height swing | Trigon's last guard: pairs nearly always | red |

From level 11 each bomb takes one of its level's two movements at
random, and a wave can start anywhere along itself (`CFG_MOVES`,
`src/trigon/moves.asm`). The second bomb of a pair keeps the bob, the
wave and the hunt. No bomb moves more than a pixel up or down each
1/50 second, so a smooth curve needs height × speed at 40 or less; a
steeper one runs in straight lines. Level 20's swing goes from just
under the score line to the seabed at half speed (`MV_HALF`), one long
slow curve each crossing.

The fish crosses the water once, right to left, and goes; the next
wave, a fish or two bombs, follows after the usual pause. It is not
shot for leaving, and scores nothing.

They score as Atlantis does. Hearts come from level 1, the double
shot's bubble and suction from level 2, shove from level 3. The belts
bring the rest (below).
Each level from 2 to 20 has a code (in the message for level 2, under
the banner from level 3).

**Belts.** The diver earns a belt by finishing levels 4, 8, 12 and
16, swims in its colour (`CFG_BELTS`), and keeps its power for good:

| Levels | Belt | His fire |
|---|---|---|
| 1 to 4 | none (white) | the single shot |
| 5 to 8 | yellow | the double shot, always |
| 9 to 12 | green | the single shot and the Lance |
| 13 to 16 | blue | the double shot and the Lance |
| 17 to 20 | black, shown as flashing white | the double shot and the Lance, and more |

The belts' double shot is the bubble's (two torpedoes out at once) with
no clock: each level `tp_belt_level` points `double_live` at a byte that
is never 0, so it costs no step anything. A bubble taken meanwhile only
shows its cell on row 1. A belt only ever goes
up. Each new one pops up "+BELT" just right of him, in its colour, for
three seconds, as the "LEVEL n" banner comes down (so the banner never
hides it), in the box the points use ("+20"), replacing any points
showing then (`tp_belt_pop`). While a new level's banner is up the
action stands still: nothing moves, though the sound, bursts and
pop-ups go on (`tp_level_new`, `tp_banner_end`). White is the
sea's own ink; from yellow his cells are painted as the fish's are
(`tp_diver`, `src/trigon/theme.asm`), his own box only, as he moves, on
the steps the paint already uses. It costs a few late steps at 50 (level
3: 22 in 512 against 8, level 10: 12 against 7), none at 25. The
"LEVEL n" banner is painted in the new belt's colour, so each level
change announces the belt too.

**The end.** Finishing level 20 (`CFG_ENDING_LEVEL`) stops the game:
black, "TRIGON HAS FALLEN", and the code for the third game, Finale,
until a key (`src/trigon/ending.asm`). The score counts for the high
score, and the menu does not say GAME OVER. Erin's picture of Trigon
City will open Finale, which has the whole 48K for it.

## Two bombs (0.2.0)

A wave is a bomb and a fish, or **two bombs of the same type**: each
time a new fish is due, the level's share decides whether a second bomb
comes instead, and the fish waits until it has gone. The second bomb has
its own colour and movement, so the two cross differently
(`TB_TABLE`, `src/trigon/config.asm`):

| Level | Two-bomb waves | First bomb (the level's) | Second bomb |
|---|---|---|---|
| 1 | about 1 in 6 | magenta pulsar, on a wave | red pulsar, bobbing straight |
| 2 | about 2 in 3 | red fat torpedo, hunting | magenta torpedo, on a wave |
| 3 | about 3 in 7 | magenta torpedo, hunting harder | red torpedo, hunting too |

The first bomb is always out; the share decides what comes with it.

**How:** the second bomb is the first one's code assembled a second
time (`src/trigon/twobomb.asm`): `wheel.asm` and the bomb's movers in
`level.asm`, inside `MODULE b2`, with its own state, background record
and colour, placed in the data block. Shots, the diver's touch, the
special bombs (suction pulls it down, shove throws it and blows it up)
and the fish's and missile's colours all treat it as
they treat the first. A second bomb of another type may come later.

While no second bomb is out, the main loop's four calls to it are
switched off (`tb_calls`: each `CALL` becomes a 10 T-state `LD HL,nn`)
and switched back on when one sets out, so one bomb and the fish pay
almost nothing for it.

**At 25 or at 50: menu option 3.** Two bombs do not fit in a 50 frames
a second step (below). Option 3 on Trigon's menu picks:

- **"Two bombs at 25 a second"** (the default): while a second bomb is
  out the game drops to 25 frames a second, and goes back to 50 when it
  has gone. The change is made at the start of a step, as Symbol Shift +
  F makes it. Real speeds stay the same; the motion is coarser.
- **"Two bombs at 50 a second"**: the speed stays. No frame is lost, but
  many steps run late (the table below), so sprites near the top can
  flicker.

**One set of bomb copies.** The pulsar and the fat torpedo share one
room for their shifted copies (`SHARED_BOMB`): the torpedo's (the
spinning wheel's room in Atlantis), at
$78E0. The first bomb of the other kind has them made again from its
art (`bomb_art`), about 4.5 television frames for the torpedo,
once when a level brings the new kind. That happens as the
"LEVEL n" banner goes up (`tb_art_now`), not when the new kind's first
bomb appears, and a bomb still out takes the new kind at once. That frees the pulsar's own 912 bytes, below
the scroll buffers: the fish's and the diver's copies move up into
them, and the data block gains them. Less the rebuild's code (52 bytes),
Trigon gains 866 bytes (860 data, 6 cold).

## Timing

Measured on the heavy seabed frame (the diver on the seabed), the least
spare scanlines in 512 steps at 50 frames a second, and the steps that
started late and caught up:

| Build | Spare | Late steps | Interrupts |
|---|---|---|---|
| Atlantis, level 1 | 8 | 0 | 512 |
| Atlantis, level 3 | 1 | 0 | 512 |
| Atlantis, level 3, a missile always up | 1 | 1 | 512 |
| Trigon, level 1 | 0 | 1 | 512 |
| Trigon, level 2 | 0 | 0 | 512 |
| Trigon, level 3 | 0 | 8 | 512 |
| Trigon, level 3, a missile always up | 0 | 19 | 512 |
| Trigon, levels 4 to 10 | 0 | 4 to 8 | 512 |

512 interrupts for 512 steps: no frame is lost. The fish's and the
missile's colours cost about 8 scanlines when they were painted every
step, all the room the heavy frame had. Now the paint saves itself
the work:

- **Nothing changed, nothing painted.** It works out the cells first
  (the fish's and its colour, the missile's, and the bomb's box), about
  3 scanlines, and if they are last step's, the cells are already right.
  The fish crosses a cell in 8 steps and a missile in 4, so most steps
  stop there.
- **Otherwise,** last step's cells are given back to the water and this
  step's painted, as before. (Repainting only the fish or only the
  missile, when only one moved, was tried: it measured the same and cost
  285 bytes more.)
- **Never on the heaviest step.** At 50, every other step also rotates
  the slow sand-and-weed buffer; the paint skips that step altogether,
  and a change waits for the next one. So a cell can show the water's
  colour for a 1/50 second. At 25 there is time on every picture frame.
- **A safety net:** after the banner, and twice in every 32 1/50
  seconds, it paints both whatever.

**Two bombs**, measured the same way with the second bomb always out
and no fish (`-DMEAS_TWO`), against one bomb and the fish:

| | One bomb and the fish, 50 | One bomb and the fish, 25 | Two bombs, 50 | Two bombs, 25 |
|---|---|---|---|---|
| Level 1 | 0 spare, 1 late | 30 spare, 0 late | 0 spare, 66 late | 17 spare, 0 late |
| Level 2 | 0 spare, 0 late | 33 spare, 0 late | 0 spare, 125 late | 17 spare, 0 late |
| Level 3 | 0 spare, 8 late | 28 spare, 0 late | 0 spare, 166 late | 15 spare, 0 late |
| Levels 4 to 10 | 0 spare, 4 to 8 late | | 0 spare, 128 to 156 late | 12 to 18 spare, 0 late |

No frame is lost in any of them (512 interrupts at 50, 1,024 at 25), but
the fish's time does not cover a second bomb at 50: a bomb's draw, its
colours and its movement cost more than the fish's. Where its pictures
live makes little difference (two pulsars from fast RAM measured 131
late steps against two spinning wheels' 142 from contended RAM; the
fat torpedo that replaced the wheel is the same size and draw). At 25
two bombs fit with 15 to 17 scanlines to spare. One bomb and the fish
on level 3 went from 6 late steps to 20 with the second bomb's calls
and checks in 0.2.0; switching the calls off while it is not out brought
that back to 8. Level 3's second bomb now hunts, which costs a
little more at 50 than the wave did (166 late steps against 157).

## Room

Trigon has the whole 48K to itself, laid out as Atlantis is
(`docs/MEMORY.md`). Without the city it has more of it free:

| Free bytes | Atlantis | Trigon |
|---|---|---|
| Hot code (to `RFISH_BUF`) | 237 | 269 |
| Cold block (to the unpacker) | 12 | 101 |
| Data (to `PRESHIFT_START`) | 865 | 345 |
| Tape margin (packed code's end past `code_end`; ZX0 needs 2-3) | 8,763 | 8,309 |
| The tape | 19,169 bytes | 19,501 bytes |

Trigon 0.2.0's second bomb takes about 2,040 bytes of the data block
(the bomb code again), 164 of hot code (the main loop's calls, the
paint's and the hits' checks) and 19 of the cold block; the shared bomb
copies give back 866. The Lance takes 976 bytes of the data block, 11
of hot code and 35 of the cold block, and 808 of the tape room.
Levels 4 to 10 and their codes took 136 of the tape room, and the
ending about 100. To pay for them, the paint's box helpers (`tp_box`,
`tp_cells`, 202 bytes) moved from the hot code into the data block
(`TP_DATA`): just as fast there, and a byte of hot code costs the tape
two, as the code's end and the packed game both move. The belts took
about 140 more; the missile's paint helpers moved to the data block too,
and the Lance's level 4 message and the belt table to the cold block.
Trigon was then full by the tape's old check, which made the packed
game start above `code_end` and so counted the code twice: 9 bytes
were left. That check was stricter than the unpacker needs (ZX0
unpacks the code safely over its own packed bytes if they end a few
bytes past `code_end`), so it was relaxed after Atlantis 0.9.87
(`tape.asm`, WHERE). The tape no longer limits either game: the
run-time room in the table is what is left, and each build DISPLAYs it.
Trigon's level tables, level codes, belts and ending then moved into its
hot code (the end of `src/trigon/theme.asm`), giving its data and cold
blocks room for more levels.

By 0.9.03 Trigon was full (hot 1, cold 0, data 0), and Atlantis's
progress bar needed about 310 bytes more. Two spare places made room,
neither of which the tape can load straight into, so their bytes travel
in the seabed's buffers and start-up copies them up (`TRIGON_PB`,
`src/atlantis/main.asm`; the packed tape's loader puts them there first):

- **The printer buffer** (`$5B00`, 256 bytes; [MEMORY.md](MEMORY.md)):
  the level codes and the ending, read on the menu or run once
  (230 bytes).
- **The gap below the stack's room** (from `$FCD0`, 173 bytes): the
  bar's once-a-level work and the belt's (160 bytes). Not contended, so
  it could hold anything.

That left hot 46, cold 10, data 0, the printer buffer 26 and the gap 13.
The attract demo stays.

## The Lance laser

From level 9, the green belt, the diver has a second weapon on the fire key
(`src/trigon/lance.asm`, `CFG_LANCE_*` in `src/trigon/config.asm`):

- **A tap** fires a torpedo, as always.
- **Holding fire charges the Lance.** Its picture sits on the score
  line, left of the special bomb's cell, from the moment it is his, and
  the bar under it fills in eighths as he holds.
- **Letting go** after half a second throws a beam from his gun the way
  he faces: two pixel rows, red, a byte longer for each 3/50 second of
  charge, so the whole width after two seconds. It stays a moment
  (`CFG_LANCE_TIME`), blows up the bombs, the fish and a silo's missile
  it touches, `CFG_PTS_LANCE` (15) points each, shown as "+15" where
  they were. Anything in the beam's red row while it is up goes, tested
  every 1/50 second it is out. Then it cannot charge again for 3
  seconds (`CFG_LANCE_REST`); a press meanwhile fires a torpedo only. It goes
  with a quick falling "pew" (`CFG_LANCE_PEW`, about 980 Hz down to
  390 Hz in 0.16 seconds; lower notes come out as clicks, as the beeper
  only plays in each step's spare time).
- **Reaching level 9** shows a message in the level panel: "LANCE:
  HOLD FIRE, LET GO".

**Drawing it:** the sea is empty pixels, so the beam's two rows (always
in one row of cells) need nothing kept from under them: drawn once and
wiped once. Its red (`CFG_LANCE_INK`) goes on the cells it crosses that
are the water's colour, and comes off the ones still red when it goes,
so the bombs', the fish's and the banner's colours are left alone. A
sprite that crosses it in the moment it is up turns red there: the
Spectrum's clash, for about a sixth of a second. It is drawn and wiped
at the moment in the step when no sprite is on the screen (where row 1
is drawn), and the sprites photograph it as water. It stays out of the
score line and the seabed's rows. A burst that photographed it has
those bytes cleared when the beam goes, or the burst's end would put
the beam back.

**What it costs:** nothing before level 4, and nothing while fire is up
and no beam is out: the main loop's two fire calls are `CALL NZ`, as
before, until fire goes down. On level 3's movers with the diver on the
seabed, held and let go every two seconds (the press's torpedo left
out), it measured 17 late steps in 512 at 50 against 9, and two bombs
197 against 161, with no frame lost; at 25, none late (29 scanlines
spare, two bombs 14). At 50 its hit tests, gauge and drawing keep off
the heaviest step, the one that rotates the sand and weed.

## An enemy diver (an experiment)

A Trigon diver who swims at the player, sketched to see what one costs
before anything is built round him: `src/trigon/ediver.asm`, only with
`-DENEMY_DIVER` (`make trigon-ediver` writes `build/trigon-ediver.sna`;
the tape and the web page do not have him).

He is not coming to Trigon: enemy divers belong to the third game,
Finale. Trigon's spare room is kept for what comes next in it.

- **Cheap on purpose.** One frame and one facing (ours has three frames
  and two facings), drawn at even x only like ours, so four shifted
  copies. The art is a placeholder, our diver's first frame turned to
  face left (`gfx/trigon/ediver.txt`), until Erin draws him.
- **What he does.** He comes in from the right edge, swims left a pixel
  each 1/50 second, and drifts towards the player's depth every other
  one, above the weed. Off the left edge, he comes again after a pause.
  He is drawn and restored as the fish is, with the same fast walker,
  clipped at the edges as the bomb is. He hits nothing, and torpedoes
  pass through him: that is the next step, if these numbers allow it.

**Memory:** 833 bytes in all: 171 of hot code (his move, draw and
restore, and the main loop's three calls), 99 in the cold block (his art
and its pre-shift job), 18 of data (pointer tables), a 65-byte
background record, and 480 bytes of shifted copies, below our diver's.
Trigon has the room for all of it.

**Frame time,** measured as above (the heavy seabed frame, 512 steps):

| | Spare | Late steps | Interrupts |
|---|---|---|---|
| Trigon, no bomb | 37 | 0 | 512 |
| the enemy diver **in place of** the bomb, at 50 | 0 | 20 | 512 |
| the enemy diver **and** the bomb, at 50 | 0 | 459 | 531 |
| Trigon, one bomb, at 25 (picture frame) | 38 | 0 | 1,024 |
| the enemy diver and the bomb, at 25 | 0 | 8 | 1,032 |

He costs about what a bomb does (a bomb is 39 to 41 scanlines at worst):
he is 24 pixels wide, so 4 bytes a row over 15 rows, to save, restore
and draw. So:

- **In place of the bomb, at 50, he fits,** like Trigon's level 3 now:
  no frame lost, a few steps late that catch up. A section of a level
  where the bombs stop and a diver comes for the player is the shape
  that fits.
- **With the bomb, at 50, he does not:** 19 frames lost in 512 steps.
- **With the bomb, at 25, he nearly does:** 8 frames lost in 1,024.
  A narrower diver (16 pixels: 3 bytes a row), fewer rows, or leaving
  out the fish's colours while he is up could make the room.

## Checks

- **Atlantis is unchanged** apart from its ending: its tape, snapshot
  and every test build assemble to the same bytes with Trigon's
  switches in, and Engine Demo 1 is byte-identical.
- **The soak** (`make trigon-soak`) passes at 50 and at 25 with Erin's
  art and Trigon's colours. It plays Atlantis's level 1, which its frame
  numbers need, in Trigon's colours (`config.asm` puts that row first
  for the soak), and allows the fish's colour on row 0, where its script
  takes the fish.
- **`make unpack-check-trigon`:** the sums of the unpacked screen, cold
  block, code, data and UDG block match the files.

## The fat torpedo

Erin's fat torpedo replaces the spinning wheel (`BOMB_W`) in Trigon. It
keeps the file name, `gfx/trigon/spinning-wheel.txt`, so nothing else
changes: 12 by 12, 16 frames, `mirror off`, and the game shows frames 0,
4, 8 and 12, four poses of a pulsing exhaust. It faces left, the way the
bombs travel. Its serif T is cut in opaque paper (`-`), not left
transparent: `gfx2raw.py` gives those pixels a clear mask bit and no
ink, and the bomb's draw ANDs the mask and ORs the ink, so the T is a
solid gap in the bomb's own paper over whatever lies behind it. The
art is the same size as the wheel's (4 pictures, 192 bytes), and only
those 192 bytes of the cold block change.

## The bombs' colours

A bomb's cells take its ink as it moves (`wheel_colours`, `wheel.asm`).
To save time, each step only paints or gives back the one row or column
it has just crossed. Atlantis's bombs move a pixel at a time, so that is
always right. Trigon's could move further between two colour updates:
two pixels on the scaled swing's path, three to five pixels up or down,
and several pixels in the first step back at 50 after a pair's 25. That
stepped over the column or row change, and left a cell of the bomb white
or a cell of its ink behind in the water. So in Trigon (both bombs,
`B2_PASS` too) the colours now work from the columns themselves: a left
edge one cell further left paints that column, a right edge one cell
further left gives its old column back, and anything else repaints the
whole rectangle, as a step that moves both its top and its bottom row
does. That is smaller than the shift tests it replaces, and costs no
measurable frame time.

Still open: when the two bombs of a pair share a cell, the one that
leaves it gives it back to the water, though the other is still on it,
so part of that bomb shows white until it moves on.

