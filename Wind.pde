// The wind field W(x, t), in signed units: + blows right, 1 is a full gust.
// Two layers: a slow breeze whose direction wanders, with eddies riding on it,
// and one gust at a time - a wavefront that crosses the garden in under a second
// with a steep face and a long tail. The field only pushes; how a flower moves
// is decided by its own springs (see Flower.updateSway).
class Wind {
  float prevailing;       // -1..1, wandering direction and force of the breeze
  private float eddyDrift = 100f;

  // The current gust; strength 0 = none. GUST_COOLDOWN outlasts any crossing,
  // so two gusts never overlap.
  private float gustFront, gustSpeed, gustStrength = 0;
  private int gustDir = 1;
  private float lastGustAt = 0;
  private float autoGustAt = random(AUTO_GUST_MIN, AUTO_GUST_MAX);

  // onset: strength 0..1 of a mid/treble onset heard this frame, 0 = none
  void update(float seconds, float onset) {
    prevailing = constrain((noise(clock * 0.06f, 41.7f) - 0.5f) * 5f, -1f, 1f);
    eddyDrift += prevailing * 0.5f * seconds;

    if (gustStrength > 0f) {
      gustFront += gustDir * gustSpeed * seconds;
      float beyond = gustDir > 0 ? gustFront - WINDOW_WIDTH : -gustFront;
      if (beyond > 2.5f * GUST_TAIL) gustStrength = 0f;
    }

    if (onset > 0f && clock - lastGustAt > GUST_COOLDOWN) startGust(lerp(0.6f, 1f, onset));
    else if (clock > autoGustAt && level < CALM_LEVEL) startGust(random(0.5f, 0.8f));
  }

  private void startGust(float strength) {
    // Most gusts come from where the breeze comes from
    gustDir = random(-1f, 1f) < prevailing ? 1 : -1;
    gustStrength = strength;
    gustSpeed = lerp(GUST_SPEED_MIN, GUST_SPEED_MAX, strength);
    gustFront = gustDir > 0 ? -1.5f * GUST_LEAD : WINDOW_WIDTH + 1.5f * GUST_LEAD;
    lastGustAt = clock;
    autoGustAt = clock + random(AUTO_GUST_MIN, AUTO_GUST_MAX);
    if (debugMode) println("gust t=" + (millis() / 1000.0) + " dir=" + (gustDir > 0 ? "+1" : "-1")
      + " strength=" + round(strength * 100f) / 100f);
  }

  float at(float x) {
    float eddy = (noise(x * 0.0045f - eddyDrift, clock * 0.25f) - 0.5f) * 2f;
    float w = BASE_WIND * prevailing + EDDY_WIND * eddy;
    if (gustStrength > 0f) {
      float behind = (gustFront - x) * gustDir;        // > 0 once the front has passed
      float u = behind / (behind > 0f ? GUST_TAIL : GUST_LEAD);
      w += gustDir * gustStrength * exp(-u * u);
    }
    return w;
  }
}
