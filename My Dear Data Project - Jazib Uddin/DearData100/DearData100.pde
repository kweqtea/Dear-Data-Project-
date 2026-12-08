// Dear Data 100 - osu! plays, styled after my osu! skin (creative version)
//
// Reads data/plays.csv (one row per osu! play) and draws each play as a
// hand-drawn hit circle on a dark, red-tinted background. Each row of
// glyphs is one day, read left to right in the order the plays happened.
// See Play.pde for what each part of a glyph means; the legend on the
// right explains it too.
//
// data/plays.csv starts with only the header row. Add one row per play
// (or save your log from Excel as CSV UTF-8) and run again.
//
// Four views of the same Play objects (tabs at the top, or keys 1-4):
//   1 Glyphs - one hit circle per play, one row per day (the main view)
//   2 Mood   - my mood before and after playing, day by day (MoodGraph.pde)
//   3 Stats  - a radar chart per mod and my overall numbers (Stats.pde)
//   4 3D     - every play as a sphere in a 3D skyline of days (View3D.pde)
// The filter buttons under the title (Filters.pde) work in every view.
//
// Keys: 1-4 change view, 'r' replays the pop-in animation, 'c' clears the
// filters, 'm' pauses/plays the music (Music.pde), 'n' turns the sound
// effects off/on (Sounds.pde), 's' saves a PNG of the current frame into the screenshots folder.
// Scroll the days with the mouse wheel or by dragging the scroll bar.
// In 3D: drag to turn the skyline, wheel to zoom.

final color BG = color(20, 14, 18);
final color INK = color(240, 235, 237);
final color MUTED = color(150, 132, 140);
final color ACCENT = color(255, 50, 95);
final color FAIL_FILL = color(45, 36, 42);
final color MOOD_UP = color(245, 245, 245);
final color MOOD_DOWN = color(255, 50, 95);
final color MOOD_SAME = color(120, 105, 112);
final color STYLE_READING = color(255, 150, 40);
final color STYLE_TECH = color(40, 215, 205);
final color STYLE_ALT = color(165, 110, 255);

// Rank colours from my skin's results screen.
final color RANK_GOLD = color(255, 212, 80);     // X and S
final color RANK_SILVER = color(210, 212, 218);  // X and S with HD or FL
final color RANK_A = color(100, 235, 110);
final color RANK_B = color(90, 185, 255);
final color RANK_C = color(190, 110, 255);
final color RANK_D = color(255, 90, 105);
final color RANK_F = color(150, 135, 145);

// Maps harder than this are drawn at full size.
final float MAX_STARS = 8;
// Accuracy at or below this draws an empty arc.
final float MIN_ACCURACY = 80;

ArrayList<Play> plays = new ArrayList<Play>();
Play selected = null;   // the play last clicked, shown in the card
StringList days = new StringList();
PFont bodyFont;         // used for the text in the 3D view
PImage artLeft;         // guitar corner from my osu! skin (see README)
PImage artRight;        // Aira corner from my osu! skin (see README)

// Which view is showing: 0 glyphs, 1 mood, 2 stats, 3 3D.
int view = 0;
String[] VIEW_NAMES = {"Glyphs", "Mood", "Stats", "3D"};
FilterBar filters;

final int LEGEND_WIDTH = 300;
final int MARGIN = 40;
final int DAY_LABEL_WIDTH = 50;
final int TOTAL_WIDTH = 60;

// Height of one day's row; the glyphs use part of it so rows don't touch.
// Fixed now: once the days don't fit, the list scrolls instead of shrinking.
final float ROW_H = 48;
float rowH = ROW_H;
final float GLYPH_SHARE = 0.8;
int perLine = 1;        // most plays drawn on one line of a day's bar
float[] dayTop;         // top of each day's bar
int[] dayLines;         // how many lines each day's bar has

// Map styles in the order the legend shows them.
String[] STYLES = {"JUMP", "SPEED", "HYBRID", "READING", "TECH", "ALT"};

// Scrolling. The days are drawn in a window from LIST_TOP to the bottom of
// the screen; scrollY is how far down the list we have moved.
final int FILTER_Y = MARGIN + 62;   // the row of filter buttons
final int LIST_TOP = MARGIN + 92;   // just under the filter buttons
float scrollY = 0;
float maxScroll = 0;                // 0 when everything fits
boolean draggingBar = false;
float dragOffset = 0;               // where on the thumb the mouse grabbed it

void setup() {
  // P2D (OpenGL) so the 3D view can draw into a P3D buffer (View3D.pde)
  size(1280, 820, P2D);
  pixelDensity(displayDensity());
  bodyFont = createFont("SansSerif", 24);
  textSize(12);   // see the Fonts section below
  noiseSeed(7);
  artLeft = loadImage("art-left.png");    // null if the file is missing
  artRight = loadImage("art-right.png");
  loadData("plays.csv");
  layoutGlyphs();
  filters = new FilterBar(plays);
  filters.layout(MARGIN, FILTER_Y, width - LEGEND_WIDTH - MARGIN * 2);
  setup3D();
  lastW = width;
  lastH = height;
  setupMusic();
  replayPopIn();
}

// The window can't be dragged to a new size, but it can be maximised
// (double-click the title bar). When that changes width or height, redo
// everything that was worked out for the old size.
int lastW, lastH;

void checkResize() {
  if (width == lastW && height == lastH) return;
  lastW = width;
  lastH = height;
  layoutGlyphs();
  scrollY = constrain(scrollY, 0, maxScroll);
  filters.layout(MARGIN, FILTER_Y, width - LEGEND_WIDTH - MARGIN * 2);
  setup3D();   // the 3D picture is made at a fixed size, so make a new one
}

// Every circle pops in one after another, like the notes of a map.
// --- Fonts ----------------------------------------------------------------
// With P2D (OpenGL) a font scaled by textSize() comes out blurry, and thin
// marks like '-' can vanish at small sizes. So this sketch's own textSize()
// makes a font at exactly that size (once) and switches to it.
HashMap<String, PFont> fontCache = new HashMap<String, PFont>();
boolean boldText = false;

public void textSize(float size) {
  int s = max(6, round(size));
  String name = boldText ? "SansSerif.bold" : "SansSerif";
  PFont f = fontCache.get(name + s);
  if (f == null) {
    f = createFont(name, s);
    fontCache.put(name + s, f);
  }
  textFont(f);
}

// Switch between bold and normal text, keeping the current size.
void useBold(boolean bold) {
  boldText = bold;
  textSize(g.textSize);
}

void replayPopIn() {
  for (int i = 0; i < plays.size(); i++) plays.get(i).startPop(i * POP_GAP);
}

void loadData(String filename) {
  // "csv" so quoted song titles with commas in them load correctly
  Table table = loadTable(filename, "header,csv");

  // Excel's "CSV UTF-8" puts an invisible BOM character before the first
  // heading, which would turn "id" into "\uFEFFid". Remove it.
  String first = table.getColumnTitle(0);
  if (first != null && first.startsWith("\uFEFF")) table.setColumnTitle(0, first.substring(1));

  for (TableRow row : table.rows()) {
    // Excel adds empty rows at the end of the export: skip rows with no date
    String date = row.getString("date");
    if (date == null || trim(date).length() == 0) continue;
    Play p = new Play(row);
    if (p.id == 0) p.id = plays.size() + 1;  // no id typed: use the row number
    plays.add(p);
  }

  sortPlays();
  for (Play p : plays) {
    if (!days.hasValue(p.date)) days.append(p.date);
  }
  println("Loaded " + plays.size() + " plays over " + days.size() + " days");
}

// Put plays in date and time order, in case rows were typed out of order.
// Dates are YYYY-MM-DD and times HH:MM, so comparing the text works.
// (Insertion sort: take each play and slide it back to where it belongs.)
void sortPlays() {
  for (int i = 1; i < plays.size(); i++) {
    Play p = plays.get(i);
    String key = p.date + " " + p.time;
    int j = i - 1;
    while (j >= 0 && (plays.get(j).date + " " + plays.get(j).time).compareTo(key) > 0) {
      plays.set(j + 1, plays.get(j));
      j--;
    }
    plays.set(j + 1, p);
  }
}

// Work out where each glyph goes: one bar per day, one column per play.
// A busy day wraps onto extra lines inside a taller bar, so one long day
// doesn't shrink every circle. We try each possible line length and keep
// the one that gives the biggest circles.
void layoutGlyphs() {
  int maxPerDay = 1;
  for (int d = 0; d < days.size(); d++) {
    maxPerDay = max(maxPerDay, playsOn(days.get(d)).size());
  }

  float top = LIST_TOP + 10;
  float areaW = width - LEGEND_WIDTH - MARGIN * 2 - DAY_LABEL_WIDTH - TOTAL_WIDTH;

  int bestPerLine = maxPerDay;
  float bestCell = 0;
  for (int perLine = maxPerDay; perLine >= 1; perLine--) {
    float h = ROW_H;
    float c = min(h * GLYPH_SHARE, areaW / perLine / 1.8);
    if (c > bestCell) {
      bestCell = c;
      bestPerLine = perLine;
    }
  }
  perLine = bestPerLine;
  rowH = ROW_H;
  float cell = bestCell;
  float stepX = min(areaW / perLine, cell * 1.8);

  dayTop = new float[days.size()];
  dayLines = new int[days.size()];
  float y = top;
  for (int d = 0; d < days.size(); d++) {
    ArrayList<Play> today = playsOn(days.get(d));
    dayTop[d] = y;
    dayLines[d] = linesFor(today.size());
    for (int i = 0; i < today.size(); i++) {
      int line = i / perLine;
      int col = i % perLine;
      float px = MARGIN + DAY_LABEL_WIDTH + 10 + stepX * (col + 0.5);
      float py = y + rowH * (line + 0.5);
      today.get(i).setPosition(px, py, cell);
    }
    y += rowH * dayLines[d];
  }
  // y is now the bottom of the last day's bar
  maxScroll = max(0, y + 10 - height);
}

// How many lines a day with n plays needs.
int linesFor(int n) {
  return max(1, ceil(n / float(perLine)));
}

// Lines needed for every day if each line holds `lineLength` plays.
int totalLines(int lineLength) {
  int total = 0;
  for (int d = 0; d < days.size(); d++) {
    total += max(1, ceil(playsOn(days.get(d)).size() / float(lineLength)));
  }
  return total;
}

ArrayList<Play> playsOn(String date) {
  ArrayList<Play> result = new ArrayList<Play>();
  for (Play p : plays) {
    if (p.date.equals(date)) result.add(p);
  }
  return result;
}

// Sum of mood changes: positive = osu! left me happier overall.
int totalMoodChange(ArrayList<Play> list) {
  int total = 0;
  for (Play p : list) total += p.moodChange();
  return total;
}

int countPassed(ArrayList<Play> list) {
  int n = 0;
  for (Play p : list) {
    if (p.passed) n++;
  }
  return n;
}

// "2026-10-22" -> "22/10" (day/month) for the label on each row
String dayLabel(String isoDate) {
  String[] parts = split(isoDate, '-');
  if (parts.length != 3) return isoDate;
  return parts[2] + "/" + parts[1];
}

// "1 play", "2 plays"
String plural(int n, String word) {
  return n + " " + word + (n == 1 ? "" : "s");
}

// Rank letter -> colour, silver for X and S when HD or FL was on.
color rankColour(String letter, boolean silver) {
  if (letter.equals("X") || letter.equals("S")) return silver ? RANK_SILVER : RANK_GOLD;
  if (letter.equals("A")) return RANK_A;
  if (letter.equals("B")) return RANK_B;
  if (letter.equals("C")) return RANK_C;
  if (letter.equals("D")) return RANK_D;
  return RANK_F;
}

// Map style -> colour of the accuracy arc.
// Hybrid maps get no single colour: their arc alternates jump and speed.
color styleColour(String style) {
  if (style.equals("JUMP")) return ACCENT;
  if (style.equals("SPEED")) return INK;
  if (style.equals("READING")) return STYLE_READING;
  if (style.equals("TECH")) return STYLE_TECH;
  if (style.equals("ALT")) return STYLE_ALT;
  return MUTED;
}

// The accuracy arc, starting at the top and going clockwise. A hybrid
// arc is made of short pink and white pieces.
void drawStyleArc(String style, float cx, float cy, float d, float sweep, float w) {
  noFill();
  strokeWeight(w);
  if (style.equals("HYBRID")) {
    int pieces = 12;
    for (int i = 0; i < pieces; i++) {
      float a0 = sweep * i / pieces;
      float a1 = sweep * (i + 1) / pieces;
      stroke(i % 2 == 0 ? ACCENT : INK);
      arc(cx, cy, d, d, -HALF_PI + a0, -HALF_PI + a1);
    }
  } else {
    stroke(styleColour(style));
    arc(cx, cy, d, d, -HALF_PI, -HALF_PI + sweep);
  }
}

void draw() {
  checkResize();
  drawBackground();
  drawBackgroundArt();
  if (plays.size() == 0) {
    drawTitle("No plays logged yet. Add rows to data/plays.csv (keep the header row) and run again.");
    drawLegend();
    return;
  }

  int up = 0;
  int down = 0;
  for (Play p : plays) {
    if (p.moodChange() > 0) up++;
    if (p.moodChange() < 0) down++;
  }
  String subtitle = plural(plays.size(), "play") + " over " + plural(days.size(), "day") + " ("
            + days.get(0) + " to " + days.get(days.size() - 1) + ").  "
            + round(100.0 * countPassed(plays) / plays.size()) + "% passed.  "
            + plural(up, "play") + " lifted my mood, " + down + " lowered it.";
  if (filters.isActive()) {
    subtitle = "Showing " + filters.countShown() + " of " + plural(plays.size(), "play")
               + " (" + filters.describe() + ").  Press c to clear.";
  }
  drawTitle(subtitle);
  drawTabs();
  drawMusicButton();
  drawSfxButton();
  filters.display();

  Play hovered = null;
  if (view == 0) hovered = drawGlyphView();
  else if (view == 1) hovered = drawMoodView();
  else if (view == 2) drawStatsView();
  else hovered = drawView3D();

  drawLegend();
  drawSelectedCard();
  if (overlayStyle != null) hovered = null;   // the clip overlay covers everything
  hoverSound(hovered);
  if (hovered != null) drawTooltip(hovered);
  drawClipOverlay();
}

// The main view: one row of glyphs per day, scrolling.
// Returns the play under the mouse, or null.
Play drawGlyphView() {
  fill(MUTED);
  textSize(10);
  textAlign(RIGHT, TOP);
  text("mood +/-", width - LEGEND_WIDTH - MARGIN - 10, LIST_TOP - 2);

  // Only draw the days inside the list window, moved up by scrollY.
  clip(0, LIST_TOP + 12, width - LEGEND_WIDTH, height - LIST_TOP - 12);
  pushMatrix();
  translate(0, -scrollY);
  drawRowBars();
  drawDayLabels();

  Play hovered = null;
  for (Play p : plays) {
    boolean over = p.isUnderMouse() && p.isShown();
    if (over) hovered = p;
    p.display(over, p == selected);
  }
  popMatrix();
  noClip();

  drawScrollBar();
  return hovered;
}

// View tabs to the right of the title, like osu!'s song select tabs.
float tabX(int i) { return MARGIN + 400 + i * 92; }
final float TAB_Y = MARGIN - 14;
final float TAB_W = 84;
final float TAB_H = 26;

void drawTabs() {
  for (int i = 0; i < VIEW_NAMES.length; i++) {
    boolean over = overTab(i);
    noStroke();
    if (i == view) fill(ACCENT);
    else fill(0, 0, 0, over ? 200 : 140);
    rect(tabX(i), TAB_Y, TAB_W, TAB_H, 13);
    stroke(i == view ? INK : color(255, 60));
    strokeWeight(1.2);
    noFill();
    rect(tabX(i), TAB_Y, TAB_W, TAB_H, 13);
    fill(i == view ? INK : (over ? INK : MUTED));
    useBold(true);
    textSize(12);
    textAlign(CENTER, CENTER);
    text((i + 1) + "  " + VIEW_NAMES[i], tabX(i) + TAB_W / 2, TAB_Y + TAB_H / 2 - 1);
    useBold(false);
  }
}

boolean overTab(int i) {
  return mouseX > tabX(i) && mouseX < tabX(i) + TAB_W && mouseY > TAB_Y && mouseY < TAB_Y + TAB_H;
}

void setView(int v) {
  view = v;
  playSfx("tab");
  if (view == 0 || view == 3) replayPopIn();
}

// Clicking a circle selects it. Clicking empty space keeps the last one.
// Clicking the scroll bar grabs it instead.
// The map type example: clicking a map type in the legend pins its
// animated example open; clicking it again opens the big gameplay clip
// (Clips.pde). Clicking anywhere else closes the small example.
String pinnedStyle = null;
float swatchY = -100;   // centre height of the map type swatches in the legend

boolean overSwatch(int i) {
  float sx = width - LEGEND_WIDTH + 10 + 16 + i * 48;
  return view == 0 && dist(mouseX, mouseY, sx, swatchY) < 22;
}

void mousePressed() {
  if (overlayStyle != null) {   // the clip overlay takes every click
    clipClick();
    return;
  }
  for (int i = 0; i < STYLES.length; i++) {
    if (overSwatch(i)) {
      if (STYLES[i].equals(pinnedStyle)) {
        openClip(STYLES[i]);      // second click: the big gameplay clip
        playSfx("select");
      } else {
        pinnedStyle = STYLES[i];  // first click: the small example
        playSfx("preview-open");
      }
      return;
    }
  }
  if (pinnedStyle != null) playSfx("preview-close");
  pinnedStyle = null;
  if (overMusicButton()) {
    toggleMusic();
    return;
  }
  if (overSfxButton()) {
    sfxOn = !sfxOn;
    playSfx("tab");
    return;
  }
  for (int i = 0; i < VIEW_NAMES.length; i++) {
    if (overTab(i)) {
      setView(i);
      return;
    }
  }
  if (filters.click()) {
    playSfx(filters.lastClicked.equals("ALL") ? "filter-off" : "filter-on");
    // the matching plays pop in again so you can see what the filter picked
    int n = 0;
    for (Play p : plays) {
      if (p.isShown()) p.startPop(n++ * POP_GAP * 0.5);
    }
    return;
  }
  if (view == 1) {
    Play p = moodPlayUnderMouse();
    if (p != null) {
      selected = p;
      playSfx("select");
    }
    return;
  }
  if (view == 2) {
    statsClick();
    return;
  }
  if (view == 3) {
    start3DDrag();
    return;
  }
  if (maxScroll > 0 && overScrollBar()) {
    float thumbY = thumbTop();
    if (mouseY >= thumbY && mouseY <= thumbY + thumbHeight()) {
      dragOffset = mouseY - thumbY;          // grabbed the thumb
    } else {
      dragOffset = thumbHeight() / 2;        // clicked the track: jump there
      moveThumbTo(mouseY - dragOffset);
    }
    draggingBar = true;
    return;
  }
  for (Play p : plays) {
    if (p.isUnderMouse() && p.isShown()) {
      selected = p;
      playSfx("select");
    }
  }
}

void mouseDragged() {
  if (draggingBar) moveThumbTo(mouseY - dragOffset);
  if (view == 3) drag3D();
}

void mouseReleased() {
  draggingBar = false;
  dragging3D = false;
}

// One click of the wheel moves the list by one day row (zooms in 3D).
void mouseWheel(MouseEvent event) {
  if (view == 3) {
    zoom3D(event.getCount());
    return;
  }
  scrollY = constrain(scrollY + event.getCount() * ROW_H, 0, maxScroll);
}

// --- Scroll bar ---------------------------------------------------------
// A thin bar in the gap between the days and the legend. The thumb's size
// shows how much of the list fits on screen, its position how far down we are.

float trackX() { return width - LEGEND_WIDTH - MARGIN + 8; }
float trackTop() { return LIST_TOP + 14; }
float trackHeight() { return height - 14 - trackTop(); }

float thumbHeight() {
  float visible = height - LIST_TOP;
  return max(30, trackHeight() * visible / (visible + maxScroll));
}

float thumbTop() {
  if (maxScroll == 0) return trackTop();
  return map(scrollY, 0, maxScroll, trackTop(), trackTop() + trackHeight() - thumbHeight());
}

// Turn a thumb position back into a scroll amount.
void moveThumbTo(float y) {
  float top = trackTop();
  float bottom = top + trackHeight() - thumbHeight();
  scrollY = map(constrain(y, top, bottom), top, bottom, 0, maxScroll);
}

boolean overScrollBar() {
  return mouseX > trackX() - 6 && mouseX < trackX() + 14
      && mouseY > trackTop() && mouseY < trackTop() + trackHeight();
}

// True when the mouse is over the visible part of the list (not the title
// or the legend), so hidden plays can't be hovered or clicked.
boolean mouseInList() {
  return mouseY > LIST_TOP + 12 && mouseX < width - LEGEND_WIDTH - MARGIN;
}

void drawScrollBar() {
  if (maxScroll == 0) return;          // everything fits: no bar
  float x = trackX();
  fill(0, 0, 0, 120);
  stroke(255, 18);
  strokeWeight(1);
  rect(x, trackTop(), 8, trackHeight(), 4);

  boolean active = draggingBar || overScrollBar();
  noStroke();
  fill(ACCENT, active ? 255 : 170);
  rect(x, thumbTop(), 8, thumbHeight(), 4);
}

// The card under the legend: the selected play's song, its difficulty on
// the line below, a big copy of its glyph, and its details. Long names wrap
// instead of being cut, and the card grows upwards to fit them.
void drawSelectedCard() {
  float cw = LEGEND_WIDTH - 12;
  float cx = width - LEGEND_WIDTH - 4;
  float bottom = height - 8;
  float textW = cw - 24;

  if (selected == null) {
    float ch = 120;
    fill(0, 0, 0, 150);
    stroke(255, 30);
    strokeWeight(1.5);
    rect(cx, bottom - ch, cw, ch, 6);
    fill(MUTED);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(12);
    text("Click a play to see it here", cx + cw / 2, bottom - ch / 2);
    return;
  }

  // work out the wrapped lines first, so we know how tall the card is
  String song = selected.song;
  if (song.length() == 0) song = "Play #" + selected.id;
  useBold(true);
  textSize(13);
  String[] titleLines = wrapText(song, textW, 2);
  useBold(false);
  textSize(11);
  String[] diffLines = wrapText(selected.difficulty, textW, 3);
  String[] noteLines = new String[0];
  if (selected.note.length() > 0) noteLines = wrapText("\"" + selected.note + "\"", textW, 1);
  String[] stats = selected.cardLines();

  float statsH = stats.length * 15;
  float ch = 10 + titleLines.length * 16 + diffLines.length * 14 + 10 + statsH + noteLines.length * 14 + 14;
  float cy = bottom - ch;

  fill(0, 0, 0, 150);
  stroke(ACCENT);
  strokeWeight(1.5);
  rect(cx, cy, cw, ch, 6);

  float y = cy + 10;
  noStroke();
  textAlign(LEFT, TOP);
  fill(INK);
  useBold(true);
  textSize(13);
  for (int i = 0; i < titleLines.length; i++) {
    text(titleLines[i], cx + 12, y);
    y += 16;
  }
  useBold(false);
  textSize(11);
  fill(MUTED);
  for (int i = 0; i < diffLines.length; i++) {
    text(diffLines[i], cx + 12, y);
    y += 14;
  }
  y += 10;

  selected.displayAt(cx + 44, y + statsH / 2, 60);

  fill(INK);
  textSize(11);
  textAlign(LEFT, TOP);
  for (int i = 0; i < stats.length; i++) {
    text(stats[i], cx + 96, y + i * 15);
  }
  y += statsH + 4;

  fill(MUTED);
  for (int i = 0; i < noteLines.length; i++) {
    text(noteLines[i], cx + 12, y);
    y += 14;
  }
}

// Split text into lines no wider than w, using the current font size.
// If it needs more than maxLines, the last line ends with "...".
String[] wrapText(String s, float w, int maxLines) {
  StringList lines = new StringList();
  if (trim(s).length() == 0) return lines.array();
  String[] words = splitTokens(s, " ");
  String line = "";
  for (int i = 0; i < words.length; i++) {
    String tryLine = line.length() == 0 ? words[i] : line + " " + words[i];
    if (textWidth(tryLine) <= w || line.length() == 0) {
      line = tryLine;
    } else {
      lines.append(line);
      line = words[i];
    }
  }
  lines.append(line);

  if (lines.size() > maxLines) {
    String last = lines.get(maxLines - 1);
    while (last.length() > 0 && textWidth(last + "...") > w) {
      last = last.substring(0, last.length() - 1);
    }
    lines.set(maxLines - 1, last + "...");
    while (lines.size() > maxLines) lines.remove(lines.size() - 1);
  }
  return lines.array();
}

// Dark background with a red glow and paint specks. randomSeed() makes
// the specks land in the same places every frame.
void drawBackground() {
  background(BG);
  noStroke();
  for (int i = 0; i < 30; i++) {
    fill(140, 20, 50, 5);
    ellipse(width * 0.15, height, 1400 - i * 40, 900 - i * 26);
    fill(120, 15, 40, 4);
    ellipse(width * 0.7, 0, 900 - i * 26, 500 - i * 14);
  }
  randomSeed(42);
  for (int i = 0; i < 260; i++) {
    fill(255, random(15, 70));
    float s = random(1, 2.6);
    ellipse(random(width), random(height), s, s);
  }
  for (int i = 0; i < 8; i++) {
    float sx = random(width - LEGEND_WIDTH);
    float sy = random(height);
    fill(ACCENT, 28);
    for (int k = 0; k < 7; k++) {
      float s = random(2, 9);
      ellipse(sx + random(-14, 14), sy + random(-14, 14), s, s);
    }
  }
}

// Art from my osu! skin's song select, faded: the guitar corner bottom
// left and Aira bottom right (left of the legend), like in game. Drawn
// straight after the background, so everything else sits on top.
void drawBackgroundArt() {
  float scale = 0.45;   // the skin images are 2x size
  tint(255, 85);
  if (artLeft != null) {
    float w = artLeft.width * scale;
    float h = artLeft.height * scale;
    image(artLeft, 0, height - h, w, h);
  }
  if (artRight != null) {
    float w = artRight.width * scale;
    float h = artRight.height * scale;
    image(artRight, width - LEGEND_WIDTH - 14 - w, height - h, w, h);
  }
  noTint();
}

// A rough, hand-drawn looking line made of short jittered segments.
void roughLine(float x1, float y1, float x2, float y2, float jitter) {
  int steps = int(dist(x1, y1, x2, y2) / 12);
  float px = x1;
  float py = y1;
  for (int i = 1; i <= steps; i++) {
    float t = i / float(steps);
    float nx = lerp(x1, x2, t);
    float ny = lerp(y1, y2, t) + random(-jitter, jitter);
    line(px, py, nx, ny);
    px = nx;
    py = ny;
  }
}

void drawTitle(String subtitle) {
  // red paint slash behind the title
  noStroke();
  fill(ACCENT, 200);
  quad(MARGIN - 12, MARGIN + 12, MARGIN + 330, MARGIN - 4, MARGIN + 336, MARGIN + 10, MARGIN - 8, MARGIN + 26);

  fill(INK);
  useBold(true);
  textAlign(LEFT, TOP);
  textSize(28);
  text("Does osu! cheer me up?", MARGIN, MARGIN - 18);
  useBold(false);
  fill(MUTED);
  textSize(13);
  text(subtitle, MARGIN, MARGIN + 26);

  randomSeed(5);
  stroke(INK, 200);
  strokeWeight(1.5);
  roughLine(MARGIN, MARGIN + 52, width - LEGEND_WIDTH - MARGIN, MARGIN + 52, 1.2);
}

// A see-through dark bar behind each day so the glyphs stand out from
// the background.
void drawRowBars() {
  float left = MARGIN - 8;
  float right = width - LEGEND_WIDTH - MARGIN;
  for (int d = 0; d < days.size(); d++) {
    float h = rowH * dayLines[d];
    fill(0, 0, 0, 120);
    stroke(255, 18);
    strokeWeight(1);
    rect(left, dayTop[d] + rowH * 0.05, right - left, h - rowH * 0.1, 6);
  }
}

// Date on the left of each row, net mood change that day on the right.
void drawDayLabels() {
  float totalX = width - LEGEND_WIDTH - MARGIN - 10;
  textSize(10);
  for (int d = 0; d < days.size(); d++) {
    ArrayList<Play> today = playsOn(days.get(d));
    float y = dayTop[d] + rowH * dayLines[d] / 2;
    fill(MUTED);
    textAlign(LEFT, CENTER);
    text(dayLabel(days.get(d)), MARGIN, y);

    int change = totalMoodChange(today);
    if (change > 0) fill(MOOD_UP);
    else if (change < 0) fill(MOOD_DOWN);
    else fill(MUTED);
    useBold(true);
    textSize(11);
    textAlign(RIGHT, CENTER);
    text((change > 0 ? "+" : "") + change, totalX, y);
    useBold(false);
    textSize(10);
  }
}

void drawLegend() {
  float lx = width - LEGEND_WIDTH + 10;
  float y = MARGIN - 18;

  if (view == 1) {
    legendPanel(lx);
    drawMoodLegend(lx, y);
    return;
  }
  if (view == 2) {
    legendPanel(lx);
    drawStatsLegend(lx, y);
    return;
  }
  if (view == 3) {
    legendPanel(lx);
    draw3DLegend(lx, y);
    return;
  }

  noStroke();
  fill(8, 5, 7, 215);
  rect(lx - 24, 0, LEGEND_WIDTH + 14, height);
  stroke(ACCENT);
  strokeWeight(2);
  randomSeed(9);
  roughLine(lx - 24, 0, lx - 24, height, 1.5);

  fill(INK);
  useBold(true);
  textAlign(LEFT, TOP);
  textSize(18);
  text("How to read it", lx, y);
  useBold(false);
  y += 34;

  // rank -> colour and letter
  legendHeading("Colour + letter = rank (F = failed)", lx, y);
  y += 20;
  String[] letters = {"X", "S", "A", "B", "C", "D", "F"};
  for (int i = 0; i < letters.length; i++) {
    float cx = lx + 12 + i * 36;
    legendCircle(cx, y + 12, 11, letters[i], rankColour(letters[i], false), !letters[i].equals("F"));
  }
  y += 30;
  legendCircle(lx + 12, y + 10, 9, "X", RANK_SILVER, true);
  legendCircle(lx + 36, y + 10, 9, "S", RANK_SILVER, true);
  fill(MUTED);
  textAlign(LEFT, CENTER);
  textSize(11);
  text("silver = with HD or FL", lx + 54, y + 10);
  y += 30;

  // stars -> size
  legendHeading("Size = difficulty (stars)", lx, y);
  y += 20;
  float[] sample = {2, 4, 6, 8};
  for (int i = 0; i < sample.length; i++) {
    float r = map(sample[i], 0, MAX_STARS, 40 * 0.12, 40 * 0.32);
    float cx = lx + 18 + i * 62;
    stroke(INK);
    strokeWeight(1.2);
    noFill();
    ellipse(cx, y + 14, r * 2, r * 2);
    fill(MUTED);
    noStroke();
    textAlign(CENTER, TOP);
    textSize(10);
    text(nf(sample[i], 0, 0) + (i == sample.length - 1 ? "+ stars" : " stars"), cx, y + 30);
  }
  y += 48;

  // accuracy and map style -> arc
  legendHeading("Arc = accuracy (empty = 80% or less)", lx, y);
  y += 20;
  legendArc(lx + 16, y + 13, 85, "SPEED", "85%");
  legendArc(lx + 70, y + 13, 95, "SPEED", "95%");
  legendArc(lx + 124, y + 13, 100, "SPEED", "100%");
  y += 46;

  // map style -> arc colour; hover one to see what that map type plays like
  legendHeading("Arc colour = map type", lx, y);
  fill(ACCENT);
  textSize(10);
  textAlign(RIGHT, TOP);
  text("click: example, again: clip", lx + LEGEND_WIDTH - 30, y + 1);
  y += 20;
  swatchY = y + 16;
  String showStyle = pinnedStyle;
  for (int i = 0; i < STYLES.length; i++) {
    float sx = lx + 16 + i * 48;
    // a soft pulsing ring so it's clear these can be clicked
    if (pinnedStyle == null) {
      noFill();
      stroke(ACCENT, 60 + 50 * sin(millis() * 0.005 + i));
      strokeWeight(1);
      ellipse(sx, y + 13, 34, 34);
    } else if (STYLES[i].equals(pinnedStyle)) {
      noFill();
      stroke(ACCENT);
      strokeWeight(2);
      ellipse(sx, y + 13, 34, 34);
    }
    legendArc(sx, y + 13, 100, STYLES[i], STYLES[i].toLowerCase());
    if (overSwatch(i)) showStyle = STYLES[i];   // hovering shows it too
  }
  if (showStyle != null) drawMapPreview(showStyle, width - LEGEND_WIDTH - 290, y - 70);
  y += 46;

  // misses -> drips
  legendHeading("Drips = misses", lx, y);
  y += 20;
  String[] dripLabels = {"FC", "1-2", "3-5", "6-10", "11+"};
  for (int i = 0; i < 5; i++) {
    float cx = lx + 14 + i * 50;
    stroke(RANK_B);
    strokeWeight(1.5);
    noFill();
    ellipse(cx, y + 8, 14, 14);
    for (int k = 0; k < i; k++) {
      float dx = cx + map(k, 0, 3, -4, 4);
      line(dx, y + 14, dx, y + 22 + (k % 2) * 3);
    }
    fill(MUTED);
    noStroke();
    textAlign(CENTER, TOP);
    textSize(10);
    text(dripLabels[i], cx, y + 28);
  }
  y += 46;

  // mods -> rings, fade and marks
  legendHeading("Mods (can stack)", lx, y);
  y += 20;
  String[] mods = {"NM", "HD", "DT", "NC", "HT", "HR", "EZ", "FL", "NF", "RX"};
  for (int i = 0; i < mods.length; i++) {
    float cx = lx + 22 + (i % 5) * 52;
    float cy = y + 12 + (i / 5) * 40;
    stroke(INK, mods[i].equals("HD") ? 90 : 255);
    strokeWeight(1.5);
    noFill();
    ellipse(cx, cy, 14, 14);
    drawSpeedRing(mods[i], cx, cy, 10, 1.5);
    drawModMark(mods[i], cx - 16, cy, 3);
    fill(MUTED);
    noStroke();
    textAlign(CENTER, TOP);
    textSize(10);
    text(mods[i].equals("NM") ? "none" : mods[i], cx, cy + 13);
  }
  y += 86;

  // mood before -> after
  legendHeading("Stem = mood before -> after (1 to 5)", lx, y);
  y += 20;
  drawLegendStem(lx + 16, y, 2, 4, MOOD_UP, "happier");
  drawLegendStem(lx + 100, y, 4, 2, MOOD_DOWN, "worse");
  drawLegendStem(lx + 180, y, 3, 3, MOOD_SAME, "same");
  y += 44;

  fill(MUTED);
  textAlign(LEFT, TOP);
  textSize(11);
  text("Rows = days. Right column = mood change.", lx, y);
}

// The dark panel on the right that every view's legend sits on.
void legendPanel(float lx) {
  noStroke();
  fill(8, 5, 7, 215);
  rect(lx - 24, 0, LEGEND_WIDTH + 14, height);
  stroke(ACCENT);
  strokeWeight(2);
  randomSeed(9);
  roughLine(lx - 24, 0, lx - 24, height, 1.5);
  fill(INK);
  noStroke();
  useBold(true);
  textAlign(LEFT, TOP);
  textSize(18);
  text("How to read it", lx, MARGIN - 18);
  useBold(false);
}

// A few lines of grey help text, returns the y under them.
float legendText(String s, float x, float y) {
  fill(MUTED);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(11);
  String[] lines = wrapText(s, LEGEND_WIDTH - 40, 6);
  for (int i = 0; i < lines.length; i++) text(lines[i], x, y + i * 15);
  return y + lines.length * 15;
}

void legendCircle(float cx, float cy, float r, String letter, color c, boolean filled) {
  stroke(INK);
  strokeWeight(1.2);
  if (filled) fill(c);
  else fill(FAIL_FILL);
  ellipse(cx, cy, r * 2, r * 2);
  fill(filled ? BG : c);
  noStroke();
  useBold(true);
  textAlign(CENTER, CENTER);
  textSize(r * 1.05);
  text(letter, cx, cy - 1);
  useBold(false);
}

void legendArc(float cx, float cy, float acc, String style, String label) {
  noFill();
  stroke(255, 35);
  strokeWeight(1.5);
  ellipse(cx, cy, 24, 24);
  drawStyleArc(style, cx, cy, 24, map(acc, MIN_ACCURACY, 100, 0, TWO_PI), 2.5);
  fill(MUTED);
  noStroke();
  textAlign(CENTER, TOP);
  textSize(10);
  text(label, cx, cy + 16);
}

void drawLegendStem(float x, float y, int before, int after, color c, String label) {
  float y0 = map(before, 1, 5, y + 26, y);
  float y1 = map(after, 1, 5, y + 26, y);
  stroke(c);
  strokeWeight(2.5);
  line(x, y0, x, y1);
  noStroke();
  fill(c);
  if (after > before) triangle(x - 5, y1 + 5, x + 5, y1 + 5, x, y1 - 3);
  else if (after < before) triangle(x - 5, y1 - 5, x + 5, y1 - 5, x, y1 + 3);
  else ellipse(x, y1, 9, 9);
  if (after != before) {
    stroke(c);
    strokeWeight(1);
    fill(BG);
    ellipse(x, y0, 7, 7);
  }
  fill(INK);
  noStroke();
  textAlign(LEFT, CENTER);
  textSize(11);
  text(label, x + 10, y + 13);
}

void legendHeading(String label, float x, float y) {
  fill(INK);
  noStroke();
  useBold(true);
  textAlign(LEFT, TOP);
  textSize(12);
  text(label, x, y);
  useBold(false);
}

void drawTooltip(Play p) {
  textSize(12);
  String[] lines = split(p.describe(), '\n');
  float tw = 0;
  for (String line : lines) tw = max(tw, textWidth(line));
  tw += 20;
  float th = lines.length * 16 + 12;
  float tx = min(mouseX + 14, width - tw - 10);
  float ty = min(mouseY + 14, height - th - 10);

  fill(10, 6, 9, 240);
  stroke(ACCENT);
  strokeWeight(1.5);
  rect(tx, ty, tw, th, 4);
  noStroke();
  fill(INK);
  textAlign(LEFT, TOP);
  for (int i = 0; i < lines.length; i++) {
    text(lines[i], tx + 10, ty + 7 + i * 16);
  }
}

void keyPressed() {
  // Esc normally quits Processing; while a clip is open it closes the clip
  if (key == ESC && overlayStyle != null) {
    key = 0;
    closeClip();
    return;
  }
  if (key >= '1' && key <= '4') setView(key - '1');
  if (key == 'r' || key == 'R') {
    replayPopIn();
    playSfx("replay");
  }
  if (key == 'c' || key == 'C') {
    filters.clear();
    playSfx("filter-off");
  }
  if (key == 'm' || key == 'M') toggleMusic();
  if (key == 'n' || key == 'N') sfxOn = !sfxOn;
  if (key == 's' || key == 'S') {
    // file name gets the date and time, e.g. dear-data-2026-10-22_235930.png
    saveFrame("screenshots/dear-data-" + year() + "-" + nf(month(), 2) + "-" + nf(day(), 2)
              + "_" + nf(hour(), 2) + nf(minute(), 2) + nf(second(), 2) + ".png");
    println("Saved a frame");
    playSfx("screenshot");
  }
}
