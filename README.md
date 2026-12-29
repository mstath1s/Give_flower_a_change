# Give Flower a Change

An audio-reactive generative garden in Processing: depth-layered flowers, a
curl-noise pollen swarm, beat shockwaves and a radial spectrum, drawn with
additive light over a persistent canvas so every motion leaves a long-exposure
trail.

## Overview

v2 ("Bloom Field") turns the original flower + particle study into a calmer,
more layered piece — a deliberate step away from debug-style beat labels and
flat colours:

- **Flower field** — 180 flowers with Perlin-noise depth (far = soft glow dots,
  near = five-petal rosettes with glowing cores). Stems sway with the music,
  bloom on kicks.
- **Pollen swarm** — up to 650 motes emitted from flower heads. They follow a
  curl-noise flow field, are pulled gently to the anchor at the centre, and get
  pushed by shockwaves. The canvas erodes instead of clearing, so each mote
  paints a light trail.
- **Beat reactions** — kick: shockwave ring + radial burst + blooms open;
  snare: glitch slices + spectrum jitter; hat: sparkles.
- **Radial spectrum** — 64 log-spaced FFT bands mirrored around the anchor as a
  ring of small bars (auto-gained per band, so quiet highs still read).
- **Palettes** — four curated palettes, cross-faded live (`1`–`4`).
- **Minimal HUD** — title, track, palette, progress bar, beat lamps.

Design notes (what inspired the rewrite): Mario Klingemann's 2026 work
(*Conflict of Interest*, SLEEK Art Space) — restraint over noise, structure
that emerges from a system that keeps repairing itself, light that accumulates
instead of flashing. Practically: no full-frame clears, no debug text on the
canvas, one focal light source, curated palettes.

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
| **ENTER** | Stop audio (visuals keep drifting on their own) |
| **BACKSPACE** | Start / restart audio |
| **1 – 4** | Palette: Midnight Bloom, Ember, Chlorophyll, Petal Static |
| **Click** | Burst of pollen + shockwave at the mouse |
| **Drag** | Shed a pollen trail from the cursor |
| **Space** | Burst at the anchor |

Audio starts automatically when the sketch opens.

### Verified runtime (macOS, M2 Air)

- ~45–55 fps at 1080×640 (JAVA2D), ~1.4 s to first frame, audio load ~0.5 s.
- Launch with `--debug` (CLI: `Contents/MacOS/launch --debug`) to print a
  per-second line with fps, energies, beat pulses and per-section millisecond
  timings.

## Architecture

### Main Components

**Flower.pde** — procedurally generated flower field
- Caches per-flower x, depth, stem height, head radius, phase, colour jitter
- Depth mapping spreads flowers across the full range (`noise` centred at 0.5
  mapped through `map(n, 0.32, 0.72, 0.05, 1)`)
- Far flowers: one glow dot; near flowers: 5 petals + core, rotated and opened
  by the bloom pulse
- Stems are leaning filled quads (see Performance notes)

**Particle.pde** — one pollen mote
- Position/velocity/acceleration + remaining `life` and per-frame `decay`
- Forces: `applyFlowField` (curl of 3D Perlin potential), `applyAttractiveForce`
  (inverse-square to the anchor, min-distance clamped), direct velocity pushes
  from shockwaves and treble shimmer
- Renders as a single soft dot; the persistent canvas supplies the trail

**particlesGenerator.pde** — swarm management
- Spawns pollen at flower heads (ambient 2/frame + audio energy)
- Mouse drag trail, mouse click burst
- Applies forces, culls dead/off-screen motes, hard cap `PARTICLE_BUDGET`

**SoundController.pde** — audio system
- Minim playback, FFT (log-spaced 64 bands with per-band auto-gain and slow
  release), coarse `bass`/`mid`/`treble`/`level` energies
- BeatDetect queries (kick/snare/hat)
- Position/length for the HUD progress bar

**Give_flower_a_change.pde** — main sketch
- Three draw passes: trail veil + flowers (BLEND) → additive light (particles,
  waves, spectrum, slices) → HUD (BLEND)
- Palettes, beat envelopes, shockwaves (`Shockwave`), glitch slices
  (`GlitchSlice`), input handling, optional profiling

## Tuning & Customization

All constants live at the top of `Give_flower_a_change.pde`:

```java
TRAIL_FADE = 16                  // Per-frame veil alpha; lower = longer light trails
PARTICLE_BUDGET = 650            // Hard cap on pollen motes
POLLEN_PER_FRAME = 2             // Ambient spawn rate (+ audio energy)
PARTICLE_FRICTION = 0.035        // Higher = motes stop quicker
PARTICLE_ATTRACTION_STRENGTH = 260f
PARTICLE_MIN_DISTANCE = 60f
FLOW_STRENGTH = 0.16             // Curl-noise steering force

NUM_FLOWERS = 180
FLOWER_NEAR = 0.62               // Depth at which flowers get petal detail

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
  anchor halo draw in BLEND; only small bright things (motes, ring bars,
  sparks) draw in ADD.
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
  then draw it in the additive pass.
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
v2 redesign inspired by Mario Klingemann's 2026 exhibition *Conflict of
Interest* (SLEEK Art Space, Berlin).

## License

Open source - feel free to modify and extend for personal or educational use.
