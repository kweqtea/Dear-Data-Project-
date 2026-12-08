// View 3: stats. A radar chart compares how I play with each mod, and
// tiles show my overall numbers (total time, best accuracy, ...).
//
// ModGroup is a class: one object per mod, holding the plays that used
// it and methods that work out its averages. Only plays that pass the
// filter buttons are counted.

class ModGroup {
  String name;    // "NM", "HR", "DT/NC", ...
  color colour;
  ArrayList<Play> list = new ArrayList<Play>();

  ModGroup(String name, color colour) {
    this.name = name;
    this.colour = colour;
  }

  // Does this play belong in this group?
  boolean includes(Play p) {
    if (name.equals("NM")) return p.mods.equals("NM");
    if (name.equals("DT/NC")) return p.hasMod("DT") || p.hasMod("NC");
    return p.hasMod(name);
  }

  float avgAccuracy() {
    float total = 0;
    for (Play p : list) total += p.accuracy;
    return total / list.size();
  }

  float avgStars() {
    float total = 0;
    for (Play p : list) total += p.stars;
    return total / list.size();
  }

  float avgMisses() {
    float total = 0;
    for (Play p : list) total += p.misses;
    return total / list.size();
  }

  // share of plays with no misses, 0..1
  float fcRate() {
    int n = 0;
    for (Play p : list) {
      if (p.passed && p.misses == 0) n++;
    }
    return n / float(list.size());
  }

  float avgMoodChange() {
    float total = 0;
    for (Play p : list) total += p.moodChange();
    return total / list.size();
  }

  // The six radar values, each scaled to 0..1 (1 = the outside edge).
  float[] radarValues(int mostPlays) {
    float[] v = new float[6];
    v[0] = constrain(map(avgAccuracy(), 80, 100, 0, 1), 0, 1);
    v[1] = constrain(avgStars() / MAX_STARS, 0, 1);
    v[2] = fcRate();
    v[3] = 1 - constrain(avgMisses() / 15, 0, 1);
    v[4] = constrain(map(avgMoodChange(), -1, 1, 0, 1), 0, 1);
    v[5] = list.size() / float(mostPlays);
    return v;
  }

  // The real numbers to print at each corner of the radar.
  String[] radarLabels() {
    String mood = (avgMoodChange() >= 0 ? "+" : "") + nf(avgMoodChange(), 0, 2);
    String[] s = {nf(avgAccuracy(), 0, 2) + "%", nf(avgStars(), 0, 2) + "*", round(fcRate() * 100) + "%",
                  nf(avgMisses(), 0, 1), mood, str(list.size())};
    return s;
  }
}

String[] RADAR_AXES = {"Accuracy", "Stars", "Full combos", "Few misses", "Mood lift", "Plays"};
int highlightGroup = 0;   // which group is drawn on top (click a chip)
ArrayList<ModGroup> groups = new ArrayList<ModGroup>();
float[] chipX = new float[0];

// The layout is worked out from the space left of the legend, so it
// grows when the window is maximised. At the normal size (1280 x 820)
// the area is 916 x 668, the chart plate 500 wide and the radar 175 big.
float statsAreaW() { return width - LEGEND_WIDTH - MARGIN * 2 + 16; }
float statsAreaH() { return height - LIST_TOP - 20; }
float plateW() { return round(statsAreaW() * 500 / 916.0); }
float radarScale() { return min(plateW() / 500, statsAreaH() / 668); }
float radarR() { return 175 * radarScale(); }
float radarCX() { return MARGIN - 8 + plateW() / 2 + 8; }
float radarCY() { return LIST_TOP + 95 + radarR(); }
float chipTop() { return radarCY() + radarR() + 75; }

// Build one ModGroup per mod that has at least one shown play.
void buildGroups() {
  groups.clear();
  String[] names = {"NM", "HD", "HR", "DT/NC", "HT", "EZ", "FL", "NF", "RX"};
  color[] colours = {INK, RANK_GOLD, MOD_RED, MOD_PURPLE, STYLE_TECH, MOD_GREEN, STYLE_READING, color(150, 255, 210), MOD_BLUE};
  for (int i = 0; i < names.length; i++) {
    ModGroup g = new ModGroup(names[i], colours[i]);
    for (Play p : plays) {
      if (p.isShown() && g.includes(p)) g.list.add(p);
    }
    if (g.list.size() > 0) groups.add(g);
  }
  if (highlightGroup >= groups.size()) highlightGroup = 0;
}

void drawStatsView() {
  buildGroups();
  if (groups.size() == 0) {
    fill(MUTED);
    textAlign(CENTER, CENTER);
    textSize(14);
    text("No plays match these filters", (width - LEGEND_WIDTH) / 2, height / 2);
    return;
  }
  int mostPlays = 0;
  for (ModGroup g : groups) mostPlays = max(mostPlays, g.list.size());

  // the chart's backing plate
  noStroke();
  fill(0, 0, 0, 120);
  rect(MARGIN - 8, LIST_TOP + 6, plateW(), statsAreaH(), 8);
  fill(INK);
  useBold(true);
  textSize(14);
  textAlign(LEFT, TOP);
  text("How I play with each mod", MARGIN + 6, LIST_TOP + 16);
  useBold(false);

  drawRadarGrid();
  // the other groups faintly first, then the chosen one on top
  for (int i = 0; i < groups.size(); i++) {
    if (i != highlightGroup) drawRadarShape(groups.get(i), mostPlays, false);
  }
  drawRadarShape(groups.get(highlightGroup), mostPlays, true);
  drawGroupChips();
  drawStatTiles(MARGIN - 8 + plateW() + 18, LIST_TOP + 6);
}

// x, y of corner `axis` at distance r from the middle (axis 0 at the top)
PVector radarPoint(int axis, float r) {
  float a = -HALF_PI + TWO_PI * axis / RADAR_AXES.length;
  return new PVector(radarCX() + cos(a) * r, radarCY() + sin(a) * r);
}

void drawRadarGrid() {
  noFill();
  for (int ring = 1; ring <= 4; ring++) {
    stroke(255, ring == 4 ? 60 : 25);
    strokeWeight(1);
    beginShape();
    for (int i = 0; i < RADAR_AXES.length; i++) {
      PVector p = radarPoint(i, radarR() * ring / 4);
      vertex(p.x, p.y);
    }
    endShape(CLOSE);
  }
  for (int i = 0; i < RADAR_AXES.length; i++) {
    PVector p = radarPoint(i, radarR());
    stroke(255, 30);
    line(radarCX(), radarCY(), p.x, p.y);
    PVector lp = radarPoint(i, radarR() + 30);
    fill(INK);
    noStroke();
    useBold(true);
    textSize(11);
    textAlign(CENTER, CENTER);
    text(RADAR_AXES[i], lp.x, lp.y - 7);
    useBold(false);
  }
}

void drawRadarShape(ModGroup g, int mostPlays, boolean highlighted) {
  float[] v = g.radarValues(mostPlays);
  stroke(g.colour, highlighted ? 255 : 90);
  strokeWeight(highlighted ? 2.5 : 1.2);
  fill(g.colour, highlighted ? 60 : 0);
  beginShape();
  for (int i = 0; i < v.length; i++) {
    PVector p = radarPoint(i, radarR() * max(0.02, v[i]));
    vertex(p.x, p.y);
  }
  endShape(CLOSE);
  if (!highlighted) return;

  // dots and the real number at each corner
  String[] labels = g.radarLabels();
  for (int i = 0; i < v.length; i++) {
    PVector p = radarPoint(i, radarR() * max(0.02, v[i]));
    noStroke();
    fill(g.colour);
    ellipse(p.x, p.y, 7, 7);
    PVector lp = radarPoint(i, radarR() + 30);
    fill(g.colour);
    textSize(11);
    textAlign(CENTER, CENTER);
    text(labels[i], lp.x, lp.y + 8);
  }
}

// One button per mod group under the radar; click to bring it to the front.
void drawGroupChips() {
  chipX = new float[groups.size()];
  float x = MARGIN + 6;
  fill(MUTED);
  textSize(10);
  textAlign(LEFT, TOP);
  text("Click a mod to bring it to the front:", x, chipTop() - 18);
  for (int i = 0; i < groups.size(); i++) {
    ModGroup g = groups.get(i);
    chipX[i] = x;
    float w = 66;
    boolean on = i == highlightGroup;
    noStroke();
    fill(on ? g.colour : color(0, 0, 0, 150));
    rect(x, chipTop(), w - 6, 34, 6);
    stroke(g.colour);
    strokeWeight(1.5);
    noFill();
    rect(x, chipTop(), w - 6, 34, 6);
    noStroke();
    fill(on ? BG : g.colour);
    useBold(true);
    textSize(12);
    textAlign(CENTER, TOP);
    text(g.name, x + (w - 6) / 2, chipTop() + 3);
    useBold(false);
    textSize(10);
    text(plural(g.list.size(), "play"), x + (w - 6) / 2, chipTop() + 19);
    x += w;
  }
  fill(MUTED);
  textAlign(LEFT, TOP);
  textSize(10);
  text("A play with two mods (e.g. HD+DT) counts in both groups.", MARGIN + 6, chipTop() + 44);
}

void statsClick() {
  for (int i = 0; i < chipX.length; i++) {
    if (mouseX > chipX[i] && mouseX < chipX[i] + 60 && mouseY > chipTop() && mouseY < chipTop() + 34) highlightGroup = i;
  }
}

// Big-number tiles on the right: totals and records for the shown plays.
void drawStatTiles(float x, float y) {
  ArrayList<Play> shown = new ArrayList<Play>();
  for (Play p : plays) {
    if (p.isShown()) shown.add(p);
  }
  int seconds = 0;
  Play best = shown.get(0);
  Play hardest = null;
  for (Play p : shown) {
    seconds += p.duration;
    if (p.accuracy > best.accuracy) best = p;
    if (p.passed && (hardest == null || p.stars > hardest.stars)) hardest = p;
  }
  String mostSong = "";
  int mostCount = 0;
  for (Play p : shown) {
    int n = 0;
    for (Play q : shown) {
      if (q.song.equals(p.song)) n++;
    }
    if (n > mostCount && p.song.length() > 0) {
      mostCount = n;
      mostSong = p.song;
    }
  }
  int up = 0;
  int down = 0;
  for (Play p : shown) {
    if (p.moodChange() > 0) up++;
    if (p.moodChange() < 0) down++;
  }

  // two tiles side by side fill the space right of the radar
  float w = (statsAreaW() - plateW() - 36) / 2;
  float h = constrain(92 * statsAreaH() / 668, 92, 130);
  statTile(x, y, w, h, "Plays", str(shown.size()), plural(daysWithShownPlays(), "day"), ACCENT);
  statTile(x + w + 10, y, w, h, "Time played", (seconds / 3600) + "h " + nf((seconds / 60) % 60, 2) + "m",
           "avg " + (seconds / max(1, shown.size())) + "s per play", ACCENT);
  statTile(x, y + h + 10, w, h, "Best accuracy", nf(best.accuracy, 0, 2) + "%", best.song, RANK_GOLD);
  statTile(x + w + 10, y + h + 10, w, h, "Hardest pass", hardest == null ? "-" : nf(hardest.stars, 0, 2) + "*",
           hardest == null ? "" : hardest.song + " (" + hardest.mods + ")", MOD_RED);
  statTile(x, y + (h + 10) * 2, w, h, "Most played song", mostCount + "x", mostSong, STYLE_TECH);
  statTile(x + w + 10, y + (h + 10) * 2, w, h, "Plays that changed my mood", "+" + up + " / -" + down,
           up + " up, " + down + " down, " + (shown.size() - up - down) + " the same", MOOD_UP);

  // average accuracy per mod as bars
  float by = y + (h + 10) * 3 + 6;
  noStroke();
  fill(0, 0, 0, 120);
  rect(x, by, w * 2 + 10, height - by - 14, 8);
  fill(INK);
  useBold(true);
  textSize(12);
  textAlign(LEFT, TOP);
  text("Average accuracy per mod", x + 12, by + 10);
  useBold(false);
  float rowY = by + 34;
  float rowH = min(22, (height - by - 50) / max(1, groups.size()));
  for (ModGroup g : groups) {
    fill(g.colour);
    textSize(11);
    textAlign(LEFT, CENTER);
    text(g.name, x + 12, rowY + rowH / 2);
    float bw = map(constrain(g.avgAccuracy(), 80, 100), 80, 100, 0, w * 2 - 130);
    noStroke();
    fill(g.colour, 180);
    rect(x + 62, rowY + 4, bw, rowH - 8, 3);
    fill(INK);
    textAlign(LEFT, CENTER);
    text(nf(g.avgAccuracy(), 0, 2) + "%", x + 68 + bw, rowY + rowH / 2);
    rowY += rowH;
  }
}

int daysWithShownPlays() {
  int n = 0;
  for (int d = 0; d < days.size(); d++) {
    if (shownOn(days.get(d)).size() > 0) n++;
  }
  return n;
}

void statTile(float x, float y, float w, float h, String title, String big, String small, color c) {
  noStroke();
  fill(0, 0, 0, 140);
  rect(x, y, w, h, 8);
  fill(c);
  rect(x, y + 10, 4, h - 20, 2);
  fill(MUTED);
  textSize(11);
  textAlign(LEFT, TOP);
  text(title, x + 14, y + 10);
  fill(INK);
  useBold(true);
  textSize(22);
  text(big, x + 14, y + 28);
  useBold(false);
  fill(MUTED);
  textSize(10);
  String[] lines = wrapText(small, w - 24, 1);
  if (lines.length > 0) text(lines[0], x + 14, y + h - 22);
}

void drawStatsLegend(float lx, float y) {
  y += 34;
  legendHeading("Radar = one shape per mod", lx, y);
  y += 20;
  y = legendText("Further out = better (or more). Each corner is scaled:", lx, y);
  y += 6;
  String[] help = {
    "Accuracy: 80% in the middle, 100% at the edge",
    "Stars: average difficulty, edge = 8*",
    "Full combos: share of plays with 0 misses",
    "Few misses: edge = 0 misses, middle = 15+",
    "Mood lift: middle = -1, edge = +1 per play",
    "Plays: compared with my most used mod"
  };
  for (int i = 0; i < help.length; i++) {
    fill(INK);
    textSize(11);
    textAlign(LEFT, TOP);
    text(help[i], lx, y);
    y += 16;
  }
  y += 12;
  legendHeading("Tiles = my totals and records", lx, y);
  y += 20;
  legendText("They change with the filters, e.g. pick 'uni' to see only plays at uni.", lx, y);
}
