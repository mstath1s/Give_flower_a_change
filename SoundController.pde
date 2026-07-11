class SoundController {
  // Audio objects
  private Minim minim;
  private AudioPlayer player;
  private AudioInput input;
  private AudioOutput out;
  private FFT fft;
  private BeatDetect beat;
  private BeatListener beatListener;

  private boolean isPlaying = false;
  private PApplet parent;

  SoundController(PApplet parent) {
    this.parent = parent;
  }

  void initialize() {
    if (isPlaying) return;
    startSound();
    startFFT();
    startBeatDetection();
    isPlaying = true;
  }

  private void startSound() {
    minim = new Minim(parent);
    player = minim.loadFile(AUDIO_FILE);
    input = minim.getLineIn();
    player.play();
  }

  private void startFFT() {
    fft = new FFT(player.bufferSize(), player.sampleRate());
    out = minim.getLineOut(Minim.STEREO, 512);
  }

  private void startBeatDetection() {
    beat = new BeatDetect(player.bufferSize(), player.sampleRate());
    beat.setSensitivity(BEAT_SENSITIVITY);
    beatListener = new BeatListener(beat, player);
    textFont(createFont("akaDylanPlain", BEAT_TEXT_SIZE_NORMAL));
  }

  void stop() {
    if (!isPlaying) return;
    isPlaying = false;
    if (player != null) player.close();
    if (input != null) input.close();
    if (minim != null) minim.stop();
  }

  // Getters for accessing audio data
  public FFT getFFT() {
    return fft;
  }

  public BeatDetect getBeat() {
    return beat;
  }

  public AudioPlayer getPlayer() {
    return player;
  }

  public boolean isPlaying() {
    return isPlaying;
  }

  // FFT Analysis: separate logic from rendering
  // Updates FFT data from current audio buffer
  void updateFFTAnalysis() {
    if (fft == null || player == null) return;
    fft.forward(player.mix);
  }

  // Get frequency band value for visualization
  float getFrequencyBand(int index) {
    if (fft == null) return 0;
    return fft.getBand(index);
  }

  // Get FFT spec size (number of frequency bands)
  int getFFTSpecSize() {
    if (fft == null) return 0;
    return fft.specSize();
  }

  // Beat Detection: separate logic from rendering
  // Query beat state (pure data, no side effects)
  boolean isKickDetected() {
    return beat != null && beat.isKick();
  }

  boolean isSnareDetected() {
    return beat != null && beat.isSnare();
  }

  boolean isHatDetected() {
    return beat != null && beat.isHat();
  }

  boolean isOnsetDetected(int threshold) {
    return beat != null && beat.isOnset(threshold);
  }
}
  
