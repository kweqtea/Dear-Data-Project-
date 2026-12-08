// Menu music: the pause-loop from my osu! skin plays on a loop behind the
// sketch. Press 'm' or click the Music button (next to the view tabs) to
// pause and play it.
//
// It uses Java's built-in sound (javax.sound), so no Processing library has
// to be installed. That only reads WAV files, so the file must be
// data/menu-music.wav (16-bit PCM WAV). If the file is missing or can't be
// played, the sketch still runs, just without music.
//
// Loading a whole song takes a moment, so setup() starts it on a separate
// thread with thread("loadMusic"); the window opens straight away and the
// music starts when it's ready.

import javax.sound.sampled.*;

final String MUSIC_FILE = "menu-music.wav";
final float MUSIC_VOLUME_DB = -12;   // 0 = full volume, more negative = quieter

Clip music = null;       // null when there is no music to play
boolean musicOn = false;
boolean musicLoading = true;

void setupMusic() {
  thread("loadMusic");
}

// Runs on its own thread (public so thread() can find it).
// Loads the sound effects first (they're small), then the music.
public void loadMusic() {
  musicLoading = true;
  loadSfx();
  openMusic();
  musicLoading = false;
}

void openMusic() {
  java.io.File file = new java.io.File(dataPath(MUSIC_FILE));
  if (!file.exists()) {
    println("No data/" + MUSIC_FILE + " found, running without music");
    return;
  }
  try {
    AudioInputStream in = AudioSystem.getAudioInputStream(file);
    music = AudioSystem.getClip();
    music.open(in);
    // turn it down so it sits behind the sketch
    if (music.isControlSupported(FloatControl.Type.MASTER_GAIN)) {
      FloatControl gain = (FloatControl) music.getControl(FloatControl.Type.MASTER_GAIN);
      gain.setValue(max(gain.getMinimum(), MUSIC_VOLUME_DB));
    }
    music.loop(Clip.LOOP_CONTINUOUSLY);   // start playing
    musicOn = true;
  } catch (Exception e) {
    println("Couldn't play data/" + MUSIC_FILE + " (" + e.getMessage() + "), running without music");
    music = null;
  }
}

// Pause if playing, play if paused. loop() carries on from where it stopped.
void toggleMusic() {
  if (music == null) return;
  if (musicOn) {
    music.stop();
    playSfx("music-pause");
  } else {
    music.loop(Clip.LOOP_CONTINUOUSLY);
    playSfx("music-play");
  }
  musicOn = !musicOn;
}

// The button sits to the right of the view tabs.
final float MUSIC_X = MARGIN + 400 + 4 * 92 + 8;
final float MUSIC_W = 84;

boolean overMusicButton() {
  return mouseX > MUSIC_X && mouseX < MUSIC_X + MUSIC_W && mouseY > TAB_Y && mouseY < TAB_Y + TAB_H;
}

void drawMusicButton() {
  boolean over = overMusicButton() && music != null;
  noStroke();
  fill(0, 0, 0, over ? 200 : 140);
  rect(MUSIC_X, TAB_Y, MUSIC_W, TAB_H, 13);
  stroke(musicOn ? ACCENT : color(255, 60));
  strokeWeight(1.2);
  noFill();
  rect(MUSIC_X, TAB_Y, MUSIC_W, TAB_H, 13);

  // a little note icon (head + stem + flag), drawn in code
  float nx = MUSIC_X + 18;
  float ny = TAB_Y + TAB_H / 2 + 4;
  color c = music == null ? MUTED : (musicOn ? ACCENT : INK);
  noStroke();
  fill(c);
  ellipse(nx, ny, 7, 5);
  stroke(c);
  strokeWeight(1.5);
  line(nx + 3, ny - 1, nx + 3, ny - 11);
  line(nx + 3, ny - 11, nx + 7, ny - 8);

  noStroke();
  fill(music == null ? MUTED : INK);
  useBold(true);
  textSize(11);
  textAlign(LEFT, CENTER);
  String label = music == null ? (musicLoading ? "loading" : "no music") : (musicOn ? "M  pause" : "M  play");
  text(label, MUSIC_X + 30, TAB_Y + TAB_H / 2 - 1);
  useBold(false);
}
