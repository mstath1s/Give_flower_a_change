# Give Flower a Change

An audio-reactive generative garden in Processing that looks back at you. The
flowers have eyes, the bass melts them, honey drips from their heads, ants walk
the horizon and a soft clock hangs in the sky, all painted on a persistent
canvas so every motion leaves a long-exposure trail.

## Overview

v3 ("The Garden Is Awake") keeps the v2 bloom field and gives it one idea: **the
piece watches the visitor.**

- **Eyes** — the core of every near flower is an eye. It follows the mouse,
  wanders when you hold still for a few seconds, and blinks on snares in a ripple
  across the field. Every 8th kick the garden is *caught looking*: all eyes
  snap to the sun for half a second.
- **Melt** — the bass drives one eased `melt` value (0.3 s up, 2 s down). Petals
  stretch and hang, stems bow, the sun and the clock sag. Nothing melts past the
  horizon.
- **Honey** — strong kicks turn some of the pollen being born into honey: amber,
  heavy, slow. The canvas paints the drops as vertical drips that pool on the
  ground line.
- **Ants** — hats send out three-dot ants along the horizon, never more than 8.
- **Melting clock** — the outer arc is the dial, the inner arc is the time left
  in the track, and the hand is the playback position.
- **Wind** — a breeze wanders over the garden, and strong mid/treble hits (or a
  long quiet) send a gust across it in under a second. Each flower is a pair of
  damped springs, so it leans, whips, swings back and settles at its own pace.
  Pollen is swept along, honey drips lean, and the ants hunker down.
- **Kept from v2** — 180 depth-layered flowers, up to 650 pollen motes on a
  curl-noise flow, shockwaves, glitch slices, sparkles, the 64-band radial
  spectrum, and a canvas that erodes instead of clearing.
- **Minimal HUD** — title, track, palette, progress bar, three unlabelled beat
  lamps (kick, snare, hat).

The flower layout is random, so every launch grows a different garden.

### Design notes

v3 takes its direction from **Martin Pagh Ludvigsen**, Director of Creative
Technology & AI at Goodby Silverstein & Partners, named Creative Technologist of
the Year in Ad Age's 2026 Creativity Awards. What was borrowed is the lesson, not
the look:

- *Ask Dalí* (The Dalí Museum), where visitors question an AI Dalí through a
  lobster telephone: **the piece talks back.** Here it looks back.
- BMW *Real, For Real*: **honest materials.** The clock is the real playback
  position, and the drips are real particles falling, not a drip texture.
- His Doritos nostalgia work: **memory and warmth beat novelty.**
- His view that the value is in the last 10–20%: one clear idea, with restraint.

The surrealism is Salvador Dalí's: the soft clocks and ants of *The Persistence
of Memory*, the *Lobster Telephone*, *The Elephants*, *Swans Reflecting
Elephants*.

v2's principles still hold (after Mario Klingemann's *Conflict of Interest*): no
full-frame clears, no debug text on the canvas, one focal light.

### Palettes

| Key | Name | Sky | Ground | Stem | Core | Light | Hot | Cool |
|---|---|---|---|---|---|---|---|---|
| **1** | Persistence | `#14123C` | `#43304A` | `#5A5690` | `#DDA032` | `#FAE6B4` | `#CC5674` | `#6F7CC4` |
| **2** | Lobster | `#06262E` | `#1C4A4C` | `#2C7470` | `#F08A68` | `#FFE8D4` | `#D93A22` | `#3E9C98` |
| **3** | Elephants | `#2C0E18` | `#5C2C26` | `#84463A` | `#ECA044` | `#FFE9BC` | `#C8322C` | `#7F97AE` |
| **4** | Swans | `#1A1C12` | `#47442A` | `#69743C` | `#E2BC90` | `#F8F0DA` | `#BE6038` | `#4C93B0` |

## Getting Started

### Open it without the IDE (macOS)

A self-contained app is installed at `~/Applications/Give Flower a Change.app` —
double-click it, or `open -a "Give Flower a Change"`. It bundles the JDK, the
sketch jars, Minim and `Audio/`, so no Processing install is needed.

Rebuild it after editing the sketch:

```bash
./build-app.sh
```

Requires Processing 4 in `~/Applications/Processing.app` and Minim in
`~/Documents/Processing/libraries/minim` (the IDE is only needed to rebuild).

### Prerequisites
- [Processing](https://processing.org/download) - latest version recommended
- **Minim library** - for audio input/output and analysis
  - Install via: Sketch → Import Library → Manage Libraries → search "Minim" → install

### Installation

1. Clone or download this repository
2. Open `Give_flower_a_change.pde` in Processing
3. Ensure `Audio/09 - High Low Middle.mp3` exists in the Audio folder
4. Click the Play button (or Ctrl+R / Cmd+R)

### Controls

| Input | Effect |
|---|---|
| **Move the mouse** | The eyes follow you; they lose interest after 4 s of stillness |
| **Click** | Burst of pollen + shockwave at the mouse |
| **Drag** | Shed a pollen trail from the cursor |
| **Space** | Burst at the anchor |
| **1 – 4** | Palette: Persistence, Lobster, Elephants, Swans |
| **ENTER** | Stop audio (the garden stops melting and keeps wandering) |
| **BACKSPACE** | Start audio again after a stop |

Audio starts automatically when the sketch opens.

### Verified runtime (macOS, M2 Air)

- 60 fps at 1080×640 (JAVA2D), with 6–9 ms of drawing per frame.
- Launch with `--debug` (CLI: `Contents/MacOS/launch --debug`) to print a
  per-second line with fps, energies, beat pulses and per-section millisecond
  timings.

## Architecture

### Main Components

**Flower.pde** — procedurally generated flower field
- Caches per-flower x, depth, root, stem height, head radius, phase, colour
  jitter, and a far-to-near paint order
- Depth mapping spreads flowers across the full range (`noise` centred at 0.5
  mapped through `map(n, 0.32, 0.72, 0.05, 1)`)
- `updateSway()` integrates two damped springs per flower: the stem, driven by the
  wind, and a lighter tip that chases the stem and whips
- Far flowers: a two-segment stem and one glow dot, rooted near the horizon
- Near flowers: the same root-elbow-head chain drawn as a smooth curve (4 short
  limbs), 5 fluttering petals that gravity turns downward with `melt`, and an eye
  that tilts with the head but keeps its gaze on its target
- `clearOfHud()` keeps blown heads off the title block
- `updateGaze()` eases each eye toward the anchor, the mouse or a private wander;
  `lidOpenness()` is the blink curve; `drawEye()` never uses more than 3 ellipses
- `limb()` draws every stem, clock segment and hand as one rotated rect

**Wind.pde** — the wind field
- `at(x)`: signed wind at a column, 1 = a full gust. Breeze + drifting eddies +
  at most one gust wavefront (steep face, long tail)
- `update()`: moves the front and schedules gusts from onsets or, when the music
  is calm, from a 6–12 s timer. `--debug` logs each one:
  `gust t=<s> dir=<+1/-1> strength=<0..1>`

**Particle.pde** — one pollen mote
- Position/velocity/acceleration + remaining `life` and per-frame `decay`
- Forces: `applyFlowField` (curl of 3D Perlin potential), `applyWind`,
  `applyAttractiveForce`
  (inverse-square to the anchor, min-distance clamped), direct velocity pushes
  from shockwaves and treble shimmer
- `makeHoney()` / `applyHoneyGravity()`: the same mote with gravity on, pooling
  at the horizon
- Renders as a single soft dot; the persistent canvas supplies the trail

**particlesGenerator.pde** — swarm management
- Spawns pollen at flower heads (ambient 2/frame + audio energy)
- `honeyDue`: how many of the next births become honey under near flowers
- Mouse drag trail, mouse click burst
- Applies forces, culls dead/off-screen motes, hard cap `PARTICLE_BUDGET`

**SoundController.pde** — audio system
- Minim playback, FFT (log-spaced 64 bands with per-band auto-gain and slow
  release), coarse `bass`/`mid`/`treble`/`level` energies
- BeatDetect queries (kick/snare/hat)
- `getGustOnset()`: strong mid/treble onsets by spectral flux over bands 8–63
- Position/length for the HUD progress bar

**Give_flower_a_change.pde** — main sketch
- Draw passes: veil + sun + clock + flowers + ants (BLEND) → pollen, anchor core,
  slices (ADD) → shockwaves + spectrum ring + HUD (BLEND)
- `updateAwareness()`: melt and mouse attention. `paceFrames()`: frame pacing
- Palettes, beat envelopes, `Shockwave`, `GlitchSlice`, `Ant`, `MeltingClock`,
  input handling, optional profiling

## Tuning & Customization

All constants live at the top of `Give_flower_a_change.pde`:

```java
TARGET_FPS = 60                  // Real frame rate the pacer aims for
HORIZON_Y = 566                  // Ground line; nothing melts past it
SUN_SIZE = 104                   // Focal light diameter
TRAIL_FADE = 16                  // Per-frame veil alpha; lower = longer light trails
PARTICLE_BUDGET = 650            // Hard cap on pollen motes
POLLEN_PER_FRAME = 2             // Ambient spawn rate (+ audio energy)
PARTICLE_FRICTION = 0.035        // Higher = motes stop quicker
PARTICLE_ATTRACTION_STRENGTH = 260f
PARTICLE_MIN_DISTANCE = 60f
FLOW_STRENGTH = 0.16             // Curl-noise steering force

NUM_FLOWERS = 180
FLOWER_NEAR = 0.62               // Depth at which flowers get petals and an eye
NEAR_HEAD_SCALE = 1.5            // Near heads are enlarged so the eyes read

EYE_SIZE = 1.38                  // Sclera width / head radius
BLINK_CLOSE / HOLD / OPEN        // 0.06 / 0.05 / 0.42 s
BLINK_COOLDOWN = 1.6             // Min seconds between two blinks
CAUGHT_EVERY = 8                 // Kicks between "caught looking" beats
CAUGHT_SECONDS = 0.5
MOUSE_IDLE = 4                   // Stillness before the eyes lose interest

MELT_ATTACK / MELT_RELEASE       // 0.3 / 2.0 s to cover 90% of a rise / fall
MELT_BASS_LO / MELT_BASS_HI      // 0.12 / 0.55: bass range mapped to melt 0..1
HONEY_BASS = 0.30                // Bass level that makes a kick "strong"
HONEY_PER_KICK = 9               // Pollen births turned into honey
HONEY_GRAVITY = 0.075
ANT_BUDGET = 8                   // Max ants alive
ANT_INTERVAL = 0.9               // Min seconds between two ants
CLOCK_X / CLOCK_Y / CLOCK_R      // Clock position and radius

BASE_WIND / EDDY_WIND            // 0.2 / 0.15: breeze, in units of a full gust
GUST_SPEED_MIN / MAX             // 1150 / 1450 px/s
GUST_LEAD / GUST_TAIL            // 90 / 320 px: steep face, long release
GUST_COOLDOWN = 5                // Min seconds between two gusts
AUTO_GUST_MIN / AUTO_GUST_MAX    // 6 / 12 s between gusts in calm music
STEM_STIFFNESS / STEM_DAMPING    // 40 / 2.6: about 1 Hz, settles in about 2 s
TIP_STIFFNESS / TIP_DAMPING      // 30 / 4: the whip
WIND_LEVER = 11                  // How hard the wind pushes the biggest flowers
FLUTTER_ANGLE = 0.34             // Petal flutter in a full gust, radians
POLLEN_WIND / HONEY_WIND         // 0.24 / 0.16 px/frame^2 in a full gust
ANT_HUNKER = 0.4                 // Wind the ants will not walk in
ONSET_FLOOR / ONSET_FULL         // 0.26 / 0.50: hits that start a gust, weak..full

BEAT_SENSITIVITY = 10            // Lower = more sensitive to quieter beats
NUM_BANDS = 64                   // Log-spaced spectrum bands
```

Palettes are defined in `initPalettes()` — add another `Palette(...)` entry and
extend the `1`–`4` key handler if you want more than four.

## Performance notes (measured, macOS M2 Air)

These numbers came from benchmarking the sketch, not guessing:

- **Use JAVA2D, not P2D.** A near-empty P2D sketch (600 tiny ellipses) held
  only ~24 fps on this machine; the same sketch in JAVA2D + `blendMode(ADD)`
  held ~48 fps. The sketch therefore uses the default renderer.
- **Additive blending is ~10× slower than normal blending on large areas** in
  Java2D (180 long stems: ~3 ms in BLEND vs ~40 ms in ADD). Flowers and the
  anchor halo draw in BLEND; only small bright things (motes, sparks, anchor
  core, glitch slices) draw in ADD.
- **Rotated bars are the worst case for ADD**: ~24 µs for a 60 px bar, because
  the composite runs over its whole bounding box, against ~5 µs for a 100 px one
  in BLEND. The spectrum ring and shockwaves therefore draw in BLEND, which took
  that section from ~2 ms to ~0.5 ms and lets them show the palette's colours.
- **`Thread.sleep` overshoots on macOS.** Processing paces frames with it, and in
  an idle session `sleep(7)` was measured at 22 ms: an *empty* sketch fell to
  17–41 fps. `paceFrames()` raises the requested rate until the real one is 60.
- **Low-alpha overlays lose their hue** in 8 bits (alpha 1–2 rounds channels to
  zero). The dusk is therefore part of the veil's target colour.
- Tried and rejected: turning antialiasing off for the veil (slower, 2.5 ms
  against 1.4 ms) and squares instead of tiny ellipses (no real gain).
- **`line()`, stroked ellipses and `beginShape()` are slow** (stroked lines
  measured ~280 µs each). Use `rect()` / `ellipse()` (with `pushMatrix` +
  `rotate` for angles). Rings are drawn as dots or rotated bars.
- Flower positions/sizes are cached once; only motion is computed per frame.

If you need more speed: lower `PARTICLE_BUDGET`, `NUM_FLOWERS`, or raise
`TRAIL_FADE`. `--debug` prints per-section timings (veil / flowers / particles
/ ring / HUD) so you can see where the frame goes.

## Audio File

- **Required:** Audio file in `Audio/09 - High Low Middle.mp3`
- **Format:** MP3 (other formats may work but are untested)
- **To change:** Edit `AUDIO_FILE` constant in `Give_flower_a_change.pde`

## Extending the Project

- **New beat reaction:** add a branch in `updateAudio()` using
  `soundController.isKickDetected()` / `isSnareDetected()` / `isHatDetected()`,
  then draw it in the additive pass if it is small, or in BLEND if it is not.
- **New spectrum visual:** read `soundController.getBandEnergy(i)` or the coarse
  `getBass()` / `getMid()` / `getTreble()` / `getLevel()`. Bands are already
  auto-gained 0..1.
- **New particle force:** add a method to `Particle` that modifies `acceleration`
  (via `applyForce`) or `velocity`, and call it in
  `ParticleGenerator.update()` before `p.update(friction)`.

## Troubleshooting

**No audio playing:**
- Check that `Audio/09 - High Low Middle.mp3` exists and is valid MP3
- Verify Minim library is installed
- Press BACKSPACE to (re)start audio

**No beat detection:**
- Lower `BEAT_SENSITIVITY` (e.g. 6–8)
- Ensure audio is playing and has distinct kick/snare patterns

**Low frame rate:**
- Lower `PARTICLE_BUDGET` or `NUM_FLOWERS`, raise `TRAIL_FADE`
- Run with `--debug` and check which `ms[...]` section dominates
- Make sure the renderer is JAVA2D (see Performance notes)

## Credits

Created with Processing and the Minim audio library.
v3 inspired by the work of Martin Pagh Ludvigsen (Goodby Silverstein & Partners),
Ad Age Creative Technologist of the Year, 2026 Creativity Awards, and by the
paintings of Salvador Dalí.
v2 redesign inspired by Mario Klingemann's 2026 exhibition *Conflict of
Interest* (SLEEK Art Space, Berlin).

## License

Open source - feel free to modify and extend for personal or educational use.
