import ddf.minim.*;
import ddf.minim.analysis.*;
import ddf.minim.signals.*;
import ddf.minim.effects.*;

// ==================== CONSTANTS ====================
// Window and rendering
final int WINDOW_WIDTH = 900;
final int WINDOW_HEIGHT = 500;
final int BACKGROUND_COLOR = 51;

// Particles
final int NUM_PARTICLES = 600;
final int LIFESPAN = 120;
final float PARTICLE_SIZE = 0.4;

// Physics parameters
final float PARTICLE_FRICTION = 0.1;
final float PARTICLE_ATTRACTION_STRENGTH = 500f;
final float PARTICLE_MIN_DISTANCE = 50f;

// Audio parameters
final int BEAT_SENSITIVITY = 10;
final float FFT_SCALE = 1.2;

// Colors
final int ALPHA_VALUE = 150;
final color COLOR_GREENISH = color(250, 250, 255, ALPHA_VALUE - 110);
final color COLOR_YELLOWISH = color(190, 190, 100, ALPHA_VALUE);
final color COLOR_YELLOW = color(255, 204, 0);

// Beat animation
final int BEAT_TEXT_SIZE_NORMAL = 16;
final int BEAT_TEXT_SIZE_MAX = 32;
final float BEAT_DECAY_KICK = 0.85;
final float BEAT_DECAY_SNARE = 0.99;
final float BEAT_DECAY_HAT = 0.99;
final float BEAT_DECAY_SPHERE = 0.99;
final float ALPHA_DECAY = 0.97;
final int BEAT_ALPHA_MAX = 200;
final int BEAT_ALPHA_NORMAL = 150;

// Flowers
final int NUM_FLOWERS = 400;
final float FLOWER_CORE_RADIUS = 10.0;
final float FLOWER_STEM_SIZE = 20.5;
final float FLOWER_STEM_SCALE = 3f;
final float FLOWER_CORE_SCALE = 2f;
final float FLOWER_STEM_HEIGHT_MIN = 1.0;
final float FLOWER_STEM_HEIGHT_MAX = 5.8;

// ====================================================

Minim minimObject;
AudioPlayer player;
AudioInput input;
AudioOutput out;
FFT fft;
SquareWave square;
LowPassSP lowpass;
BeatDetect beat;
BeatListener bl;

float kickSize, snareSize, hatSize, sphereSize, alphaSize;

ArrayList particles;
ParticleGenerator particleGenerator;


boolean isStopped = false;

Particle a;
Flower flower = new Flower();
/////////// -------------   Setup and initialization --- ///////////////
void setup() {
  size(WINDOW_WIDTH, WINDOW_HEIGHT);
  background(BACKGROUND_COLOR);
  smooth();
  
  particles = new ArrayList();
  a = new Particle();
  a.location = new PVector(window_width/2f + 100, window_height/2f);
  a.fixed = true;
  a.mass = 5.0;
  particles.add(a);
  particleGenerator = new ParticleGenerator(particles, a);
  soundController.initialize();
}



void startSound(){
  minimObject = new Minim(this);
  player = minimObject.loadFile("Audio/09 - High Low Middle.mp3");
  isStopped  = false;
  input = minimObject.getLineIn();  
  player.play();
}

void startBeatDetection() {
 beat = new BeatDetect(player.bufferSize(), player.sampleRate());
 beat.setSensitivity(BEAT_SENSITIVITY);  
 kickSize = snareSize = hatSize = sphereSize = BEAT_TEXT_SIZE_NORMAL;
 alphaSize = BEAT_ALPHA_MAX;
  bl = new BeatListener(beat, player);
  textFont(createFont("akaDylanPlain", BEAT_TEXT_SIZE_NORMAL));
  textAlign(CENTER);
  
  String[] fontList = PFont.list();

}

void startFFT() {
  fft = new FFT(player.bufferSize(), player.sampleRate());
  out = minimObject.getLineOut(Minim.STEREO, 512);
}
void stop() {
  if (!isStopped) {
    isStopped = true;
    player.close();
    input.close();
    minimObject.stop();
  }
}

///////////////// --------------  Draw functions -------------/////

void draw() {
  background(BACKGROUND_COLOR);
  stroke(255, 150, 0);
  fill(COLOR_YELLOW);

   flower.draw_flowers();
   particleGenerator.draw_particles(particles);
   fftAnalysis();
   drawBeatDetection();

}


void fftAnalysis() {
  fft.forward(player.mix);
  stroke(255, 0, 0, 128);
  for (int i = 0; i < fft.specSize(); i++)
    line(i + 100, WINDOW_HEIGHT, i + 100, WINDOW_HEIGHT - fft.getBand(i) * FFT_SCALE);
  stroke(255);
}

void drawBeatDetection(){
  fill(255);
  if ( beat.isKick() ) kickSize = 32;
  if ( beat.isSnare() ) snareSize = 32;
  if ( beat.isHat() ) {hatSize = 32; alphaSize = 150;}
  
  if (beat.isOnset(2) ) sphereSize = 32;
  
  fill(0,constrain (140 * 0.9 ,140,  250), 0, alphaSize);
  textSize(kickSize);
  text("KICK", width/4, height/2);
  
  textSize(snareSize);
  fill(0,0,constrain (140 * 0.9 ,140,  250), alphaSize);
  text("SNARE", width/2, height/2);
  
  fill(constrain (140 * 0.9 ,140,  250), 0, 0, alphaSize); 
  textSize(hatSize);
  text("HAT", 3*width/4, height/2);
  
  fill (240, 30, 0, 130);
  ellipse (100, 100, sphereSize, sphereSize);
  
  kickSize = constrain(kickSize * 0.85, 16, 32);
  snareSize = constrain(snareSize * 0.99, 16, 32);
  hatSize = constrain(hatSize * 0.99, 16, 32);
  
  alphaSize = constrain (alphaSize * .97, 0, 150);
  sphereSize = constrain (sphereSize* 0.99, 16, 32);
}

void keyPressed() {
  if (keyCode == ENTER) stop();
  if (keyCode == BACKSPACE) startSound();
}

void mouseDragged() {
  particles.add(new Particle());
}


