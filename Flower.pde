// Procedurally generated flower field.
// Depth-layered: far flowers are dim glow dots, near flowers carry petal
// rosettes. Stems sway with the music; blooms open on kicks.
// Positions and sizes are cached once; only motion is computed per frame.
class Flower {
  int count;
  float[] x;
  float[] depth;
  float[] stemH;
  float[] headR;
  float[] phase;
  float[] jitter;
  float[] openness;

  Flower() {
    this(NUM_FLOWERS);
  }

  Flower(int count) {
    this.count = max(1, count);
    x = new float[this.count];
    depth = new float[this.count];
    stemH = new float[this.count];
    headR = new float[this.count];
    phase = new float[this.count];
    jitter = new float[this.count];
    openness = new float[this.count];
    generateCache();
  }

  // Pre-calculate all flower positions, sizes, depth and phases (one-time cost)
  void generateCache() {
    for (int i = 0; i < count; i++) {
      float u = (i + 0.5f) / count;
      x[i] = map(u, 0, 1, -50f, WINDOW_WIDTH + 50f) + (noise(i * 2.7f, 1.3f) - 0.5f) * 30f;
      depth[i] = constrain(map(noise(i * 4.1f, 7.7f), 0.32f, 0.72f, 0.05f, 1f), 0.05f, 1f);
      stemH[i] = (0.14f + 0.66f * depth[i]) * WINDOW_HEIGHT * (0.72f + 0.4f * noise(i * 9.1f, 3.3f));
      headR[i] = (2.2f + 15f * depth[i]) * (0.78f + 0.55f * noise(i * 5.5f, 9.1f));
      phase[i] = noise(i * 1.7f, 5.1f) * TWO_PI * 4f;
      jitter[i] = noise(i * 6.6f, 2.2f);
      openness[i] = 0.22f + 0.62f * depth[i];
    }
  }

  // Draw the whole field. Call under blendMode(BLEND): Java2D additive fills
  // over large areas are very slow, normal alpha blending is ~10x cheaper.
  // t: seconds, energy: bass 0..1, bloom: kick pulse 0..1
  void drawFlowers(float t, float energy, float bloom) {
    noStroke();
    for (int i = 0; i < count; i++) {
      float d = depth[i];
      float h = stemH[i] * (1f + 0.12f * energy * d);
      float swayAmp = (1.6f + 8.5f * d) * (0.45f + 1.0f * energy);
      float topX = x[i] + sin(t * 1.35f + phase[i]) * swayAmp;
      float topY = WINDOW_HEIGHT - h;

      // Stem: a leaning filled quad (rotated rect). Stroked lines and
      // beginShape() are 10-40x slower than rect/ellipse in Java2D.
      float theta = atan2(topX - x[i], h);
      float w = 0.8f + 2.0f * d;
      pushMatrix();
      translate(x[i], WINDOW_HEIGHT + 2);
      rotate(theta);
      fill(withAlpha(lerpColor(cStem, cPollen, 0.1f + 0.3f * d), 30f + 78f * d));
      rect(-w * 0.5f, -h, w, h);
      popMatrix();

      color hc = lerpColor(cCore, cPollen, jitter[i] * 0.55f);
      float r = headR[i] * (1f + 0.5f * bloom * (0.35f + 0.65f * d));
      noStroke();

      if (d >= FLOWER_NEAR) {
        // Near flowers: 5-petal rosette + glowing core
        int petals = 5;
        float rot = phase[i] * 0.5f + t * 0.12f * (0.4f + jitter[i]);
        float open = openness[i] * (0.75f + 0.45f * bloom + 0.25f * energy);
        pushMatrix();
        translate(topX, topY);
        rotate(rot);
        fill(withAlpha(lerpColor(hc, cHot, 0.4f), 150f + 60f * d));
        for (int p = 0; p < petals; p++) {
          float a = TWO_PI * p / petals;
          float px = cos(a) * r * 0.72f * open;
          float py = sin(a) * r * 0.72f * open;
          ellipse(px, py, r * 1.15f * open, r * 0.62f * open);
        }
        popMatrix();
        noStroke();
        fill(withAlpha(cPollen, 205f + 40f * d));
        ellipse(topX, topY, r * 0.6f, r * 0.6f);
      } else {
        // Far flowers: soft glow dot
        fill(withAlpha(hc, 50f + 70f * d));
        ellipse(topX, topY, r * 2.2f, r * 2.2f);
      }
    }
  }

  // Helpers for pollen emission (the particle generator spawns motes at flower heads)
  int randomIndex() {
    return (int) random(count);
  }

  float headX(int i) {
    return x[constrain(i, 0, count - 1)];
  }

  float headY(int i) {
    return WINDOW_HEIGHT - stemH[constrain(i, 0, count - 1)];
  }

  color headColor(int i) {
    int k = constrain(i, 0, count - 1);
    return lerpColor(cCore, cPollen, jitter[k] * 0.55f);
  }
}
