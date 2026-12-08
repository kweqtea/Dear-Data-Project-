// Sound effects from my osu! skin for clicks and hovers (see README for
// which skin sound each one came from). Same built-in Java sound as the
// music, so no library is needed.
//
// Each effect is data/sfx/<name>.wav (16-bit PCM WAV). To swap one, just
// replace that file. A missing file means that action is silent.
// Press 'n' or click the SFX button to turn the effects off and on.

String[] SFX_NAMES = {
  "hover",          // mouse moves onto a play (circle, square or sphere)
  "select",         // click a play to show it in the card
  "tab",            // change view
  "filter-on",      // pick a filter
  "filter-off",     // a filter back to "all", or 'c'
  "preview-open",   // open a map type example
  "preview-close",  // close it
  "music-play",     // music back on
  "music-pause",    // music paused
  "replay",         // 'r' replays the pop-in
  "screenshot"      // 's' saved a PNG
};

HashMap<String, Clip> sfx = new HashMap<String, Clip>();
HashMap<String, Integer> sfxLastPlayed = new HashMap<String, Integer>();
boolean sfxOn = true;
final int SFX_GAP_MS = 60;   // the same sound can't restart faster than this
Play lastHovered = null;     // so hover only plays when it moves to a new play

// Called from loadMusic() on the background thread.
void loadSfx() {
  HashMap<String, Clip> loaded = new HashMap<String, Clip>();
  for (int i = 0; i < SFX_NAMES.length; i++) {
    java.io.File file = new java.io.File(dataPath("sfx/" + SFX_NAMES[i] + ".wav"));
    if (!file.exists()) continue;
    try {
      Clip c = AudioSystem.getClip();
      c.open(AudioSystem.getAudioInputStream(file));
      loaded.put(SFX_NAMES[i], c);
    } catch (Exception e) {
      println("Couldn't load sound sfx/" + SFX_NAMES[i] + ".wav (" + e.getMessage() + ")");
    }
  }
  sfx = loaded;   // swap in the finished set all at once
  println("Loaded " + loaded.size() + " sound effects");
}

void playSfx(String name) {
  if (!sfxOn) return;
  Clip c = sfx.get(name);
  if (c == null) return;
  Integer last = sfxLastPlayed.get(name);
  if (last != null && millis() - last < SFX_GAP_MS) return;
  sfxLastPlayed.put(name, millis());
  c.stop();
  c.setFramePosition(0);   // start from the beginning every time
  c.start();
}

// Call once a frame with the play under the mouse (or null).
void hoverSound(Play hovered) {
  if (hovered != null && hovered != lastHovered) playSfx("hover");
  lastHovered = hovered;
}

// The SFX button, to the right of the music button.
final float SFX_X = MUSIC_X + MUSIC_W + 6;
final float SFX_W = 52;

boolean overSfxButton() {
  return mouseX > SFX_X && mouseX < SFX_X + SFX_W && mouseY > TAB_Y && mouseY < TAB_Y + TAB_H;
}

void drawSfxButton() {
  noStroke();
  fill(0, 0, 0, overSfxButton() ? 200 : 140);
  rect(SFX_X, TAB_Y, SFX_W, TAB_H, 13);
  stroke(sfxOn ? ACCENT : color(255, 60));
  strokeWeight(1.2);
  noFill();
  rect(SFX_X, TAB_Y, SFX_W, TAB_H, 13);
  noStroke();
  fill(sfxOn ? INK : MUTED);
  useBold(true);
  textSize(11);
  textAlign(CENTER, CENTER);
  text("SFX", SFX_X + SFX_W / 2, TAB_Y + TAB_H / 2 - 1);
  useBold(false);
  if (!sfxOn) {
    // crossed out when off
    stroke(ACCENT);
    strokeWeight(1.5);
    line(SFX_X + 12, TAB_Y + TAB_H - 7, SFX_X + SFX_W - 12, TAB_Y + 7);
  }
}
