class ParticleGenerator {
  // References to shared state
  ArrayList particles;    // List of all active particles (shared with main sketch)
  Particle a;             // Reference to anchor particle (shared with main sketch)

  // Configuration: physics parameters (can be modified at runtime)
  float friction;
  float attractionStrength;
  float minDistance;
  float mouseSensitivity;  // Threshold for creating particles on mouse movement

  // Constructor with default configuration
  ParticleGenerator(ArrayList particles, Particle particle) {
    this(particles, particle, PARTICLE_FRICTION, PARTICLE_ATTRACTION_STRENGTH,
         PARTICLE_MIN_DISTANCE, 0.0001);
  }

  // Constructor with custom configuration
  ParticleGenerator(ArrayList particles, Particle particle, float friction,
                    float attractionStrength, float minDistance, float mouseSensitivity) {
    this.particles = particles;
    this.a = particle;
    this.friction = friction;
    this.attractionStrength = attractionStrength;
    this.minDistance = minDistance;
    this.mouseSensitivity = mouseSensitivity;
  }

  // Update and render all particles each frame
  void drawParticles(ArrayList particles) {
    // Create new particle at mouse if it moved significantly
    if (abs(mouseX - pmouseX) > mouseSensitivity)
      particles.add(new Particle());

    // Physics update: apply forces and update state
    for (int i = particles.size() - 1; i >= 0; i--) {
      Particle p = (Particle) particles.get(i);

      // 1. Dissipative force (friction): removes kinetic energy
      //    Magnitude proportional to velocity, opposing direction
      //    Effect: particles slow down over time
      p.applyDissipativeForce(p, friction);

      // 2. Attractive force (gravity-like): pulls toward anchor particle
      //    Magnitude inversely proportional to distance squared
      //    Effect: particles orbit/spiral toward center point
      p.applyAttractiveForce(this.a, p, attractionStrength, minDistance);

      // Update particle state (velocity, position) and render
      if (!p.exist())
        particles.remove(i);
    }
  }

  // Setters for runtime configuration (allows tuning without restarting)
  void setFriction(float f) {
    friction = f;
  }

  void setAttractionStrength(float s) {
    attractionStrength = s;
  }

  void setMinDistance(float d) {
    minDistance = d;
  }

  void setMouseSensitivity(float s) {
    mouseSensitivity = s;
  }

  // Getters for reading current configuration
  float getFriction() {
    return friction;
  }

  float getAttractionStrength() {
    return attractionStrength;
  }

  float getMinDistance() {
    return minDistance;
  }

  float getMouseSensitivity() {
    return mouseSensitivity;
  }
}
