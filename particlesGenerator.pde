class ParticleGenerator {
  // References to shared state
  ArrayList particles;    // List of all active particles (shared with main sketch)
  Particle a;             // Reference to anchor particle (shared with main sketch)
  
ParticleGenerator(ArrayList particles, Particle particle) {
  this.particles = particles;
  this.a = particle;
}

// Update and render all particles each frame
void drawParticles(ArrayList particles) {
  // Create new particle at mouse if it moved significantly
  if (abs(mouseX - pmouseX) > 0.0001)
    particles.add(new Particle());

  // Physics update: apply forces and update state
  for (int i = particles.size() - 1; i >= 0; i--) {
    Particle p = (Particle) particles.get(i);

    // 1. Dissipative force (friction): removes kinetic energy
    //    Magnitude proportional to velocity, opposing direction
    //    Effect: particles slow down over time
    p.applyDissipativeForce(p, PARTICLE_FRICTION);

    // 2. Attractive force (gravity-like): pulls toward anchor particle
    //    Magnitude inversely proportional to distance squared
    //    Effect: particles orbit/spiral toward center point
    p.applyAttractiveForce(this.a, p, PARTICLE_ATTRACTION_STRENGTH, PARTICLE_MIN_DISTANCE);

    // Update particle state (velocity, position) and render
    if (!p.exist())
      particles.remove(i);
  }
}




}
