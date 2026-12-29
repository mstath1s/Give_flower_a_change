import ddf.minim.*;
import ddf.minim.analysis.*;

// ============================================================================
// GIVE FLOWER A CHANGE — v2 "Bloom Field"
// An audio-reactive generative garden: depth-layered flowers, curl-noise pollen,
// beat shockwaves and a radial spectrum, drawn with additive light over a
// persistent canvas (long-exposure trails).
//
// Inspiration: Mario Klingemann's 2026 work on emergent systems and "inert"
// images (Conflict of Interest, SLEEK Art Space) — restraint over noise,
// structure that repairs itself from what remains, light that accumulates
// instead of flashing.
// ============================================================================

// ==================== CONSTANTS ====================
// Window
final int WINDOW_WIDTH = 1080;
final int WINDOW_HEIGHT = 640;
final String AUDIO_FILE = "Audio/09 - High Low Middle.mp3";

// Rendering
// TRAIL_FADE: per-frame background veil alpha (0..255). Lower = longer light trails.
final int TRAIL_FADE = 16;
final float ANCHOR_Y = 0.56f;          // anchor height as fraction of window height

// Particles
final int PARTICLE_BUDGET = 650;       // hard cap for 60 fps
final int POLLEN_PER_FRAME = 2;        // ambient pollen spawn rate (+ audio energy)
final float PARTICLE_FRICTION = 0.035f;
final float PARTICLE_ATTRACTION_STRENGTH = 260f;
final float PARTICLE_MIN_DISTANCE = 60f;
final float FLOW_STRENGTH = 0.16f;     // curl-noise steering force

// Flowers
final int NUM_FLOWERS = 180;
final float FLOWER_NEAR = 0.62f;       // depth at which flowers get petal detail

// Audio / beats
final int BEAT_SENSITIVITY = 10;
final int NUM_BANDS = 64;              // log-spaced spectrum bands

// ==================== GLOBAL STATE ====================

// Audio
SoundController soundController;
float bass, mid, treble, level;        // smoothed energies 0..1

// Beat envelopes 0..1
float kickPulse, snarePulse, hatPulse;
int lastKickFrame = -100, lastSnareFrame = -100, lastHatFrame = -100;

// Visual systems
Flower flower;
Particle anchor;                       // fixed attractor at the heart of the garden
ArrayList<Particle> particles;
ParticleGenerator particleGenerator;
ArrayList<Shockwave> waves;
ArrayList<GlitchSlice> slices;

// Palette (current colors lerp toward the target palette)
Palette[] palettes;
Palette paletteTarget;
int paletteIndex = 0;
color cBg, cStem, cCore, cPollen, cHot, cCool;

// Fonts
PFont fontTiny, fontSmall;

// Clock & debug
float clock = 0;                       // seconds since sketch start
float intro = 0;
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

  anchor = new Particle(WINDOW_WIDTH / 2f, WINDOW_HEIGHT * ANCHOR_Y, color(255));
  anchor.fixed = true;
  anchor.mass = 5.0f;
  anchor.decay = 0f;
  particles.add(anchor);

  particleGenerator = new ParticleGenerator(particles, anchor);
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
  clock += 1f / 60f;
  intro += 1f / 60f;

  updatePalette();
  updateAudio();
  updateWaves();
  updateSlices();

  long n0 = System.nanoTime();
  // 1. Trail veil: erode the previous frame instead of clearing it
  blendMode(BLEND);
  noStroke();
  fill(withAlpha(cBg, TRAIL_FADE));
  rect(0, 0, width, height);
  long n1 = System.nanoTime();

  // 2. Flowers in normal blend (Java2D additive fills are slow on large areas)
  flower.drawFlowers(clock, bass, kickPulse);
  drawAnchorHalo();
  long n2 = System.nanoTime();

  // 3. Additive light: small, bright elements only
  blendMode(ADD);
  particleGenerator.update();
  long n3 = System.nanoTime();
  drawWaves();
  drawAnchorCore();
  drawSpectrumRing();
  drawSlices();
  long n4 = System.nanoTime();

  // 4. HUD on normal blend
  blendMode(BLEND);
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
      + " particles=" + particles.size()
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
  }
  if (soundController.isSnareDetected() && frameCount - lastSnareFrame > 6) {
    lastSnareFrame = frameCount;
    snarePulse = 1f;
    addGlitchSlices(5);
  }
  if (soundController.isHatDetected() && frameCount - lastHatFrame > 4) {
    lastHatFrame = frameCount;
    hatPulse = 1f;
    for (int i = 0; i < 14; i++) spawnSpark();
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

// ==================== RENDERING HELPERS ====================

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
    ellipse(cx + cos(a) * r0, cy + sin(a) * r0, 1.6f, 1.6f);
  }

  for (int i = 0; i < NUM_BANDS; i++) {
    int band = i <= NUM_BANDS / 2 ? i : NUM_BANDS - i;
    float v = soundController.getBandEnergy(band);
    float jit = snarePulse * random(-1f, 1f) * 14f;
    float len = 4f + v * 130f + jit;
    float ang = -HALF_PI + TWO_PI * i / (float) NUM_BANDS;
    float u = band / (float)(NUM_BANDS - 1);
    color bc = lerpColor(cCool, cHot, u);
    pushMatrix();
    translate(cx, cy);
    rotate(ang);
    fill(withAlpha(bc, 34f + 130f * v));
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
      stroke(withAlpha(cPollen, 40f));
      strokeWeight(2f);
      line(28, height - 30, 208, height - 30);
      stroke(withAlpha(cCore, 200f));
      line(28, height - 30, 28 + 180f * frac, height - 30);
      noStroke();
      fill(withAlpha(cPollen, 110f));
      text(String.format("%d:%02d / %d:%02d", (int)(pos / 60000), (int)(pos / 1000) % 60,
        (int)(len / 60000), (int)(len / 1000) % 60), 28, height - 14);
    }
  }

  // Beat lamps
  drawLamp("KICK", width - 146, height - 26, kickPulse, cHot);
  drawLamp("SNARE", width - 88, height - 26, snarePulse, cCool);
  drawLamp("HAT", width - 30, height - 26, hatPulse, cPollen);

  // Intro hint fades out after a few seconds
  float hintA = constrain(map(intro, 7f, 9.5f, 1f, 0f), 0f, 1f) * 120f;
  if (hintA > 0.5f) {
    fill(withAlpha(cPollen, hintA));
    text("click: burst   1-4: palette   enter: stop   backspace: play", 28, height - 50);
  }
}

void drawLamp(String label, float x, float y, float v, color c) {
  noStroke();
  fill(withAlpha(c, 30f + 110f * v));
  ellipse(x, y, 18f + 18f * v, 18f + 18f * v);
  fill(withAlpha(c, 60f + 195f * v));
  ellipse(x, y, 6f + 7f * v, 6f + 7f * v);
  fill(withAlpha(cPollen, 90f));
  textFont(fontTiny);
  textAlign(RIGHT, CENTER);
  text(label, x + 9, y - 16);
  textAlign(LEFT, BASELINE);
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

void initPalettes() {
  palettes = new Palette[] {
    new Palette("Midnight Bloom", color(7, 9, 16), color(48, 104, 150), color(255, 170, 90), color(255, 214, 170), color(255, 96, 60), color(90, 170, 255)),
    new Palette("Ember", color(14, 9, 8), color(120, 48, 32), color(255, 130, 50), color(255, 196, 130), color(255, 70, 40), color(255, 160, 80)),
    new Palette("Chlorophyll", color(6, 13, 10), color(36, 110, 78), color(180, 235, 130), color(215, 250, 180), color(255, 220, 100), color(70, 210, 170)),
    new Palette("Petal Static", color(10, 9, 18), color(88, 78, 156), color(255, 130, 210), color(226, 200, 255), color(255, 80, 170), color(110, 160, 255))
  };
  paletteIndex = 0;
  paletteTarget = palettes[0];
  cBg = paletteTarget.bg;
  cStem = paletteTarget.stem;
  cCore = paletteTarget.core;
  cPollen = paletteTarget.pollen;
  cHot = paletteTarget.hot;
  cCool = paletteTarget.cool;
}

void setPalette(int i) {
  paletteIndex = ((i % palettes.length) + palettes.length) % palettes.length;
  paletteTarget = palettes[paletteIndex];
}

void updatePalette() {
  float k = 0.045f;
  cBg = lerpColor(cBg, paletteTarget.bg, k);
  cStem = lerpColor(cStem, paletteTarget.stem, k);
  cCore = lerpColor(cCore, paletteTarget.core, k);
  cPollen = lerpColor(cPollen, paletteTarget.pollen, k);
  cHot = lerpColor(cHot, paletteTarget.hot, k);
  cCool = lerpColor(cCool, paletteTarget.cool, k);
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
  color bg, stem, core, pollen, hot, cool;

  Palette(String name, color bg, color stem, color core, color pollen, color hot, color cool) {
    this.name = name;
    this.bg = bg;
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
      ellipse(x + cos(a) * (radius - 12f), y + sin(a) * (radius - 12f), 1.6f, 1.6f);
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

// Convert a color to the same RGB with a new alpha (0..255)
color withAlpha(color c, float a) {
  return (color)((c & 0x00FFFFFF) | ((int) constrain(a, 0f, 255f) << 24));
}
