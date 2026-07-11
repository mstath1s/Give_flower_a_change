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

  // Update physics and remove dead particles
  for (int i = particles.size() - 1; i >= 0; i--) {
    Particle p = (Particle) particles.get(i);
    p.applyDissipativeForce(p, PARTICLE_FRICTION);
    p.applyAttractiveForce(this.a, p, PARTICLE_ATTRACTION_STRENGTH, PARTICLE_MIN_DISTANCE);
    if (!p.exist())
      particles.remove(i);
  }
}




}
