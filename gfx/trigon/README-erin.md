# Trigon Sprite Redesign — Erin, Pass 1

Drop-in text sprites using the original engine format. Each asset preserves its exact width, height, frame count, and mirror flag. The original pack has not been overwritten.

| Sprite | Dimensions | Frames | Concept |
|---|---|---|---|
| piranha | 16x9 | 2 | Predatory piranha, two-frame jaw snap |
| round-fish | 16x9 | 2 | Armored deep-sea angler with flashing lure |
| pulsar | 12x12 | 8 | Trigon T held upright; alternating burst and containment ring |
| spinning-wheel | 12x12 | 16 | Now the fat torpedo (Pass 2, below): left-facing, a fixed serif T cut in opaque paper, pulsing exhaust; engine-selected frames 0/4/8/12 |
| missile | 6x8 | 2 | Angular missile with long and short exhaust |

`#` = INK; `-` = opaque PAPER; `.` = transparent. Fish face right; the engine mirrors them. Bombs and missile have `mirror off`.

The PNG files show every frame at 12x enlargement. GIF files are animated visual previews. These are experimental silhouettes; inspect at native 1x scale in-game before adoption.

**Wheel note (Pass 1):** The build selects frames 0, 4, 8 and 12, so the wheel had four distinct quarter-turn states repeated across 16 frames.

## Pass 2: the fat torpedo

`spinning-wheel.txt` now holds Erin's fat torpedo (the file name is kept, so nothing else changes): 12x12, 16 frames, `mirror off`, four distinct poses at frames 0, 4, 8 and 12. It faces left, the bomb's way. Its serif T is opaque paper (`-`), so the T stays a solid gap in the bomb's paper over whatever is behind it; the bomb's draw clears the masked pixels and ORs in the ink, so paper pixels are honoured. The generated art (`spinning-wheel_raw.asm`) is the same size as the wheel's: 4 pictures, 192 bytes.
