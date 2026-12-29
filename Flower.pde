// Procedurally generated flower field.
// Depth-layered: far flowers are dim glow dots rooted on the horizon, near
// flowers are petal rosettes rooted in the foreground, and their cores are
// eyes. Blooms open on kicks, everything sags with the global `melt`.
// Every flower is a pair of damped springs driven by the wind: the stem leans
// and swings back, and its lighter tip lags behind and whips.
// Positions, sizes and paint order are cached once; only motion is per frame.
class Flower {
  final int PETALS = 5;
  final int STEM_LIMBS = 4;

  int count;
  float[] x;
  float[] depth;
  float[] rootY;
  float[] stemH;
  float[] headR;
  float[] phase;
  float[] jitter;
  float[] openness;
  float[] stiffness;      // stem spring k, +-20% so neighbours fall out of step
  float[] areaLever;      // torque per unit of wind: big near heads catch more
  float[] restAngle;      // the lean each flower returns to
  int[] order;            // far-to-near paint order, so eyes are never buried

  // Spring state. Angles are radians from vertical, + leans right
  float[] swayAngle;
  float[] swayVel;
  float[] tipAngle;
  float[] tipVel;
  float[] windLocal;      // wind at the head this frame
  float[] flutterPhase;   // accumulated, so a changing rate never jumps

  // Live head positions (pollen and honey leave from where the head really is)
  float[] liveX;
  float[] liveY;

  // Eye state (near flowers only)
  float[] gazeX;          // current gaze, -1..1 of the free travel in the sclera
  float[] gazeY;
  float[] blinkStart;     // clock time at which this eye's blink begins

  // Per-frame gaze parameters, computed once for the whole field
  private float gazeEase, caught;

  Flower() {
    this(NUM_FLOWERS);
  }

  Flower(int count) {
    this.count = max(1, count);
    x = new float[this.count];
    depth = new float[this.count];
    rootY = new float[this.count];
    stemH = new float[this.count];
    headR = new float[this.count];
    phase = new float[this.count];
    jitter = new float[this.count];
    openness = new float[this.count];
    stiffness = new float[this.count];
    areaLever = new float[this.count];
    restAngle = new float[this.count];
    swayAngle = new float[this.count];
    swayVel = new float[this.count];
    tipAngle = new float[this.count];
    tipVel = new float[this.count];
    windLocal = new float[this.count];
    flutterPhase = new float[this.count];
    order = new int[this.count];
    liveX = new float[this.count];
    liveY = new float[this.count];
    gazeX = new float[this.count];
    gazeY = new float[this.count];
    blinkStart = new float[this.count];
    generateCache();
  }

  // Pre-calculate all flower positions, sizes, depth and phases (one-time cost)
  void generateCache() {
    for (int i = 0; i < count; i++) {
      float u = (i + 0.5f) / count;
      x[i] = map(u, 0, 1, -50f, WINDOW_WIDTH + 50f) + (noise(i * 2.7f, 1.3f) - 0.5f) * 30f;
      depth[i] = constrain(map(noise(i * 4.1f, 7.7f), 0.32f, 0.72f, 0.05f, 1f), 0.05f, 1f);
      float d = depth[i];
      rootY[i] = isNear(i) ? WINDOW_HEIGHT + 2f : lerp(HORIZON_Y, WINDOW_HEIGHT, d * d);
      stemH[i] = (0.14f + 0.66f * d) * WINDOW_HEIGHT * (0.72f + 0.4f * noise(i * 9.1f, 3.3f));
      headR[i] = (2.2f + 15f * d) * (0.78f + 0.55f * noise(i * 5.5f, 9.1f));
      if (isNear(i)) headR[i] *= NEAR_HEAD_SCALE;
      phase[i] = noise(i * 1.7f, 5.1f) * TWO_PI * 4f;
      jitter[i] = noise(i * 6.6f, 2.2f);
      openness[i] = 0.22f + 0.62f * d;
      stiffness[i] = STEM_STIFFNESS * random(0.8f, 1.2f);
      areaLever[i] = WIND_LEVER * lerp(0.3f, 1f, d);
      restAngle[i] = random(-REST_LEAN, REST_LEAN);
      swayAngle[i] = tipAngle[i] = restAngle[i];
      flutterPhase[i] = phase[i];
      liveX[i] = x[i];
      liveY[i] = rootY[i] - stemH[i];
      blinkStart[i] = -10f;
    }

    // Insertion sort by depth: runs once, on 180 items
    for (int i = 0; i < count; i++) {
      int j = i;
      while (j > 0 && depth[order[j - 1]] > depth[i]) {
        order[j] = order[j - 1];
        j--;
      }
      order[j] = i;
    }
  }

  boolean isNear(int i) {
    return depth[i] >= FLOWER_NEAR;
  }

  // Draw the whole field. Call under blendMode(BLEND): Java2D additive fills
  // over large areas are very slow, normal alpha blending is ~10x cheaper.
  // t: seconds, energy: bass 0..1, bloom: kick pulse 0..1, m: melt 0..1
  void drawFlowers(float t, float energy, float bloom, float m) {
    noStroke();
    boolean isCaught = t < caughtUntil;
    caught = approach(caught, isCaught ? 1f : 0f, easeFactor(isCaught ? 0.04f : 0.25f));
    gazeEase = easeFactor(isCaught ? 0.045f : 0.32f);

    for (int k = 0; k < count; k++) {
      int i = order[k];
      if (isNear(i)) drawNearFlower(i, t, energy, bloom, m);
      else drawFarFlower(i, t, energy, bloom, m);
    }
  }

  // Damped pendulums, semi-implicit Euler (stable far beyond the clamped dt).
  // The stem is driven by the wind; the tip chases the stem on its own spring.
  void updateSway(float seconds) {
    for (int i = 0; i < count; i++) {
      float w = wind.at(liveX[i]);
      windLocal[i] = w;

      float torque = w * areaLever[i]
        - stiffness[i] * (swayAngle[i] - restAngle[i]) - STEM_DAMPING * swayVel[i];
      swayVel[i] += torque * seconds;
      swayAngle[i] += swayVel[i] * seconds;

      float tipTorque = w * areaLever[i] * TIP_LEVER
        - TIP_STIFFNESS * (tipAngle[i] - swayAngle[i]) - TIP_DAMPING * tipVel[i];
      tipVel[i] += tipTorque * seconds;
      tipAngle[i] += tipVel[i] * seconds;

      flutterPhase[i] += TWO_PI * (FLUTTER_HZ + FLUTTER_HZ_GAIN * abs(w)) * seconds;
    }
  }

  // Lowest allowed y for a head of radius `extent`, so that it stays clear of
  // the title block. The limit ramps off at 45 degrees: no jump at the edge.
  private float clearOfHud(float hx, float hy, float extent) {
    float gap = max(0f, hx - extent - HUD_RIGHT);
    return max(hy, HUD_BOTTOM + extent - gap);
  }

  // Far flowers: a two-segment stem and one soft dot that melts into a drip
  private void drawFarFlower(int i, float t, float energy, float bloom, float m) {
    float d = depth[i];
    float r = headR[i] * (1f + 0.5f * bloom * (0.35f + 0.65f * d));
    float h = stemH[i] * (1f + 0.12f * energy * d) * (1f - 0.10f * m);
    float elbowX = x[i] + sin(swayAngle[i]) * h * STEM_ELBOW;
    float elbowY = rootY[i] - cos(swayAngle[i]) * h * STEM_ELBOW;
    float topX = elbowX + sin(tipAngle[i]) * h * (1f - STEM_ELBOW);
    float dotW = r * 1.7f * (1f - 0.18f * m);
    float dotH = r * 1.7f * (1f + 0.85f * m);
    // The drip hangs from the head but never crosses the horizon
    float topY = min(elbowY - cos(tipAngle[i]) * h * (1f - STEM_ELBOW), HORIZON_Y - dotH);
    liveX[i] = topX;
    liveY[i] = topY;

    fill(withAlpha(lerpColor(cStem, cBg, 0.45f - 0.5f * d), 34f + 70f * d));
    limb(x[i], rootY[i], elbowX, elbowY, 0.8f + 1.6f * d);
    limb(elbowX, elbowY, topX, topY, 0.8f + 1.6f * d);
    fill(withAlpha(lerpColor(cStem, headColor(i), 0.25f + 0.9f * d), 46f + 60f * d));
    ellipse(topX, topY + dotH * 0.32f * m, dotW, dotH);
  }

  // Near flowers: bowing stem, drooping petals, and an eye
  private void drawNearFlower(int i, float t, float energy, float bloom, float m) {
    float d = depth[i];
    float r = headR[i] * (1f + 0.28f * bloom);
    float h = stemH[i] * (1f + 0.10f * energy * d) * (1f - 0.09f * m);
    float side = jitter[i] > 0.5f ? 1f : -1f;
    float bow = side * m * (16f + 26f * d);
    float open = openness[i] * (0.80f + 0.40f * bloom + 0.25f * energy);

    // Root -> elbow -> head. The melt bow is added on top of the wind: the
    // elbow bulges away from the side the head droops to.
    float tilt = tipAngle[i];
    float elbowX = x[i] + sin(swayAngle[i]) * h * STEM_ELBOW - bow;
    float elbowY = rootY[i] - cos(swayAngle[i]) * h * STEM_ELBOW;
    float topX = elbowX + sin(tilt) * h * (1f - STEM_ELBOW) + 2f * bow;
    float topY = elbowY - cos(tilt) * h * (1f - STEM_ELBOW);
    // Reach of the longest petal, or of the eye while the petals are closed
    float extent = r * max(0.8f, open * (1.5f + 1.65f * m));
    topY = clearOfHud(topX, topY, extent);
    liveX[i] = topX;
    liveY[i] = topY;

    // Stem: a quadratic curve in STEM_LIMBS rects. With the elbow as control
    // point it leaves the root along the base segment and meets the head along
    // the tip segment, so the two-spring chain bends without a visible joint.
    float w = 1.0f + 2.2f * d;
    fill(withAlpha(lerpColor(cStem, cPollen, 0.12f * d), 70f + 60f * d));
    float ax = x[i], ay = rootY[i];
    for (int s = 1; s <= STEM_LIMBS; s++) {
      float u = s / (float) STEM_LIMBS;
      float v = 1f - u;
      float bx = v * v * x[i] + 2f * u * v * elbowX + u * u * topX;
      float by = v * v * rootY[i] + 2f * u * v * elbowY + u * u * topY;
      limb(ax, ay, bx, by, w);
      ax = bx;
      ay = by;
    }

    // Petals: they tilt with the head and flutter, each out of phase with the
    // next, harder and faster as the wind rises. Then gravity rotates each one
    // toward straight-down in proportion to how sideways it points, and
    // stretches the hanging ones
    float rot = phase[i] * 0.5f + t * 0.12f * (0.4f + jitter[i]) + tilt;
    float flutter = FLUTTER_ANGLE * min(1f, abs(windLocal[i]));
    color petal = petalColor(i);
    fill(withAlpha(petal, 175f + 50f * d));
    for (int p = 0; p < PETALS; p++) {
      float a = rot + TWO_PI * p / PETALS + flutter * sin(flutterPhase[i] + p * 2.4f);
      a += 1.05f * m * cos(a);
      float hang = max(0f, sin(a));
      float len = r * 1.25f * open * (1f + m * (0.25f + 1.15f * hang));
      float wid = r * 0.78f * open * (1f - 0.22f * m);
      float reach = r * 0.34f * open + len * 0.42f;
      float px = topX + cos(a) * reach;
      float py = topY + sin(a) * reach + r * 0.30f * m;
      pushMatrix();
      translate(px, min(py, HORIZON_Y - len * 0.5f));
      rotate(a);
      ellipse(0, 0, len, wid);
      popMatrix();
    }

    updateGaze(i, t, topX, topY);
    pushMatrix();
    translate(topX, topY + r * 0.16f * m);
    rotate(tilt);
    drawEye(i, t, tilt, r, petal, m);
    popMatrix();
  }

  // ==================== EYES ====================

  // Ease the gaze toward the anchor (caught looking), the mouse, or a slow
  // private wander. `mouseAttention` fades when the visitor holds still.
  private void updateGaze(int i, float t, float ex, float ey) {
    float tx, ty;
    if (t < caughtUntil) {
      float dx = anchor.location.x - ex;
      float dy = anchor.location.y - ey;
      float dist = max(1f, sqrt(dx * dx + dy * dy));
      tx = dx / dist;
      ty = dy / dist;
    } else {
      float pace = 0.35f + 0.4f * jitter[i];
      tx = 0.85f * sin(t * pace + phase[i]);
      ty = 0.55f * sin(t * pace * 0.73f + phase[i] * 1.7f);
      if (mouseAttention > 0.01f) {
        float dx = mouseX - ex;
        float dy = mouseY - ey;
        float dist = sqrt(dx * dx + dy * dy);
        // /(dist + 60): the pupil centres softly when the cursor is on the eye
        tx = lerp(tx, dx / (dist + 60f), mouseAttention);
        ty = lerp(ty, dy / (dist + 60f), mouseAttention);
      }
    }
    gazeX[i] = approach(gazeX[i], tx, gazeEase);
    gazeY[i] = approach(gazeY[i], ty, gazeEase);
  }

  // At most three ellipses. Open: sclera, iris, pupil. Nearly shut: petal
  // coloured lid, the remaining slit of sclera, one dark disc.
  // Drawn at the origin of the head's own frame, tilted by `tilt`; the gaze is
  // turned back by the same angle, so a swaying eye still looks at its target.
  private void drawEye(int i, float t, float tilt, float r, color petal, float m) {
    float lid = lidOpenness(i, t);
    float ew = r * EYE_SIZE * (1f + 0.10f * caught);
    float eh = ew * (0.80f + 0.14f * caught + 0.22f * m);
    float slit = eh * lid;
    float iris = ew * 0.56f;
    float c = cos(tilt), s = sin(tilt);
    float ix = (gazeX[i] * c + gazeY[i] * s) * (ew - iris) * 0.42f;
    float iy = (gazeY[i] * c - gazeX[i] * s) * max(0f, slit - iris) * 0.42f;
    boolean nearlyShut = lid < 0.6f;

    if (nearlyShut) {
      fill(withAlpha(lerpColor(petal, cInk, 0.16f), 235f));
      ellipse(0, 0, ew * 1.04f, eh * 1.04f);
      if (lid < 0.06f) return;
    }
    fill(withAlpha(cPollen, 240f));
    ellipse(0, 0, ew, slit);

    color irisCol = jitter[i] > 0.5f ? cCool : lerpColor(cCool, cStem, 0.55f);
    fill(withAlpha(nearlyShut ? lerpColor(irisCol, cInk, 0.6f) : irisCol, 245f));
    ellipse(ix, iy, iris, min(iris, slit * 0.94f));
    if (nearlyShut) return;

    float pupil = iris * (0.56f - 0.16f * caught + 0.14f * kickPulse);
    fill(withAlpha(cInk, 250f));
    ellipse(ix, iy, pupil, min(pupil, slit * 0.9f));
  }

  // Snare blink: the whole field, rippling slightly from flower to flower
  void blinkAll(float t) {
    for (int i = 0; i < count; i++) {
      if (t - blinkStart[i] > BLINK_COOLDOWN) blinkStart[i] = t + 0.12f * jitter[i];
    }
  }

  // Being caught cancels blinks: every eye is wide open for the stare
  void openAll() {
    for (int i = 0; i < count; i++) blinkStart[i] = -10f;
  }

  // 1 = open, 0 = shut. Fast close, short hold, slow open.
  private float lidOpenness(int i, float t) {
    float age = t - blinkStart[i];
    if (age <= 0f) return 1f;
    if (age < BLINK_CLOSE) return 1f - age / BLINK_CLOSE;
    age -= BLINK_CLOSE + BLINK_HOLD;
    if (age <= 0f) return 0f;
    if (age >= BLINK_OPEN) return 1f;
    float u = age / BLINK_OPEN;
    return u * u * (3f - 2f * u);
  }

  // ==================== EMISSION HELPERS ====================

  int randomIndex() {
    return (int) random(count);
  }

  int randomNearIndex() {
    // `order` is sorted by depth, so near flowers are its tail
    int k = count - 1 - (int) random(count * 0.12f);
    return order[max(0, k)];
  }

  float headX(int i) {
    return liveX[constrain(i, 0, count - 1)];
  }

  float headY(int i) {
    return liveY[constrain(i, 0, count - 1)];
  }

  color headColor(int i) {
    int k = constrain(i, 0, count - 1);
    return lerpColor(cCore, cPollen, jitter[k] * 0.35f);
  }

  // Two species share the field: core-coloured and hot-coloured petals
  color petalColor(int i) {
    return lerpColor(cCore, cHot, phase[i] % 1f > 0.5f ? 0.88f : 0.10f);
  }
}

// A straight limb from (x0, y0) to (x1, y1): one rotated rect. Stroked lines
// and beginShape() are 10-40x slower than rect/ellipse in Java2D.
void limb(float x0, float y0, float x1, float y1, float w) {
  float dx = x1 - x0;
  float dy = y1 - y0;
  pushMatrix();
  translate(x0, y0);
  rotate(atan2(dy, dx));
  rect(0, -w * 0.5f, sqrt(dx * dx + dy * dy), w);
  popMatrix();
}
