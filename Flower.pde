// Renders procedurally generated flowers using Perlin noise
class Flower {
  Flower() {
  }

  // Draw a single stem (vertical line from bottom to top)
  void drawStem(float x_start, float line_height) {
    stroke(COLOR_GREENISH);
    strokeWeight(2);
    float scaled_height = random(FLOWER_STEM_HEIGHT_MIN, FLOWER_STEM_HEIGHT_MAX) * line_height;
    line(x_start, WINDOW_HEIGHT, x_start, WINDOW_HEIGHT - line_height);
  }

  // Draw a single core (ellipse at top of stem)
  void drawCore(float stem_x, float top_of_stem) {
    noStroke();
    fill(COLOR_YELLOWISH);
    float scaled_radius = noise(stem_x + 0.5) * FLOWER_CORE_SCALE * FLOWER_CORE_RADIUS;
    ellipse(stem_x, WINDOW_HEIGHT - top_of_stem, scaled_radius, FLOWER_CORE_RADIUS);
  }

  // Draw one complete flower (stem + core)
  void drawFlower(float position_x) {
    float scaled_stem_size = noise(position_x) * FLOWER_STEM_SCALE * FLOWER_STEM_SIZE;
    drawStem(position_x, scaled_stem_size);
    drawCore(position_x, scaled_stem_size);
  }

  // Draw all flowers in the scene
  void drawFlowers() {
    for (int i = 0; i < NUM_FLOWERS; i++) {
      float random_x = random(0.0, 950.0);
      drawFlower(noise(i) * 2000 - 600);
    }
  }
}
