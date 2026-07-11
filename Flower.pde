// Renders procedurally generated flowers using Perlin noise
// Performance: caches flower positions to avoid recalculating every frame
// Flexibility: all visual properties can be parameterized
class Flower {
  private ArrayList<Float> cachedPositions;
  private ArrayList<Float> cachedStemSizes;
  private boolean cached = false;

  // Visual configuration
  private color stemColor;
  private color coreColor;
  private float stemThickness;
  private float stemBaseSize;
  private float coreRadiusBase;
  private float stemScaleFactor;
  private float coreScaleFactor;
  private int windowHeight;
  private int flowerCount;

  // Constructor with default visual style
  Flower() {
    this(COLOR_GREENISH, COLOR_YELLOWISH, 2f, FLOWER_STEM_SIZE, FLOWER_CORE_RADIUS,
         FLOWER_STEM_SCALE, FLOWER_CORE_SCALE, WINDOW_HEIGHT, NUM_FLOWERS);
  }

  // Constructor with custom visual parameters
  Flower(color stemColor, color coreColor, float stemThickness, float stemBaseSize,
         float coreRadiusBase, float stemScaleFactor, float coreScaleFactor,
         int windowHeight, int flowerCount) {
    this.stemColor = stemColor;
    this.coreColor = coreColor;
    this.stemThickness = stemThickness;
    this.stemBaseSize = stemBaseSize;
    this.coreRadiusBase = coreRadiusBase;
    this.stemScaleFactor = stemScaleFactor;
    this.coreScaleFactor = coreScaleFactor;
    this.windowHeight = windowHeight;
    this.flowerCount = flowerCount;

    cachedPositions = new ArrayList<Float>();
    cachedStemSizes = new ArrayList<Float>();
    generateCache();
  }

  // Pre-calculate all flower positions and stem sizes (one-time cost)
  private void generateCache() {
    cachedPositions.clear();
    cachedStemSizes.clear();
    for (int i = 0; i < flowerCount; i++) {
      float position_x = noise(i) * 2000 - 600;
      float stem_size = noise(position_x) * stemScaleFactor * stemBaseSize;
      cachedPositions.add(position_x);
      cachedStemSizes.add(stem_size);
    }
    cached = true;
  }

  // Draw a single stem (vertical line from bottom to top)
  // Parameters allow customization of appearance
  void drawStem(float x_start, float line_height) {
    stroke(stemColor);
    strokeWeight(stemThickness);
    line(x_start, windowHeight, x_start, windowHeight - line_height);
  }

  // Draw a single core (ellipse at top of stem)
  // Parameters allow customization of appearance
  void drawCore(float stem_x, float top_of_stem) {
    noStroke();
    fill(coreColor);
    float scaled_radius = noise(stem_x + 0.5) * coreScaleFactor * coreRadiusBase;
    ellipse(stem_x, windowHeight - top_of_stem, scaled_radius, coreRadiusBase);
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

  // Setters for runtime customization
  void setStemColor(color c) { stemColor = c; }
  void setCoreColor(color c) { coreColor = c; }
  void setStemThickness(float t) { stemThickness = t; }
  void setFlowerCount(int count) {
    if (count != flowerCount) {
      flowerCount = count;
      cached = false;  // Regenerate cache with new count
    }
  }
}
