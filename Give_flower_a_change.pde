import ddf.minim.*;
import ddf.minim.analysis.*;

// ============================================================================
// GIVE FLOWER A CHANGE — v3 "The Garden Is Awake"
// An audio-reactive generative garden that looks back. The v2 bloom field
// (depth-layered flowers, curl-noise pollen, shockwaves, radial spectrum on a
// persistent canvas) now has eyes, and it melts: petals sag with the bass,
// honey drips from the flowers, ants walk the horizon and a soft clock keeps
// the time of the track.
//
// One idea, executed with restraint: the piece watches the visitor.
// Inspiration and credits: see "Design notes" in README.md.
// ============================================================================

// ==================== CONSTANTS ====================
// Window
final int WINDOW_WIDTH = 1080;
final int WINDOW_HEIGHT = 640;
final String AUDIO_FILE = "Audio/09 - High Low Middle.mp3";

// Rendering
final float TARGET_FPS = 60f;          // see paceFrames()
// TRAIL_FADE: per-frame background veil alpha (0..255). Lower = longer light trails.
final int TRAIL_FADE = 16;
final float ANCHOR_Y = 0.56f;          // anchor height as fraction of window height
final float SUN_SIZE = 104f;           // diameter of the focal light at rest
final float HORIZON_Y = 566f;          // ground line: nothing melts past it
final int DUSK_ROWS = 18;              // steps of low light above the horizon
final float DUSK_ROW_H = 6f;           // whole pixels, so rows meet without seams

// Particles
final int PARTICLE_BUDGET = 650;       // hard cap for 60 fps
final int POLLEN_PER_FRAME = 2;        // ambient pollen spawn rate (+ audio energy)
final float PARTICLE_FRICTION = 0.035f;
final float PARTICLE_ATTRACTION_STRENGTH = 260f;
final float PARTICLE_MIN_DISTANCE = 60f;
final float FLOW_STRENGTH = 0.16f;     // curl-noise steering force

// Flowers
final int NUM_FLOWERS = 180;
final float FLOWER_NEAR = 0.62f;       // depth at which flowers get petals and an eye
final float NEAR_HEAD_SCALE = 1.5f;    // near heads are enlarged so the eyes read

// Eyes (seconds unless noted)
final float EYE_SIZE = 1.38f;          // sclera width as a multiple of head radius
final float BLINK_CLOSE = 0.06f;
final float BLINK_HOLD = 0.05f;
final float BLINK_OPEN = 0.42f;
final float BLINK_COOLDOWN = 1.6f;     // busy snares must not keep the garden shut
final int CAUGHT_EVERY = 8;            // kicks between "caught looking" beats
final float CAUGHT_SECONDS = 0.5f;
final float MOUSE_IDLE = 4f;           // stillness after which the eyes lose interest

// Melt, honey, ants, clock
final float MELT_ATTACK = 0.3f;        // seconds to cover 90% of a rise
final float MELT_RELEASE = 2.0f;       // seconds to cover 90% of a fall
final float MELT_BASS_LO = 0.12f;      // bass envelope mapped to melt 0..1
final float MELT_BASS_HI = 0.55f;
final float HONEY_BASS = 0.30f;        // a kick this bassy is a strong kick
final int HONEY_PER_KICK = 9;          // pollen births turned into honey
final float HONEY_GRAVITY = 0.075f;
final color HONEY_COLOR = #E09A24;
final int ANT_BUDGET = 8;
final float ANT_INTERVAL = 0.9f;       // min seconds between two ants setting off
final float CLOCK_X = WINDOW_WIDTH * 0.745f;
final float CLOCK_Y = 104f;
final float CLOCK_R = 50f;

// Wind: a breeze and gusts. Field strengths are in units of a full gust.
final float BASE_WIND = 0.2f;          // slow breeze, wandering left and right
final float EDDY_WIND = 0.15f;         // unevenness carried along by the breeze
final float GUST_SPEED_MIN = 1150f;    // px/s: the front crosses the field in < 1 s
final float GUST_SPEED_MAX = 1450f;
final float GUST_LEAD = 90f;           // px, steep face of the gust
final float GUST_TAIL = 320f;          // px, slower release behind the front
final float GUST_COOLDOWN = 5f;        // seconds; leaves room to swing back and settle
final float AUTO_GUST_MIN = 6f;        // seconds between gusts while the music is calm
final float AUTO_GUST_MAX = 12f;
final float CALM_LEVEL = 0.18f;        // audio level below which the wind acts alone

// Flower springs. Unit inertia, so torques are in rad/s^2.
final float STEM_STIFFNESS = 40f;      // k: about 1 Hz; +-20% per flower
final float STEM_DAMPING = 2.6f;       // c: underdamped, settles in about 2 s
final float TIP_STIFFNESS = 30f;       // the lighter spring that makes stems whip
final float TIP_DAMPING = 4f;
final float WIND_LEVER = 11f;          // torque of a full gust on the biggest flower
final float TIP_LEVER = 0.25f;         // share of that torque felt by the tip itself
final float REST_LEAN = 0.05f;         // max rest angle, radians
final float STEM_ELBOW = 0.62f;        // where the tip segment starts, 0 root .. 1 head
final float FLUTTER_ANGLE = 0.34f;     // petal flutter in a full gust, radians
final float FLUTTER_HZ = 1.2f;         // flutter rate in still air, and what wind adds
final float FLUTTER_HZ_GAIN = 5.5f;

// Wind on everything airborne (px/frame^2 in a full gust), and on the ants
final float POLLEN_WIND = 0.24f;
final float HONEY_WIND = 0.16f;
final float ANT_HUNKER = 0.4f;         // ants sit out any wind stronger than this

// The title block: petals never blow over it
final float HUD_RIGHT = 236f;
final float HUD_BOTTOM = 78f;

// Audio / beats
final int BEAT_SENSITIVITY = 10;
final int NUM_BANDS = 64;              // log-spaced spectrum bands
final int ONSET_LOW_BAND = 8;          // gusts listen to the mids and highs only
final float ONSET_FLOOR = 0.26f;       // average band rise of a strong hit (~1 in 100 frames)
final float ONSET_FULL = 0.50f;        // rise that makes a full-strength gust
final float ONSET_RATIO = 4f;          // a hit must also be this many times the recent mean

// ==================== GLOBAL STATE ====================

// Audio
SoundController soundController;
float bass, mid, treble, level;        // smoothed energies 0..1

// Beat envelopes 0..1
float kickPulse, snarePulse, hatPulse;
int lastKickFrame = -100, lastSnareFrame = -100, lastHatFrame = -100;

// Awareness
float melt = 0;                        // 0..1, eased from the bass envelope
int kickCount = 0;
float caughtUntil = -1;                // clock time until which all eyes hold the anchor
float mouseAttention = 0;              // 0 = eyes wander, 1 = eyes follow the mouse
float mouseMovedAt = -100;

// Visual systems
Wind wind;
Flower flower;
Particle anchor;                       // fixed attractor at the heart of the garden
ArrayList<Particle> particles;
ParticleGenerator particleGenerator;
ArrayList<Shockwave> waves;
ArrayList<GlitchSlice> slices;
ArrayList<Ant> ants;
MeltingClock meltingClock;
float lastAntAt = -100;

// Palette (current colors cross-fade from a snapshot to the target palette)
Palette[] palettes;
Palette paletteFrom, paletteTarget;
float paletteFade = 1;                 // 0 = snapshot, 1 = target
int paletteIndex = 0;
color cBg, cGround, cStem, cCore, cPollen, cHot, cCool;
color cInk;                            // pupils and ants: the background, darkened

// Fonts
PFont fontTiny, fontSmall;

// Clock & debug
float clock = 0;                       // seconds of animation since sketch start
float dt = 1f / 60f;                   // seconds since the previous frame (clamped)
long lastFrameNanos = 0;
float meanFrame = 1f / TARGET_FPS;     // smoothed seconds per frame
float requestedFps = TARGET_FPS;       // what we ask Processing for, see paceFrames()
boolean debugMode = false;

// Profiling (printed only in --debug mode)
double accVeil = 0, accFlower = 0, accParticles = 0, accRing = 0, accHud = 0;
int accCount = 0;
double setupMs = 0, audioMs = 0;

// ============================================================================

void settings() {
  // JAVA2D: on this Mac, P2D presented at ~24 fps even for an empty sketch,
  // while JAVA2D + additive blending holds ~45-50 fps.
  size(WINDOW_WIDTH, WINDOW_HEIGHT);
  pixelDensity(1);
}

void setup() {
  long ts0 = System.nanoTime();
  surface.setTitle("Give Flower a Change");
  if (args != null) for (String arg : args) if (arg.equals("--debug")) debugMode = true;

  fontTiny = createFont("Helvetica Neue", 10, true);
  fontSmall = createFont("Helvetica Neue", 12, true);
  textFont(fontSmall);
  long tsFont = System.nanoTime();
  initPalettes();

  particles = new ArrayList<Particle>();
  waves = new ArrayList<Shockwave>();
  slices = new ArrayList<GlitchSlice>();
  ants = new ArrayList<Ant>();
  meltingClock = new MeltingClock(CLOCK_X, CLOCK_Y, CLOCK_R);

  anchor = new Particle(WINDOW_WIDTH / 2f, WINDOW_HEIGHT * ANCHOR_Y, color(255));
  anchor.fixed = true;
  anchor.mass = 5.0f;
  anchor.decay = 0f;
  particles.add(anchor);

  particleGenerator = new ParticleGenerator(particles, anchor);
  wind = new Wind();
  flower = new Flower(NUM_FLOWERS);

  soundController = new SoundController(this);
  long ts1 = System.nanoTime();
  soundController.initialize();
  audioMs = (System.nanoTime() - ts1) / 1e6;
  setupMs = (System.nanoTime() - ts0) / 1e6;

  background(cBg);
  if (debugMode) println("setup ms=" + nf((float) setupMs, 1, 0) + " fonts=" + nf((float)((tsFont - ts0) / 1e6), 1, 0)
    + " audioMs=" + nf((float) audioMs, 1, 0));
}

// ==================== DRAW ====================

void draw() {
  updateTime();

  updatePalette();
  updateAudio();
  wind.update(dt, soundController.getGustOnset());
  updateWaves();
  updateSlices();
  updateAwareness();
  updateAnts();

  long n0 = System.nanoTime();
  // 1. Trail veil: erode the previous frame instead of clearing it
  blendMode(BLEND);
  noStroke();
  drawVeil();
  long n1 = System.nanoTime();

  // 2. Flowers in normal blend (Java2D additive fills are slow on large areas)
  flower.updateSway(dt);
  drawAnchorHalo();
  drawAnchorSun();
  meltingClock.display(melt);
  flower.drawFlowers(clock, bass, kickPulse, melt);
  drawAnts();
  long n2 = System.nanoTime();

  // 3. Additive light: small, bright elements only
  blendMode(ADD);
  particleGenerator.update();
  long n3 = System.nanoTime();
  drawAnchorCore();
  drawSlices();
  // Rings go back to BLEND: a rotated bar costs ~24 us in ADD against ~4 us
  // here, and ADD burned every palette's spectrum to the same white
  blendMode(BLEND);
  drawWaves();
  drawSpectrumRing();
  long n4 = System.nanoTime();

  // 4. HUD
  drawHUD();
  long n5 = System.nanoTime();

  accVeil += (n1 - n0) / 1e6;
  accFlower += (n2 - n1) / 1e6;
  accParticles += (n3 - n2) / 1e6;
  accRing += (n4 - n3) / 1e6;
  accHud += (n5 - n4) / 1e6;
  accCount++;

  if (debugMode && frameCount % 60 == 0) {
    println("t=" + (millis() / 1000.0) + " f=" + frameCount
      + " fps=" + nf(frameRate, 2, 1)
      + " bass=" + nf(bass, 1, 2) + " mid=" + nf(mid, 1, 2)
      + " treble=" + nf(treble, 1, 2) + " level=" + nf(level, 1, 2)
      + " melt=" + nf(melt, 1, 2) + " wind=" + nf(wind.at(width / 2f), 1, 2)
      + " particles=" + particles.size() + " honey=" + countHoney() + " ants=" + ants.size()
      + " k=" + nf(kickPulse, 1, 2) + " s=" + nf(snarePulse, 1, 2) + " h=" + nf(hatPulse, 1, 2)
      + " ms[v=" + nf((float)(accVeil / accCount), 1, 2)
      + " f=" + nf((float)(accFlower / accCount), 1, 2)
      + " p=" + nf((float)(accParticles / accCount), 1, 2)
      + " r=" + nf((float)(accRing / accCount), 1, 2)
      + " h=" + nf((float)(accHud / accCount), 1, 2) + "]"
      + " raw=" + soundController.debugString());
    accVeil = accFlower = accParticles = accRing = accHud = 0;
    accCount = 0;
  }
}

// ==================== AUDIO REACTIONS ====================

// Animation runs on real time, so the piece keeps its tempo when frames drop
void updateTime() {
  long now = System.nanoTime();
  if (lastFrameNanos != 0) dt = constrain((now - lastFrameNanos) / 1e9f, 0.001f, 0.1f);
  lastFrameNanos = now;
  clock += dt;
  paceFrames();
}

// Processing paces frames with Thread.sleep, and macOS stretches short sleeps
// in idle or background sessions (sleep(7) measured at 22 ms), which costs a
// third of the frames. Ask for a higher rate until the real one is TARGET_FPS.
void paceFrames() {
  // Average the frame time, not its inverse: stretched sleeps alternate long and
  // short frames, and a mean of rates would read far too fast
  meanFrame = approach(meanFrame, dt, 0.05f);
  requestedFps = constrain(requestedFps + (TARGET_FPS - 1f / meanFrame) * 0.05f, TARGET_FPS, 4f * TARGET_FPS);
  frameRate(requestedFps);
}

// Fraction of the remaining distance to cover this frame for time constant tau
float easeFactor(float tau) {
  return 1f - exp(-dt / tau);
}

// Melt follows the bass; attention follows the mouse
void updateAwareness() {
  float heat = constrain(map(bass, MELT_BASS_LO, MELT_BASS_HI, 0f, 1f), 0f, 1f);
  // An exponential covers 90% of its travel in 2.3 time constants
  melt = approach(melt, heat, easeFactor((heat > melt ? MELT_ATTACK : MELT_RELEASE) / 2.3f));

  if (mouseX != pmouseX || mouseY != pmouseY) mouseMovedAt = clock;
  boolean watching = clock - mouseMovedAt < MOUSE_IDLE;
  mouseAttention = approach(mouseAttention, watching ? 1f : 0f, easeFactor(watching ? 0.25f : 1.2f));
}

void updateAudio() {
  soundController.updateFFTAnalysis();

  float tb = soundController.isPlaying() ? soundController.getBass() : 0f;
  float tm = soundController.isPlaying() ? soundController.getMid() : 0f;
  float tt = soundController.isPlaying() ? soundController.getTreble() : 0f;
  float tl = soundController.isPlaying() ? soundController.getLevel() : 0f;

  bass = approach(bass, tb, 0.25f);
  mid = approach(mid, tm, 0.22f);
  treble = approach(treble, tt, 0.30f);
  level = approach(level, tl, 0.18f);

  if (soundController.isKickDetected() && frameCount - lastKickFrame > 6) {
    lastKickFrame = frameCount;
    kickPulse = 1f;
    waves.add(new Shockwave(anchor.location.x, anchor.location.y, 30f + 24f * bass, 7.5f + 6f * bass));
    spawnBurst(anchor.location.x, anchor.location.y, 24, cPollen, 2.4f);
    if (bass > HONEY_BASS) particleGenerator.honeyDue = HONEY_PER_KICK;
    kickCount++;
    if (kickCount % CAUGHT_EVERY == 0) {
      caughtUntil = clock + CAUGHT_SECONDS;
      flower.openAll();
    }
  }
  if (soundController.isSnareDetected() && frameCount - lastSnareFrame > 6) {
    lastSnareFrame = frameCount;
    snarePulse = 1f;
    addGlitchSlices(5);
    if (clock >= caughtUntil) flower.blinkAll(clock);
  }
  if (soundController.isHatDetected() && frameCount - lastHatFrame > 4) {
    lastHatFrame = frameCount;
    hatPulse = 1f;
    for (int i = 0; i < 14; i++) spawnSpark();
    spawnAnt();
  }

  kickPulse *= 0.90f;
  snarePulse *= 0.86f;
  hatPulse *= 0.82f;
  if (kickPulse < 0.004f) kickPulse = 0;
  if (snarePulse < 0.004f) snarePulse = 0;
  if (hatPulse < 0.004f) hatPulse = 0;
}

float approach(float current, float target, float k) {
  return current + (target - current) * k;
}

void spawnBurst(float x, float y, int n, color base, float speed) {
  for (int i = 0; i < n && particles.size() < PARTICLE_BUDGET; i++) {
    float a = random(TWO_PI);
    float v = random(0.35f, 1f) * speed;
    Particle p = new Particle(x, y, base);
    p.velocity.set(cos(a) * v, sin(a) * v);
    p.decay = random(0.005f, 0.010f);
    p.size = random(1.4f, 3.0f);
    particles.add(p);
  }
}

void spawnSpark() {
  if (particles.size() >= PARTICLE_BUDGET) return;
  float a = random(TWO_PI);
  float r = random(80f, 320f);
  float x = anchor.location.x + cos(a) * r;
  float y = anchor.location.y + sin(a) * r * 0.7f;
  Particle p = new Particle(x, y, random(1) < 0.5 ? cHot : cCool);
  p.velocity.set(cos(a) * 0.6f, sin(a) * 0.6f - 0.3f);
  p.decay = random(0.012f, 0.03f);
  p.size = random(0.8f, 1.8f);
  particles.add(p);
}

// ==================== SHOCKWAVES & GLITCH ====================

void updateWaves() {
  for (int i = waves.size() - 1; i >= 0; i--) {
    Shockwave w = waves.get(i);
    if (!w.update()) waves.remove(i);
  }
}

void addGlitchSlices(int n) {
  for (int i = 0; i < n; i++) {
    slices.add(new GlitchSlice(random(height * 0.15f, height * 0.85f),
      random(1.5f, 9f), random(-90f, 90f), random(120f, 420f),
      random(1) < 0.5 ? cHot : cCool));
  }
}

void updateSlices() {
  for (int i = slices.size() - 1; i >= 0; i--) {
    GlitchSlice g = slices.get(i);
    g.alpha *= 0.72f;
    g.offset += g.drift;
    if (g.alpha < 0.03f) slices.remove(i);
  }
}

// ==================== ANTS ====================

void spawnAnt() {
  if (ants.size() >= ANT_BUDGET || clock - lastAntAt < ANT_INTERVAL) return;
  lastAntAt = clock;
  ants.add(new Ant(random(1) < 0.5f ? 1 : -1));
}

void updateAnts() {
  for (int i = ants.size() - 1; i >= 0; i--) {
    if (!ants.get(i).update(dt)) ants.remove(i);
  }
}

void drawAnts() {
  for (int i = 0; i < ants.size(); i++) ants.get(i).display();
}

int countHoney() {
  int n = 0;
  for (Particle p : particles) if (p.honey) n++;
  return n;
}

// ==================== RENDERING HELPERS ====================

// Erode the previous frame toward sky and ground. The dusk over the horizon is
// part of the veil's own target color, one step per row: laying it on top at
// alpha 1-2 would round the hue away in 8 bits.
// During a palette change the veil thickens, because an 8-bit canvas can only
// settle to within a few levels of its target at low alpha.
void drawVeil() {
  float a = TRAIL_FADE + 44f * (1f - paletteFade);
  float duskTop = HORIZON_Y - DUSK_ROWS * DUSK_ROW_H;
  fill(withAlpha(cBg, a));
  rect(0, 0, width, duskTop);
  color dusk = lerpColor(cHot, cCore, 0.45f);
  for (int i = 0; i < DUSK_ROWS; i++) {
    float u = (i + 1f) / DUSK_ROWS;
    fill(withAlpha(lerpColor(cBg, dusk, 0.62f * u * u), a));
    rect(0, duskTop + i * DUSK_ROW_H, width, DUSK_ROW_H);
  }
  fill(withAlpha(cGround, a + 26f));     // short trails: the HUD lives here
  rect(0, HORIZON_Y, width, height - HORIZON_Y);

  // The lit ground line: the ants need something to walk against
  fill(withAlpha(cPollen, 190f));
  rect(0, HORIZON_Y - 4f, width, 12f);
}

void drawWaves() {
  for (int i = 0; i < waves.size(); i++) {
    waves.get(i).display();
  }
}

// Soft halo behind the anchor (normal blend pass)
void drawAnchorHalo() {
  float r = 26f + 16f * kickPulse + 20f * bass;
  noStroke();
  for (int i = 3; i >= 1; i--) {
    fill(withAlpha(cCore, 5f + 3.5f * kickPulse));
    ellipse(anchor.location.x, anchor.location.y, r * 2f * i, r * 2f * i);
  }
}

// The one focal light: a pale disc low in the sky, behind the flowers. It is
// what every eye turns to when the garden is caught looking. It melts too.
void drawAnchorSun() {
  float d = SUN_SIZE * (1f + 0.22f * kickPulse + 0.18f * bass);
  fill(withAlpha(cPollen, 150f));
  ellipse(anchor.location.x, anchor.location.y + d * 0.10f * melt, d * (1f - 0.06f * melt), d * (1f + 0.20f * melt));
}

// Bright core of the anchor (additive pass)
void drawAnchorCore() {
  noStroke();
  fill(withAlpha(cHot, 60f + 90f * kickPulse));
  ellipse(anchor.location.x, anchor.location.y, 10f + 26f * kickPulse + 10f * bass, 10f + 26f * kickPulse + 10f * bass);
  fill(withAlpha(cPollen, 210f));
  ellipse(anchor.location.x, anchor.location.y, 4f + 7f * kickPulse, 4f + 7f * kickPulse);
}

// Radial FFT: 64 log-spaced bands as a symmetric ring of small filled bars
void drawSpectrumRing() {
  if (!soundController.isPlaying()) return;
  float cx = anchor.location.x;
  float cy = anchor.location.y;
  float r0 = 88f + 24f * kickPulse + 12f * bass;

  // base ring as a dotted circle (cheap in Java2D)
  noStroke();
  fill(withAlpha(cPollen, 26f));
  for (int k = 0; k < 64; k++) {
    float a = TWO_PI * k / 64f;
    rect(cx + cos(a) * r0 - 0.8f, cy + sin(a) * r0 - 0.8f, 1.6f, 1.6f);
  }

  for (int i = 0; i < NUM_BANDS; i++) {
    int band = i <= NUM_BANDS / 2 ? i : NUM_BANDS - i;
    float v = soundController.getBandEnergy(band);
    float jit = snarePulse * random(-1f, 1f) * 14f;
    float len = 4f + v * 130f + jit;
    float ang = -HALF_PI + TWO_PI * i / (float) NUM_BANDS;
    float u = band / (float)(NUM_BANDS - 1);
    color bc = lerpColor(lerpColor(cCool, cHot, u), cPollen, 0.25f + 0.6f * v);
    pushMatrix();
    translate(cx, cy);
    rotate(ang);
    fill(withAlpha(bc, 40f + 170f * v));
    rect(r0, -0.8f, max(0f, len), 1.6f);
    popMatrix();
  }
}

void drawSlices() {
  noStroke();
  for (int i = 0; i < slices.size(); i++) {
    GlitchSlice g = slices.get(i);
    fill(withAlpha(g.col, 60f * g.alpha));
    rect(g.x + g.offset, g.y, g.w, g.h);
  }
}

// ==================== HUD ====================

void drawHUD() {
  textFont(fontTiny);
  fill(withAlpha(cPollen, 160f));
  spacedText("GIVE FLOWER A CHANGE", 28, 36, 2.6f);
  fill(withAlpha(cPollen, 78f));
  text("09 - High Low Middle", 28, 54);
  fill(withAlpha(cCore, 170f));
  text(paletteTarget.name, 28, 70);

  // Progress bar
  if (soundController.isPlaying()) {
    float pos = soundController.getPosition();
    float len = soundController.getLength();
    if (len > 0) {
      float frac = constrain(pos / len, 0f, 1f);
      fill(withAlpha(cPollen, 40f));
      rect(28, height - 31, 180, 2);
      fill(withAlpha(cCore, 200f));
      rect(28, height - 31, 180f * frac, 2);
      fill(withAlpha(cPollen, 110f));
      text(String.format("%d:%02d / %d:%02d", (int)(pos / 60000), (int)(pos / 1000) % 60,
        (int)(len / 60000), (int)(len / 1000) % 60), 28, height - 14);
    }
  }

  // Beat lamps, left to right: kick, snare, hat
  drawLamp(width - 94, height - 28, kickPulse, cHot);
  drawLamp(width - 62, height - 28, snarePulse, cCool);
  drawLamp(width - 30, height - 28, hatPulse, cPollen);

  // Intro hint fades out after a few seconds
  float hintA = constrain(map(clock, 7f, 9.5f, 1f, 0f), 0f, 1f) * 120f;
  if (hintA > 0.5f) {
    fill(withAlpha(cPollen, hintA));
    text("click: burst   1-4: palette   enter: stop   backspace: play", 28, height - 50);
  }
}

void drawLamp(float x, float y, float v, color c) {
  noStroke();
  fill(withAlpha(c, 30f + 110f * v));
  ellipse(x, y, 18f + 18f * v, 18f + 18f * v);
  fill(withAlpha(c, 60f + 195f * v));
  ellipse(x, y, 6f + 7f * v, 6f + 7f * v);
}

// Letter-spaced single-line text
void spacedText(String s, float x, float y, float spacing) {
  float cx = x;
  for (int i = 0; i < s.length(); i++) {
    String ch = s.substring(i, i + 1);
    text(ch, cx, y);
    cx += textWidth(ch) + spacing;
  }
}

// ==================== PALETTES ====================

// Curated after Dali's canvases. At most four hues each; `pollen` is the one
// light, everything else stays below it.
void initPalettes() {
  palettes = new Palette[] {
    //           name           sky      ground   stem     core     pollen   hot      cool
    new Palette("Persistence", #14123C, #43304A, #5A5690, #DDA032, #FAE6B4, #CC5674, #6F7CC4),
    new Palette("Lobster",     #06262E, #1C4A4C, #2C7470, #F08A68, #FFE8D4, #D93A22, #3E9C98),
    new Palette("Elephants",   #2C0E18, #5C2C26, #84463A, #ECA044, #FFE9BC, #C8322C, #7F97AE),
    new Palette("Swans",       #1A1C12, #47442A, #69743C, #E2BC90, #F8F0DA, #BE6038, #4C93B0)
  };
  paletteIndex = 0;
  paletteFrom = paletteTarget = palettes[0];
  paletteFade = 1f;
  updatePalette();
}

void setPalette(int i) {
  paletteIndex = ((i % palettes.length) + palettes.length) % palettes.length;
  if (palettes[paletteIndex] == paletteTarget) return;
  paletteFrom = new Palette("", cBg, cGround, cStem, cCore, cPollen, cHot, cCool);
  paletteTarget = palettes[paletteIndex];
  paletteFade = 0f;
}

// Fading a 0..1 position (not the 8-bit colors themselves) lands exactly on
// the target; lerping the colors in place stalls ~11 levels short of it.
void updatePalette() {
  paletteFade = approach(paletteFade, 1f, easeFactor(0.4f));
  if (paletteFade > 0.995f) paletteFade = 1f;
  cBg = lerpColor(paletteFrom.bg, paletteTarget.bg, paletteFade);
  cGround = lerpColor(paletteFrom.ground, paletteTarget.ground, paletteFade);
  cStem = lerpColor(paletteFrom.stem, paletteTarget.stem, paletteFade);
  cCore = lerpColor(paletteFrom.core, paletteTarget.core, paletteFade);
  cPollen = lerpColor(paletteFrom.pollen, paletteTarget.pollen, paletteFade);
  cHot = lerpColor(paletteFrom.hot, paletteTarget.hot, paletteFade);
  cCool = lerpColor(paletteFrom.cool, paletteTarget.cool, paletteFade);
  cInk = lerpColor(cBg, color(0), 0.62f);
}

void keyPressed() {
  if (keyCode == ENTER) soundController.stop();
  if (keyCode == BACKSPACE) soundController.initialize();
  if (key >= '1' && key <= '4') setPalette(key - '1');
  if (key == ' ') spawnBurst(anchor.location.x, anchor.location.y, 48, cPollen, 3.0f);
}

void mouseDragged() {
  if (particles.size() < PARTICLE_BUDGET) {
    Particle p = new Particle(mouseX, mouseY, cPollen);
    p.velocity.set(mouseX - pmouseX, mouseY - pmouseY);
    particles.add(p);
  }
}

void mousePressed() {
  spawnBurst(mouseX, mouseY, 60, cPollen, 3.2f);
  waves.add(new Shockwave(mouseX, mouseY, 12f, 6.5f));
  kickPulse = max(kickPulse, 0.7f);
}

// ==================== SMALL CLASSES ====================

class Palette {
  String name;
  color bg, ground, stem, core, pollen, hot, cool;

  Palette(String name, color bg, color ground, color stem, color core, color pollen, color hot, color cool) {
    this.name = name;
    this.bg = bg;
    this.ground = ground;
    this.stem = stem;
    this.core = core;
    this.pollen = pollen;
    this.hot = hot;
    this.cool = cool;
  }
}

class Shockwave {
  float x, y, radius, speed, alpha;

  Shockwave(float x, float y, float startRadius, float speed) {
    this.x = x;
    this.y = y;
    this.radius = startRadius;
    this.speed = speed;
    this.alpha = 1f;
  }

  boolean update() {
    radius += speed;
    speed *= 0.985f;
    alpha *= 0.92f;
    return alpha > 0.02f;
  }

  // Dotted ring: filled dots around the circumference (cheap in Java2D)
  void display() {
    noStroke();
    int dots = 56;
    float dot = 2.0f + 3.0f * alpha;
    fill(withAlpha(cPollen, 120f * alpha));
    for (int i = 0; i < dots; i++) {
      float a = TWO_PI * i / dots;
      ellipse(x + cos(a) * radius, y + sin(a) * radius, dot, dot);
    }
    fill(withAlpha(cCool, 60f * alpha));
    for (int i = 0; i < dots; i++) {
      float a = TWO_PI * (i + 0.5f) / dots;
      rect(x + cos(a) * (radius - 12f) - 0.8f, y + sin(a) * (radius - 12f) - 0.8f, 1.6f, 1.6f);
    }
  }

  // Push particles outward when the wave passes through them
  void applyTo(Particle p) {
    float dx = p.location.x - x;
    float dy = p.location.y - y;
    float dist = sqrt(dx * dx + dy * dy);
    if (dist < 1f) return;
    float band = 28f;
    if (abs(dist - radius) < band) {
      float push = 0.9f * alpha * (1f - abs(dist - radius) / band);
      if (dx == 0 || dy == 0) return;
      p.velocity.x += dx / dist * push;
      p.velocity.y += dy / dist * push;
    }
  }
}

class GlitchSlice {
  float x, y, h, offset, w, alpha, drift;
  color col;

  GlitchSlice(float y, float h, float offset, float w, color col) {
    this.y = y;
    this.h = h;
    this.offset = offset;
    this.w = w;
    this.x = random(0, WINDOW_WIDTH - w);
    this.alpha = 1f;
    this.drift = random(-2.5f, 2.5f);
    this.col = col;
  }
}

// Three dots marching along the horizon: abdomen, thorax, head
class Ant {
  float x, speed, scale, gait;
  boolean hunkered;                    // flat against the ground until the gust is over
  int dir;                             // 1 = marching right, -1 = marching left

  Ant(int dir) {
    this.dir = dir;
    this.x = dir > 0 ? -12f : WINDOW_WIDTH + 12f;
    this.speed = random(46f, 78f);
    this.scale = random(0.95f, 1.35f);
    this.gait = random(TWO_PI);
  }

  boolean update(float seconds) {
    hunkered = abs(wind.at(x)) > ANT_HUNKER;
    if (hunkered) return true;
    x += dir * speed * seconds;
    gait += speed * 0.28f * seconds;
    return x > -20f && x < WINDOW_WIDTH + 20f;
  }

  void display() {
    float y = HORIZON_Y + (hunkered ? 3f : 2f);
    float bob = hunkered ? 0f : 0.7f * sin(gait);
    float tall = scale * (hunkered ? 0.7f : 1f);
    fill(withAlpha(cInk, 250f));
    ellipse(x - dir * 6.4f * scale, y - bob * 0.5f, 6.4f * scale, 5.0f * tall);
    ellipse(x, y + bob * 0.4f, 3.8f * scale, 3.4f * tall);
    ellipse(x + dir * 5.0f * scale, y - bob, 4.4f * scale, 4.0f * tall);
  }
}

// A soft clock. Outer arc: the dial, with a gap at twelve. Inner arc: the time
// still left in the track, eaten away by the hand. Both are chains of short
// rotated rects, so they can hang like cloth when the garden melts.
class MeltingClock {
  final int STEPS = 32;
  float x, y, r;
  float[] cosA = new float[STEPS + 1];
  float[] sinA = new float[STEPS + 1];

  MeltingClock(float x, float y, float r) {
    this.x = x;
    this.y = y;
    this.r = r;
    for (int i = 0; i <= STEPS; i++) {
      float a = -HALF_PI + TWO_PI * i / STEPS;
      cosA[i] = cos(a);
      sinA[i] = sin(a);
    }
  }

  void display(float m) {
    float length = soundController.getLength();
    float progress = length > 0 ? constrain(soundController.getPosition() / length, 0f, 1f) : 0f;

    fill(withAlpha(cCore, 120f));
    drawArc(r, 1, STEPS - 1, 2.0f, m);
    fill(withAlpha(cPollen, 90f));
    drawArc(r * 0.82f, ceil(progress * STEPS), STEPS, 1.4f, m);

    // The hand sags from its middle, pinned at the hub
    float a = -HALF_PI + TWO_PI * progress;
    float c = cos(a), s = sin(a);
    float hubY = sagY(0, 0, 0, m);
    float midX = x + c * r * 0.40f, midY = sagY(c, s, r * 0.40f, m);
    fill(withAlpha(cPollen, 170f));
    limb(x, hubY, midX, midY, 2.6f);
    limb(midX, midY, x + c * r * 0.74f, sagY(c, s, r * 0.74f, m), 1.8f);
    ellipse(x, hubY, 5f, 5f);
  }

  private void drawArc(float radius, int from, int to, float w, float m) {
    for (int i = from; i < to; i++) {
      limb(x + cosA[i] * radius, sagY(cosA[i], sinA[i], radius, m),
        x + cosA[i + 1] * radius, sagY(cosA[i + 1], sinA[i + 1], radius, m), w);
    }
  }

  // Height of the dial point at (c, s) * radius once it hangs. The right side
  // slides furthest, as if the clock were draped over a ledge on its left.
  private float sagY(float c, float s, float radius, float m) {
    float px = c * radius / r;                       // -1 (ledge) .. 1 (free edge)
    float drape = (px + 1f) * (px + 1f) * 0.25f;     // 0 .. 1
    float hang = max(0f, s) * radius / r;
    return min(y + s * radius + m * r * (1.45f * drape + 0.45f * hang), HORIZON_Y);
  }
}

// Convert a color to the same RGB with a new alpha (0..255)
color withAlpha(color c, float a) {
  return (color)((c & 0x00FFFFFF) | ((int) constrain(a, 0f, 255f) << 24));
}
