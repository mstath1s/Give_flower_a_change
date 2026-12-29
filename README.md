# Give Flower a Change

A creative coding project that visualizes audio in real-time using procedurally generated flowers and physics-based particle animations.

## Overview

This Processing sketch creates an interactive audiovisual experience where:
- **Flowers** grow procedurally from the bottom of the screen, varying in height and width based on Perlin noise
- **Particles** are created and animated interactively, influenced by physics forces (friction and gravity-like attraction)
- **Beat detection** responds to kick, snare, and hi-hat sounds in the audio, scaling visual indicators
- **FFT analysis** displays real-time frequency spectrum as colored bars

The combination creates a mesmerizing, organic response to music.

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

### Running

After the sketch starts:
1. **BACKSPACE** - Start audio playback and initialize audio analysis
2. **ENTER** - Stop audio playback

### Interaction

- **Mouse drag** - Create particles at your cursor position
- Particles are attracted to a central anchor point and slow down over time
- Flowers continue growing throughout the visualization

## Architecture

### Main Components

**Flower.pde** - Procedurally generated flower rendering
- Caches flower positions for performance
- Uses Perlin noise for variation
- Draws stems and cores with procedural scaling

**Particle.pde** - Physics-based particle system
- Implements velocity and acceleration
- Supports multiple force types (dissipative, attractive)
- Renders until velocity drops below threshold

**ParticleGenerator.pde** - Particle lifecycle management
- Creates particles on mouse movement
- Applies physics forces each frame
- Removes "dead" particles (those that have stopped moving)

**SoundController.pde** - Audio system encapsulation
- Manages Minim initialization
- Handles FFT analysis
- Detects beat patterns
- Provides clean query interface for audio data

**Give_flower_a_change.pde** - Main sketch
- Orchestrates render loop
- Handles user input
- Updates and renders all visual systems

## Tuning & Customization

### Physics (Particle Behavior)

All parameters are defined as constants at the top of `Give_flower_a_change.pde`:

```java
PARTICLE_FRICTION = 0.1          // Higher = slower, particles stop quicker
PARTICLE_ATTRACTION_STRENGTH = 500f  // Higher = stronger pull toward center
PARTICLE_MIN_DISTANCE = 50f      // Closer = tighter clustering at center
```

**Effect of changes:**
- Increase friction → particles stop faster, less trailing
- Decrease friction → longer trails, more floating behavior
- Increase attraction → particles pulled hard toward center
- Decrease attraction → particles drift more freely
- Adjust min distance → change how particles behave near center

### Visualization

```java
NUM_FLOWERS = 400               // Total number of flowers
FLOWER_STEM_SIZE = 20.5         // Base stem height
FLOWER_CORE_RADIUS = 10.0       // Base core (flower head) size
FFT_SCALE = 1.2                 // Frequency bar height multiplier
```

### Audio Response

```java
BEAT_SENSITIVITY = 10           // Lower = more sensitive to quieter beats
```

Change in `SoundController.pde` in the `startBeatDetection()` method:
- Lower values (5-8) for more responsive beat detection
- Higher values (15-20) for less responsive, cleaner detection

### Colors

Change the global color constants to match your aesthetic:
```java
COLOR_GREENISH = color(250, 250, 255, ALPHA_VALUE - 110)  // Flower stems
COLOR_YELLOWISH = color(190, 190, 100, ALPHA_VALUE)       // Flower cores
```

## Performance

If you experience lag:

1. **Reduce flower count** - Change `NUM_FLOWERS` to 200 or 100
2. **Profile the bottleneck** - Comment out sections to find the slowest:
   - FFT visualization (`renderFFTVisualization()`)
   - Flowers (`flower.drawFlowers()`)
   - Particles (`particleGenerator.drawParticles()`)

Flower rendering is cached for performance (positions calculated once).

## Audio File

- **Required:** Audio file in `Audio/09 - High Low Middle.mp3`
- **Format:** MP3 (other formats may work but are untested)
- **To change:** Edit `AUDIO_FILE` constant in `Give_flower_a_change.pde`

## Extending the Project

### Add a New Beat-Responsive Visual

1. Add a query method to `SoundController`:
   ```java
   public boolean isMyNewBeat() {
     return beat != null && someCondition();
   }
   ```

2. Call it in `updateBeatDetectionState()`:
   ```java
   if (soundController.isMyNewBeat()) {
     // Update your animation state
   }
   ```

3. Add rendering code in `renderBeatVisualization()`

### Add FFT-Based Color Shifting

1. Query FFT data:
   ```java
   float lowFreq = soundController.getFrequencyBand(0);
   float midFreq = soundController.getFrequencyBand(specSize/2);
   ```

2. Map to colors and apply to particles or flowers

### Modify Particle Physics

1. Add a new force type to `Particle.java`:
   ```java
   void applyRadialForce(float angle, float magnitude) {
     // your implementation
   }
   ```

2. Call it in `ParticleGenerator.drawParticles()` before `exist()` check

## Troubleshooting

**No audio playing:**
- Check that `Audio/09 - High Low Middle.mp3` exists and is valid MP3
- Verify Minim library is installed
- Check Processing's console for errors

**Particles not appearing:**
- Press BACKSPACE to initialize sound system
- Try dragging the mouse to manually create particles

**No beat detection:**
- Beat sensitivity may be too high - lower `BEAT_SENSITIVITY` in code
- Ensure audio is playing and has distinct kick/snare patterns

**Performance issues:**
- Reduce `NUM_FLOWERS`
- Check system CPU usage while running (may be system-limited)

## Credits

Created with Processing and the Minim audio library.
Inspired by creative coding and generative art practices.

## License

Open source - feel free to modify and extend for personal or educational use.
