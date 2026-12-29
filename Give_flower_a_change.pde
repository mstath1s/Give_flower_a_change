import ddf.minim.*;
import ddf.minim.analysis.*;
import ddf.minim.signals.*;
import ddf.minim.effects.*;

// ==================== CONSTANTS ====================
// Window and rendering
final int WINDOW_WIDTH = 900;
final int WINDOW_HEIGHT = 500;
final int BACKGROUND_COLOR = 51;

// Particles
final int NUM_PARTICLES = 600;
final int LIFESPAN = 120;
final float PARTICLE_SIZE = 0.4;

// Physics parameters
// PARTICLE_FRICTION: dampening coefficient (0-1, higher = slower movement)
//   - Represents air resistance / friction
//   - Particles decelerate by multiplying velocity by (1 - friction) each frame
//   - 0.1 = 90% of velocity retained per frame (quick decay)
//   - Try 0.05 for less damping (longer trails), 0.2 for more (quicker stop)
final float PARTICLE_FRICTION = 0.1;

// PARTICLE_ATTRACTION_STRENGTH: magnitude of attractive force toward anchor (500f is moderate)
//   - Higher values = particles pulled toward center more aggressively
//   - Force = (strength * mass1 * mass2) / (distance^2)
//   - Try 300 for gentler attraction, 700 for stronger pull
final float PARTICLE_ATTRACTION_STRENGTH = 500f;

// PARTICLE_MIN_DISTANCE: minimum distance before force calculation clamps (prevents explosion)
//   - When particles get too close, prevents force from becoming infinite
//   - Prevents "jitter" when particles overlap with anchor
//   - Try 30 for tighter clustering, 70 for looser
final float PARTICLE_MIN_DISTANCE = 50f;

// Audio parameters
final int BEAT_SENSITIVITY = 10;
final float FFT_SCALE = 1.2;

// Colors
final int ALPHA_VALUE = 150;
final color COLOR_GREENISH = color(250, 250, 255, ALPHA_VALUE - 110);
final color COLOR_YELLOWISH = color(190, 190, 100, ALPHA_VALUE);
final color COLOR_YELLOW = color(255, 204, 0);

// Beat animation
final int BEAT_TEXT_SIZE_NORMAL = 16;
final int BEAT_TEXT_SIZE_MAX = 32;
final float BEAT_DECAY_KICK = 0.85;
final float BEAT_DECAY_SNARE = 0.99;
final float BEAT_DECAY_HAT = 0.99;
final float BEAT_DECAY_SPHERE = 0.99;
final float ALPHA_DECAY = 0.97;
final int BEAT_ALPHA_MAX = 200;
final int BEAT_ALPHA_NORMAL = 150;

// Flowers
final int NUM_FLOWERS = 400;
final float FLOWER_CORE_RADIUS = 10.0;
final float FLOWER_STEM_SIZE = 20.5;
final float FLOWER_STEM_SCALE = 3f;
final float FLOWER_CORE_SCALE = 2f;
final float FLOWER_STEM_HEIGHT_MIN = 1.0;
final float FLOWER_STEM_HEIGHT_MAX = 5.8;

// Audio file
final String AUDIO_FILE = "Audio/09 - High Low Middle.mp3";

// ====================================================

// ==================== GLOBAL STATE ====================

// Audio System
SoundController soundController;
SquareWave square;        // Unused but included in original imports
LowPassSP lowpass;        // Unused but included in original imports

// Beat Animation State (responsive to audio)
float kickSize;           // Current size of KICK text indicator
float snareSize;          // Current size of SNARE text indicator
float hatSize;            // Current size of HAT text indicator
float sphereSize;         // Current size of onset indicator sphere
float alphaSize;          // Current alpha (transparency) for beat indicators

// Particle System
ArrayList particles;      // All active particles in the scene
ParticleGenerator particleGenerator; // Manages particle lifecycle and forces

// Visual Elements
Particle a;               // Anchor particle (center) that attracts all others
Flower flower;            // Flower generator/renderer for procedural flowers

// ====================================================
/////////// -------------   Setup and initialization --- ///////////////
void settings() {
  size(WINDOW_WIDTH, WINDOW_HEIGHT);
  smooth();
}

void setup() {
  background(BACKGROUND_COLOR);

  particles = new ArrayList();
  a = new Particle();
  a.location = new PVector(WINDOW_WIDTH / 2f + 100, WINDOW_HEIGHT / 2f);
  a.fixed = true;
  a.mass = 5.0;
  particles.add(a);
  particleGenerator = new ParticleGenerator(particles, a);

  flower = new Flower();

  soundController = new SoundController(this);
  soundController.initialize();
}




///////////////// --------------  Draw functions -------------/////

void draw() {
  background(BACKGROUND_COLOR);
  stroke(255, 150, 0);
  fill(COLOR_YELLOW);

  flower.drawFlowers();
  particleGenerator.drawParticles(particles);

  // Update audio analysis
  soundController.updateFFTAnalysis();

  // Render visualizations
  renderFFTVisualization();
  drawBeatDetection();
}


// Render FFT frequency visualization as vertical bars
void renderFFTVisualization() {
  int specSize = soundController.getFFTSpecSize();
  if (specSize == 0) return;

  stroke(255, 0, 0, 128);
  for (int i = 0; i < specSize; i++) {
    float bandValue = soundController.getFrequencyBand(i);
    line(i + 100, WINDOW_HEIGHT, i + 100, WINDOW_HEIGHT - bandValue * FFT_SCALE);
  }
  stroke(255);
}

void drawBeatDetection() {
  // Update beat detection state
  updateBeatDetectionState();

  // Render beat visualization
  renderBeatVisualization();
}

// Update animation states based on beat detection
void updateBeatDetectionState() {
  if (soundController.isKickDetected()) kickSize = BEAT_TEXT_SIZE_MAX;
  if (soundController.isSnareDetected()) snareSize = BEAT_TEXT_SIZE_MAX;
  if (soundController.isHatDetected()) {
    hatSize = BEAT_TEXT_SIZE_MAX;
    alphaSize = BEAT_ALPHA_NORMAL;
  }
  if (soundController.isOnsetDetected(2)) sphereSize = BEAT_TEXT_SIZE_MAX;

  // Decay animation values over time
  kickSize = constrain(kickSize * BEAT_DECAY_KICK, BEAT_TEXT_SIZE_NORMAL, BEAT_TEXT_SIZE_MAX);
  snareSize = constrain(snareSize * BEAT_DECAY_SNARE, BEAT_TEXT_SIZE_NORMAL, BEAT_TEXT_SIZE_MAX);
  hatSize = constrain(hatSize * BEAT_DECAY_HAT, BEAT_TEXT_SIZE_NORMAL, BEAT_TEXT_SIZE_MAX);
  alphaSize = constrain(alphaSize * ALPHA_DECAY, 0, BEAT_ALPHA_NORMAL);
  sphereSize = constrain(sphereSize * BEAT_DECAY_SPHERE, BEAT_TEXT_SIZE_NORMAL, BEAT_TEXT_SIZE_MAX);
}

// Render beat detection visualization
void renderBeatVisualization() {
  fill(255);

  // Kick indicator (green)
  fill(0, constrain(140 * 0.9, 140, 250), 0, alphaSize);
  textSize(kickSize);
  text("KICK", width/4, height/2);

  // Snare indicator (blue)
  fill(0, 0, constrain(140 * 0.9, 140, 250), alphaSize);
  textSize(snareSize);
  text("SNARE", width/2, height/2);

  // Hat indicator (red)
  fill(constrain(140 * 0.9, 140, 250), 0, 0, alphaSize);
  textSize(hatSize);
  text("HAT", 3*width/4, height/2);

  // Onset indicator (sphere)
  fill(240, 30, 0, 130);
  ellipse(100, 100, sphereSize, sphereSize);
}

void keyPressed() {
  if (keyCode == ENTER) soundController.stop();
  if (keyCode == BACKSPACE) soundController.initialize();
}

void mouseDragged() {
  particles.add(new Particle());
}


