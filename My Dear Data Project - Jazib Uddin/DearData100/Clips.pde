// Gameplay clips: click a map type in the legend once for the small
// animated example, click it again and a big overlay opens on top of the
// sketch with a clip of me playing that kind of map.
// Click outside the clip or press Esc to close it; click the clip to pause.
//
// A clip is a folder of numbered pictures (a "frame sequence"), played like
// a flip book, so no video library is needed:
//   data/clips/jump/0001.jpg, 0002.jpg, ...   (also speed, hybrid, reading, tech, alt)
// The clip's sound is data/clips/jump/audio.wav (16-bit PCM WAV). While it
// plays, the menu music pauses, and the pictures follow the sound so they
// stay in sync. A clip with no audio.wav plays silently over the music.
// If a map type has no clip folder, the overlay shows the animated example
// big instead.

final float CLIP_FPS = 15;   // the clips were saved at 15 pictures a second

String overlayStyle = null;  // map type showing in the overlay, null = closed
PImage[] clipFrames = null;  // pictures of the clip, null while loading / none
boolean clipLoading = false;
boolean clipPaused = false;
Clip clipAudio = null;       // the clip's sound, null if it has none
boolean musicWasOn = false;  // so the menu music comes back after the clip
float clipTime = 0;          // milliseconds into the clip
int clipLastMillis = 0;

void openClip(String style) {
  overlayStyle = style;
  clipFrames = null;
  clipTime = 0;
  clipPaused = false;
  clipLastMillis = millis();
  clipLoading = true;
  thread("loadClip");        // load the pictures without freezing the sketch
}

void closeClip() {
  overlayStyle = null;
  clipFrames = null;         // let Java free the memory
  stopClipAudio();
  if (musicWasOn && !musicOn) toggleMusic();   // menu music back on
  musicWasOn = false;
  playSfx("preview-close");
}

void stopClipAudio() {
  if (clipAudio != null) {
    clipAudio.stop();
    clipAudio.close();
    clipAudio = null;
  }
}

// Pause / play the clip (pictures and sound together).
void toggleClipPause() {
  clipPaused = !clipPaused;
  if (clipAudio == null) return;
  if (clipPaused) clipAudio.stop();
  else clipAudio.loop(Clip.LOOP_CONTINUOUSLY);
}

// Runs on its own thread (public so thread() can find it).
public void loadClip() {
  String style = overlayStyle;
  if (style == null) return;
  java.io.File folder = new java.io.File(dataPath("clips/" + style.toLowerCase()));
  String[] names = folder.list();
  PImage[] frames = null;
  if (names != null) {
    names = sort(names);
    ArrayList<PImage> list = new ArrayList<PImage>();
    for (int i = 0; i < names.length; i++) {
      String n = names[i].toLowerCase();
      if (n.endsWith(".jpg") || n.endsWith(".png")) {
        PImage img = loadImage(new java.io.File(folder, names[i]).getAbsolutePath());
        if (img != null) list.add(img);
      }
    }
    if (list.size() > 0) frames = list.toArray(new PImage[0]);
  }
  // the clip's sound, if there is one
  Clip audio = null;
  java.io.File soundFile = new java.io.File(folder, "audio.wav");
  if (frames != null && soundFile.exists()) {
    try {
      audio = AudioSystem.getClip();
      audio.open(AudioSystem.getAudioInputStream(soundFile));
    } catch (Exception e) {
      println("Couldn't play " + soundFile.getName() + " for " + style + " (" + e.getMessage() + ")");
      audio = null;
    }
  }

  // only use it if the overlay is still showing the same map type
  if (style.equals(overlayStyle)) {
    clipFrames = frames;
    clipLoading = false;
    clipTime = 0;
    if (audio != null) {
      clipAudio = audio;
      if (musicOn) {             // pause the menu music while the clip talks
        musicWasOn = true;
        toggleMusic();
      }
      clipAudio.loop(Clip.LOOP_CONTINUOUSLY);
    }
  } else if (audio != null) {
    audio.close();
  }
}

// Panel size and place: centred over the glyph area.
float clipW() { return 760; }
float clipH() { return 500; }
float clipX() { return (width - LEGEND_WIDTH - clipW()) / 2; }
float clipY() { return (height - clipH()) / 2 + 20; }

boolean overClipPanel() {
  return mouseX > clipX() && mouseX < clipX() + clipW() && mouseY > clipY() && mouseY < clipY() + clipH();
}

// Click while the overlay is open: inside pauses, outside closes.
void clipClick() {
  if (overClipPanel()) toggleClipPause();
  else closeClip();
}

void drawClipOverlay() {
  if (overlayStyle == null) return;
  int now = millis();
  if (!clipPaused) clipTime += now - clipLastMillis;
  clipLastMillis = now;

  // darken everything behind it
  noStroke();
  fill(0, 0, 0, 190);
  rect(0, 0, width, height);

  float x = clipX();
  float y = clipY();
  float w = clipW();
  float h = clipH();
  color c = overlayStyle.equals("HYBRID") ? ACCENT : styleColour(overlayStyle);

  // soft shadow: a few bigger, fainter rectangles under the panel
  for (int i = 6; i >= 1; i--) {
    fill(0, 0, 0, 40);
    rect(x - i * 4 + 6, y - i * 4 + 10, w + i * 8, h + i * 8, 14 + i * 2);
  }
  fill(12, 8, 11);
  stroke(c);
  strokeWeight(2.5);
  rect(x, y, w, h, 12);

  // title
  noStroke();
  fill(INK);
  useBold(true);
  textSize(18);
  textAlign(LEFT, TOP);
  String name = overlayStyle.charAt(0) + overlayStyle.substring(1).toLowerCase();
  text(name + " maps", x + 20, y + 14);
  useBold(false);
  fill(MUTED);
  textSize(11);
  text(patternText(overlayStyle) + "  -  " + countStyle(overlayStyle) + " of my plays", x + 20, y + 40);
  textAlign(RIGHT, TOP);
  text("click outside or Esc to close", x + w - 20, y + 18);

  // the picture area (16:9)
  float vx = x + 20;
  float vy = y + 64;
  float vw = w - 40;
  float vh = vw * 9 / 16;
  fill(0);
  rect(vx, vy, vw, vh, 6);

  if (clipFrames != null) {
    // with sound, the picture follows the sound's position so they match
    float t = clipTime;
    if (clipAudio != null) t = clipAudio.getMicrosecondPosition() / 1000.0;
    int frame = int(t / 1000 * CLIP_FPS) % clipFrames.length;
    image(clipFrames[frame], vx, vy, vw, vh);
    // progress bar
    float k = (frame + 1) / float(clipFrames.length);
    fill(255, 40);
    rect(vx, vy + vh + 8, vw, 4, 2);
    fill(c);
    rect(vx, vy + vh + 8, vw * k, 4, 2);
    if (clipPaused) {
      fill(0, 0, 0, 140);
      rect(vx, vy, vw, vh, 6);
      fill(INK);
      rect(vx + vw / 2 - 18, vy + vh / 2 - 24, 12, 48, 3);
      rect(vx + vw / 2 + 6, vy + vh / 2 - 24, 12, 48, 3);
    }
  } else {
    // no clip (yet): the animated example, scaled up to fill the space
    pushMatrix();
    translate(vx + (vw - 270 * 2.4) / 2, vy + (vh - 170 * 2.4) / 2);
    scale(2.4);
    drawMapPreview(overlayStyle, 0, 0, false);
    popMatrix();
    fill(MUTED);
    textSize(11);
    textAlign(CENTER, TOP);
    text(clipLoading ? "loading clip..." : "no clip yet - add pictures to data/clips/" + overlayStyle.toLowerCase() + "/",
         vx + vw / 2, vy + vh + 6);
  }
}

int countStyle(String style) {
  int n = 0;
  for (Play p : plays) {
    if (p.mapStyle.equals(style)) n++;
  }
  return n;
}
