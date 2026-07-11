// Renders procedurally generated flowers using Perlin noise
// Performance: caches flower positions to avoid recalculating every frame
class Flower {
  private ArrayList<Float> cachedPositions;
  private ArrayList<Float> cachedStemSizes;
  private boolean cached = false;

  Flower() {
    cachedPositions = new ArrayList<Float>();
    cachedStemSizes = new ArrayList<Float>();
    generateCache();
  }

  // Pre-calculate all flower positions and stem sizes (one-time cost)
  private void generateCache() {
    cachedPositions.clear();
    cachedStemSizes.clear();
    for (int i = 0; i < NUM_FLOWERS; i++) {
      float position_x = noise(i) * 2000 - 600;
      float stem_size = noise(position_x) * FLOWER_STEM_SCALE * FLOWER_STEM_SIZE;
      cachedPositions.add(position_x);
      cachedStemSizes.add(stem_size);
    }
    cached = true;
  }

  // Draw a single stem (vertical line from bottom to top)
  void drawStem(float x_start, float line_height) {
    stroke(COLOR_GREENISH);
    strokeWeight(2);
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
  void drawFlower(float position_x, float stem_size) {
    drawStem(position_x, stem_size);
    drawCore(position_x, stem_size);
  }

  // Draw all flowers in the scene (uses cached positions)
  void drawFlowers() {
    if (!cached) generateCache();
    for (int i = 0; i < cachedPositions.size(); i++) {
      drawFlower(cachedPositions.get(i), cachedStemSizes.get(i));
    }
  }
}
