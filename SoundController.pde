// Audio engine wrapper: Minim playback, log-spaced FFT bands, beat detection.
// All analysis is exposed as plain data; the sketch decides how to draw it.
class SoundController {
  // Audio objects
  private Minim minim;
  private AudioPlayer player;
  private FFT fft;
  private BeatDetect beat;
  private BeatListener beatListener;

  private boolean isPlaying = false;
  private PApplet parent;

  // Analysis results (0..1 after smoothing)
  private float[] bandEnergy = new float[NUM_BANDS];
  private float[] bandPeak = new float[NUM_BANDS];   // auto-gain per band
  private float bass = 0, mid = 0, treble = 0, level = 0;

  // Mid/treble onset detector (spectral flux), used to trigger gusts
  private float[] bandPrev = new float[NUM_BANDS];
  private float fluxMean = 0;                        // running average of the flux
  private float gustOnset = 0;

  SoundController(PApplet parent) {
    this.parent = parent;
  }

  void initialize() {
    if (isPlaying) return;

    if (minim == null) minim = new Minim(parent);

    if (player == null) {
      try {
        player = minim.loadFile(AUDIO_FILE);
      } catch (Exception e) {
        player = null;
      }
      if (player == null) {
        println("Give Flower a Change: could not load " + AUDIO_FILE);
        return;
      }
      player.play();
      fft = new FFT(player.bufferSize(), player.sampleRate());
      beat = new BeatDetect(player.bufferSize(), player.sampleRate());
      beat.setSensitivity(BEAT_SENSITIVITY);
      beatListener = new BeatListener(beat, player);
    } else {
      player.rewind();
      player.play();
    }

    isPlaying = true;
  }

  void stop() {
    if (!isPlaying) return;
    isPlaying = false;
    if (player != null) player.pause();
  }

  // Getters for accessing audio data
  public FFT getFFT() { return fft; }
  public BeatDetect getBeat() { return beat; }
  public AudioPlayer getPlayer() { return player; }
  public boolean isPlaying() { return isPlaying; }

  float getPosition() { return player != null ? player.position() : 0f; }
  float getLength() { return player != null ? player.length() : 0f; }

  // FFT analysis: compute log-spaced bands + coarse energies
  void updateFFTAnalysis() {
    gustOnset = 0f;
    if (fft == null || player == null || !isPlaying) return;
    fft.forward(player.mix);

    float flux = 0f;
    int specSize = fft.specSize();
    for (int i = 0; i < NUM_BANDS; i++) {
      float frac = i / (float)(NUM_BANDS - 1);
      int bin = (int)(1 + pow(frac, 1.8f) * (specSize - 2));
      bin = constrain(bin, 0, specSize - 1);
      float v = fft.getBand(bin);
      // Auto-gain per band: the track's highs are much quieter than its bass,
      // so normalise each band against its own slowly decaying peak
      bandPeak[i] = max(v, bandPeak[i] * 0.9995f);
      float norm = constrain(v / max(bandPeak[i], 1.0f), 0f, 1f);
      bandEnergy[i] = max(norm, bandEnergy[i] * 0.88f);   // fast attack, slow release
      if (i >= ONSET_LOW_BAND) flux += max(0f, norm - bandPrev[i]);
      bandPrev[i] = norm;
    }
    updateGustOnset(flux / (NUM_BANDS - ONSET_LOW_BAND));

    bass = avgBands(0, 6);
    mid = avgBands(8, 30);
    treble = avgBands(32, NUM_BANDS - 1);
    level = constrain((bass * 0.5f + mid * 0.35f + treble * 0.15f), 0f, 1f);
  }

  // An onset is a frame in which the mids and highs rise together, far faster
  // than they have on average over the last second or so
  private void updateGustOnset(float flux) {
    float threshold = max(ONSET_FLOOR, fluxMean * ONSET_RATIO);
    if (flux > threshold) gustOnset = constrain(map(flux, ONSET_FLOOR, ONSET_FULL, 0f, 1f), 0.01f, 1f);
    fluxMean = lerp(fluxMean, flux, 0.02f);
  }

  // Strength 0..1 of a strong mid/treble onset in this frame, 0 = none
  float getGustOnset() { return gustOnset; }

  private float avgBands(int lo, int hi) {
    lo = constrain(lo, 0, NUM_BANDS - 1);
    hi = constrain(hi, lo, NUM_BANDS - 1);
    float sum = 0f;
    for (int i = lo; i <= hi; i++) sum += bandEnergy[i];
    return sum / (hi - lo + 1);
  }

  float getBandEnergy(int i) {
    return bandEnergy[constrain(i, 0, NUM_BANDS - 1)];
  }
  float getBass() { return bass; }
  float getMid() { return mid; }
  float getTreble() { return treble; }
  float getLevel() { return level; }

  String debugString() {
    if (fft == null) return "no-fft";
    StringBuilder sb = new StringBuilder();
    int[] bins = {1, 3, 6, 12, 24, 48, 96, 160, 240, 320, 400};
    for (int i = 0; i < bins.length; i++) {
      sb.append(bins[i]).append("=").append(nf(fft.getBand(bins[i]), 1, 1)).append(" ");
    }
    sb.append("spec=").append(fft.specSize());
    return sb.toString();
  }

  // Legacy FFT accessors (still handy for quick experiments)
  float getFrequencyBand(int index) {
    if (fft == null) return 0;
    return fft.getBand(index);
  }

  int getFFTSpecSize() {
    if (fft == null) return 0;
    return fft.specSize();
  }

  // Beat detection queries (pure data, no side effects)
  boolean isKickDetected() { return beat != null && beat.isKick(); }
  boolean isSnareDetected() { return beat != null && beat.isSnare(); }
  boolean isHatDetected() { return beat != null && beat.isHat(); }
  boolean isOnsetDetected(int threshold) { return beat != null && beat.isOnset(threshold); }
}
