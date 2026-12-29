// A single glowing mote of pollen.
// Physics: velocity-integrated with acceleration forces (attraction to the
// anchor, curl-noise flow, shockwave pushes). Rendering: additive trail line
// plus a two-layer glow dot; brightness follows the remaining life.
class Particle {
  // Physics state
  PVector location;       // Position in 2D space
  PVector velocity;       // Current velocity vector
  PVector acceleration;   // Accumulated acceleration (cleared each frame)
  PVector prev;           // Previous position (for the trail line)
  float mass;             // Mass affects how much forces accelerate this particle

  // Visual properties
  color col;              // Color of this particle
  float size;             // Core dot diameter
  float life;             // 1.0 -> 0.0; particle dies at 0
  float decay;            // Life lost per frame (smaller = longer-lived)

  // State flags
  boolean fixed;          // If true, particle cannot move (anchor particle)
  int age;                // Number of frames this particle has existed

  Particle(float x, float y, color c) {
    location = new PVector(x, y);
    prev = new PVector(x, y);
    velocity = new PVector(0, 0);
    acceleration = new PVector(0, 0);
    mass = 1f;
    col = c;
    size = random(1.2f, 2.8f);
    life = 1f;
    decay = random(0.0025f, 0.0045f);
    fixed = false;
    age = 0;
  }

  // Legacy constructor: spawn at the mouse with the mouse velocity
  Particle() {
    this(mouseX, mouseY, cPollen);
    velocity.set(mouseX - pmouseX, mouseY - pmouseY);
  }

  // Apply a force to this particle (F = ma, so a = F/m)
  void applyForce(PVector force) {
    acceleration.add(PVector.div(force, mass));
  }

  // Curl-noise flow field: steer along the curl of a slowly evolving
  // Perlin potential so motes drift in organic streams without converging.
  void applyFlowField(float t, float strength) {
    float s = 0.0028f;
    float off = 20f;
    float n1 = noise(location.x * s, (location.y + off) * s, t);
    float n2 = noise(location.x * s, (location.y - off) * s, t);
    float n3 = noise((location.x + off) * s, location.y * s, t);
    float n4 = noise((location.x - off) * s, location.y * s, t);
    float vx = n1 - n2;
    float vy = -(n3 - n4);
    float m = sqrt(vx * vx + vy * vy);
    if (m < 1e-7f) return;
    vx = vx / m * strength;
    vy = vy / m * strength;
    acceleration.x += vx / mass;
    acceleration.y += vy / mass;
  }

  // Attractive force toward the anchor (inverse-square, clamped distance)
  void applyAttractiveForce(Particle center, Particle target, float strength, float minDistance) {
    PVector direction = PVector.sub(center.location, target.location);
    float distance = direction.mag();
    if (distance < minDistance) distance = minDistance;  // Clamp to prevent explosion
    direction.normalize();
    float force = (strength * center.mass * target.mass) / (distance * distance);
    direction.mult(force);
    if (!target.fixed) target.applyForce(direction);
  }

  // Integrate forces, apply friction, advance life
  void update(float friction) {
    prev.set(location);
    velocity.add(acceleration);
    velocity.mult(1f - friction);
    location.add(velocity);
    acceleration.mult(0);
    life -= decay;
    age++;
  }

  // Draw the mote: one soft filled dot. The persistent canvas (trail veil)
  // turns successive frames into light trails, so no line is needed.
  void display() {
    float a = 255f * constrain(life, 0f, 1f);
    if (age < 12) a *= age / 12f;      // fade in
    noStroke();
    fill(withAlpha(col, a * 0.85f));
    ellipse(location.x, location.y, size * 1.9f, size * 1.9f);
  }
}
