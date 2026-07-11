class Particle {
  // Physics state
  PVector location;       // Position in 2D space
  PVector velocity;       // Current velocity vector
  PVector acceleration;   // Accumulated acceleration (cleared each frame)
  float mass;             // Mass affects how much forces accelerate this particle

  // Visual properties
  color col;              // Color of this particle
  PVector particle_size;  // Width and height of particle when rendered

  // State flags
  boolean fixed;          // If true, particle cannot move (anchor particle)
  int age;                // Number of frames this particle has existed

   Particle(){
     location = new PVector (mouseX, mouseY);
     velocity = new PVector(mouseX - pmouseX, mouseY - pmouseY);
     acceleration = new PVector (0,0,0);
     age = 0;
     particle_size = new PVector (5, 5);
     col = color(random(140, 200),random (100, 150),0,150);
     mass = 1f;
     
     fixed = false;
    
  }

  boolean exist()
  {
    
    if(fixed) fill (255, 0 ,0 );
    
    velocity.add(acceleration);
    location.add(velocity);
   // col =color( noise (20) * 200, 0, noise(10) *199, 180 );
    fill (col);
    ellipse(location.x, location.y, particle_size.x, particle_size.y);
    if(abs(velocity.x) <0.001 && abs(velocity.y) < 0.001 )
     return false;
    else 
      {
        age++;
        acceleration.mult(0);      
        return true;
      }
  }
  
  // Apply a force to this particle (F = ma, so a = F/m)
  void applyForce(PVector force) {
    acceleration.add(PVector.div(force, mass));
  }

  // Apply dissipative force (friction/air resistance)
  // Removes kinetic energy proportional to velocity
  // friction = 0.1 means lose 10% velocity per frame
  void applyDissipativeForce(Particle p, float friction) {
    PVector f = PVector.mult(p.velocity, -friction);
    p.applyForce(f);
  }

  // Apply attractive force between two particles (gravity-like)
  // Uses inverse-square law: F = (strength * m1 * m2) / distance^2
  // Parameters:
  //   a: source particle (usually anchor/center)
  //   b: target particle (usually this particle)
  //   strength: controls magnitude of attraction (500 is moderate)
  //   minDistance: clamps minimum distance to prevent singularity
  void applyAttractiveForce(Particle a, Particle b, float strength, float minDistance) {
    PVector direction = PVector.sub(a.location, b.location);
    float distance = direction.mag();
    if (distance < minDistance) distance = minDistance;  // Clamp to prevent explosion
    direction.normalize();
    float force = (strength * a.mass * b.mass) / (distance * distance);
    direction.mult(force);
    if (!b.fixed) b.applyForce(direction);
    if (!a.fixed) {
      direction.mult(-1f);
      a.applyForce(direction);
    }
  }

}
