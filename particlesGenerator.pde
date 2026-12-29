// Manages the pollen swarm: spawning (flower heads, mouse), forces
// (flow field, wind, anchor attraction, shockwaves, treble shimmer) and rendering.
// Strong kicks turn some of the pollen being born into honey.
class ParticleGenerator {
  // References to shared state
  ArrayList<Particle> particles;  // All active particles (shared with main sketch)
  Particle a;                     // Anchor particle (shared with main sketch)

  // Configuration: physics parameters (can be modified at runtime)
  float friction;
  float attractionStrength;
  float minDistance;
  float flowStrength;             // Curl-noise steering force
  float flowTime;                 // Slowly advancing 3rd noise axis
  int honeyDue = 0;               // How many of the next head-born motes are honey

  ParticleGenerator(ArrayList<Particle> particles, Particle particle) {
    this.particles = particles;
    this.a = particle;
    this.friction = PARTICLE_FRICTION;
    this.attractionStrength = PARTICLE_ATTRACTION_STRENGTH;
    this.minDistance = PARTICLE_MIN_DISTANCE;
    this.flowStrength = FLOW_STRENGTH;
    this.flowTime = 0;
  }

  // Spawn, simulate and draw all particles for one frame
  void update() {
    flowTime += 0.004f;

    // 1. Ambient pollen: motes rise from random flower heads,
    //    faster when the music is loud
    int spawn = POLLEN_PER_FRAME + (int)(level * 9f);
    for (int i = 0; i < spawn && particles.size() < PARTICLE_BUDGET; i++) {
      int k = flower.randomIndex();
      Particle p = new Particle(flower.headX(k) + random(-4f, 4f),
        flower.headY(k) + random(-4f, 4f), flower.headColor(k));
      p.velocity.set(random(-0.4f, 0.4f), random(-1.2f, -0.2f));
      p.decay = random(0.0025f, 0.0045f);
      if (honeyDue > 0) {
        // Honey wells up under the eyes of the near flowers
        honeyDue--;
        k = flower.randomNearIndex();
        p.location.set(flower.headX(k) + random(-5f, 5f), flower.headY(k) + flower.headR[k] * 0.5f);
        p.makeHoney();
      }
      particles.add(p);
    }

    // 2. Mouse drag trail
    if (mousePressed && dist(mouseX, mouseY, pmouseX, pmouseY) > 1.5f
        && particles.size() < PARTICLE_BUDGET) {
      Particle p = new Particle(mouseX, mouseY, cPollen);
      p.velocity.set(mouseX - pmouseX, mouseY - pmouseY);
      p.decay = random(0.004f, 0.007f);
      p.size = random(1.6f, 3.2f);
      particles.add(p);
    }

    // 3. Forces + integrate + render (reverse loop so removal is safe)
    for (int i = particles.size() - 1; i >= 0; i--) {
      Particle p = particles.get(i);
      if (p.fixed) {
        p.update(friction);
        continue;
      }

      float w = wind.at(p.location.x);
      if (p.honey) {
        p.applyHoneyGravity(HONEY_GRAVITY, w);
      } else {
        p.applyWind(w, POLLEN_WIND);
        applyPollenForces(p);
      }

      p.update(friction);

      if (p.life <= 0f || p.location.x < -60f || p.location.x > WINDOW_WIDTH + 60f
          || p.location.y < -60f || p.location.y > WINDOW_HEIGHT + 60f) {
        particles.remove(i);
      } else {
        p.display();
      }
    }
  }

  // Pollen drifts: curl-noise flow, anchor pull, treble shimmer, shockwaves
  private void applyPollenForces(Particle p) {
    p.applyFlowField(flowTime, flowStrength * (0.35f + 1.3f * level));
    p.applyAttractiveForce(a, p, attractionStrength * (0.8f + 0.7f * bass), minDistance);

    // High-frequency shimmer
    if (treble > 0.02f) {
      p.velocity.x += random(-1f, 1f) * treble * 0.8f;
      p.velocity.y += random(-1f, 1f) * treble * 0.8f;
    }

    // Shockwave pushes
    for (int w = 0; w < waves.size(); w++) {
      waves.get(w).applyTo(p);
    }
  }

  // Setters for runtime configuration
  void setFriction(float f) { friction = f; }
  void setAttractionStrength(float s) { attractionStrength = s; }
  void setMinDistance(float d) { minDistance = d; }
  void setFlowStrength(float s) { flowStrength = s; }

  float getFriction() { return friction; }
  float getAttractionStrength() { return attractionStrength; }
  float getMinDistance() { return minDistance; }
  float getFlowStrength() { return flowStrength; }
}
