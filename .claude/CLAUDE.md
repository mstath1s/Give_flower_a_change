# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**Give Flower a Change** is a Processing sketch that visualizes audio using procedurally generated flowers and a physics-based particle system. The visualization responds to beat detection and FFT analysis of music playback.

**Tech Stack:**
- Processing (Java-based creative coding framework)
- Minim library (audio input/output and FFT analysis)

## Running the Project

**Setup:**
1. Install Processing from https://processing.org/download
2. Open `Give_flower_a_change.pde` in the Processing IDE
3. Required library: Minim (install via Sketch → Import Library → Manage Libraries)
4. Ensure `Audio/` directory contains `09 - High Low Middle.mp3`

**Execution:**
- Click the Play button in the Processing IDE or press Ctrl+R (Cmd+R on Mac)
- **Controls:**
  - BACKSPACE: Start audio playback and initialize sound analysis
  - ENTER: Stop audio playback
  - Mouse drag: Create particles at cursor position

## Architecture Overview

The codebase is organized around a single sketch with supporting classes. Each `.pde` file defines a class or contains module-level code.

### Core Components

**Main Sketch (`Give_flower_a_change.pde` - 171 lines)**
- Entry point with `setup()` and `draw()` functions
- Initializes Minim audio engine, particles, and flowers
- Manages main render loop: background → flowers → particles → FFT visualization → beat detection
- Audio initialization is split across three functions: `startSound()`, `startFFT()`, `startBeatDetection()`

**Particle System (`Particle.pde` - 74 lines)**
- Physics-based particle class with position, velocity, acceleration
- Supports forces: dissipative (friction) and attractive (gravity-like)
- Particles fade out when velocity approaches zero
- Mass property allows for varied physics responses

**Particle Generator (`particlesGenerator.pde` - 32 lines)**
- Manages lifecycle of particle ArrayList
- Creates new particles on mouse movement
- Applies forces each frame: dissipative force (friction) and attractive force (toward anchor particle `a`)
- Removes "dead" particles (those below velocity threshold)

**Flower Rendering (`Flower.pde` - 48 lines)**
- Procedurally generates flowers using noise functions
- Each flower consists of: stem (vertical line) + core (ellipse at top)
- `draw_flowers()` renders 400 flowers per frame with randomized positions
- Uses Perlin noise to vary stem height and core size

**Beat Detection (`BeatListener.pde` - 22 lines)**
- Implements `AudioListener` interface from Minim
- Feeds audio buffer to beat detector on each sample
- Called automatically by Minim for real-time analysis

**Sound Controller (`SoundController.pde` - 11 lines)**
- Minimal wrapper class that calls three separate init functions
- **Needs modernization:** should properly encapsulate audio initialization state

### Data Flow

```
setup() → Initialize particles + flowers + SoundController
        → [Audio engine created but not playing]

draw() loop:
  1. Background clear
  2. Flower.draw_flowers() → renders 400 procedural flowers
  3. ParticleGenerator.draw_particles() → applies forces, updates, renders active particles
  4. fftAnalysis() → FFT from audio → frequency bars visualization
  5. drawBeatDetection() → checks beat.isKick/Snare/Hat, draws responsive text/circles
```

## Key Design Patterns & Decisions

### Physics Simulation
- **Anchor particle**: Central fixed particle that attracts all others (gravity-like)
- **Force application**: Particles accumulate forces per frame, velocity updates position
- **Damping**: Dissipative force reduces velocity each frame (simulates air friction)
- **Min distance threshold**: Prevents force explosion when particles get too close to anchor

### Procedural Generation
- Flowers use `noise()` seeded by position to create variation
- 400 flowers regenerated every frame (stateless, not cached)
- Position-based randomization ensures stability

### Audio Integration
- **FFT**: Real-time frequency analysis, visualized as vertical bars
- **Beat detection**: Kick/Snare/Hat classification triggers text scaling animations
- **Sensitivity tuning**: Beat detector sensitivity hardcoded to 10 (line 71)

## Modernization Recommendations

### High Priority (Code Quality)
1. **Remove commented code**: Lines 20-21, 163-170 (old particle array approach), 53-55
2. **Extract constants to top-level**: Window dimensions, particle counts, force magnitudes, colors
3. **Fix SoundController**: Should manage audio state (isPlaying, reference to player/fft/beat) rather than just calling init functions
4. **Clean up variable declarations**: Global variables scattered; consider grouping by system (audio, particles, rendering)

### Medium Priority (Architecture)
1. **Reduce per-frame allocations**: 400 flowers regenerated every frame (expensive). Cache or use fewer flowers.
2. **Separate concerns**: `fftAnalysis()` and `drawBeatDetection()` contain both logic and rendering; split rendering to dedicated functions
3. **Document magic numbers**: Force strength (500f), friction (0.1), min distance (50f), sensitivity (10)
4. **Parameterize beat animation**: Kick/Snare/Hat text animations should use a single configurable decay function

### Lower Priority (Polish)
1. Add README.md explaining the visual concept and controls
2. Refactor `Flower.draw_stem()` and `draw_core()` to accept parameters instead of using globals
3. Consider making particle count and lifespan configurable
4. Add optional visualization of particle forces (acceleration vectors) for debugging

## Common Workflows

**Adding a new particle force:**
1. Add method to `Particle` class (follow pattern of `applyAttractiveForce`)
2. Call from `ParticleGenerator.draw_particles()` inside the particle loop
3. Tweak strength/minDistance parameters in the call site

**Tuning audio responsiveness:**
1. FFT sensitivity: Adjust scaling multiplier in `fftAnalysis()` line 116 (currently `* 1.2`)
2. Beat sensitivity: Modify `beat.setSensitivity()` in `startBeatDetection()` line 71
3. Beat animation speeds: Adjust `constrain()` decay factors in `drawBeatDetection()` lines 144-149

**Adjusting flower appearance:**
1. Stem height variation: Change multiplier in `Flower.draw_stem()` line 19 (currently `random(1.0, 5.8)`)
2. Core size: Modify `core_radius` in Flower constructor or scale factor in `draw_core()` line 27
3. Color: Edit global color variables (lines 29-31) or make per-flower

**Changing particle physics:**
1. Anchor strength: Modify 4th argument to `applyAttractiveForce()` in `ParticleGenerator` line 20 (currently 500f)
2. Friction: Adjust 2nd argument to `applyDissipativeForce()` line 19 (currently 0.1)
3. Min distance threshold: Change 5th argument to `applyAttractiveForce()` line 20 (currently 50f)

## Code Style Notes

- **Naming**: Inconsistent (snake_case and camelCase mixed). Prefer camelCase per Processing conventions.
- **Comments**: Helpful section headers present but sparse inline documentation
- **Whitespace**: Generally clean, occasional formatting inconsistencies
- **Type safety**: Java-based but uses loose typing in places (ArrayList without generics)

## Audio File Requirements

- Located in `Audio/` directory
- Current file: `09 - High Low Middle.mp3`
- Must be valid MP3 format and loadable by Minim
- Path is hardcoded in `startSound()` line 63—change filename there if swapping tracks

## Debugging Tips

- **Minim library issues**: If audio won't load, verify file path and that Minim is installed
- **No particles appearing**: Check that BACKSPACE was pressed to initialize sound (visual only triggers if `player` object exists)
- **Performance drops**: 400 flowers + particle updates + FFT analysis can be slow. Profile by commenting out sections.
- **Beat detection not firing**: Ensure beat sensitivity (line 71) is appropriate for your audio; lower = more sensitive
- **Particle jitter**: Check `minDistance` threshold in `ParticleGenerator.draw_particles()` line 20; too small causes rapid force changes
