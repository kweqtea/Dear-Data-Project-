// View 4: a 3D skyline of every play (uses P3D, from the 3D graphics class).
//
// The floor is my calendar: one plate per day I played, left to right,
// with that day's plays lined up from front to back.
// Each play is a sphere on a pillar:
//   height of the pillar = stars (harder map = taller)
//   pillar colour        = map type (same colours as the arcs)
//   sphere colour        = rank (same colours as the circles)
//   sphere size          = accuracy (bigger = more accurate)
//   plate colour         = that day's mood change (white = up, pink = down)
// Drag to turn it, mouse wheel to zoom, click a sphere to select that play.
//
// The 3D scene is drawn into its own PGraphics (g3) and then placed on the
// 2D sketch like an image, so the rest of the sketch stays 2D.

PGraphics g3;
float rotX = -0.6;      // tilt (looking down at the floor)
float rotY = -0.5;      // turn
float zoom3D = 1.2;
boolean dragging3D = false;
int lastTouch3D = 0;    // millis() of the last drag, auto-spin waits after it
float[] sx3;            // where each play's sphere ended up on screen
float[] sy3;

final float DAY_GAP_3D = 18;     // distance between days on the floor
final float PLAY_GAP_3D = 11;    // distance between plays in a day
final float STAR_HEIGHT = 26;    // pillar height per star

float area3DX() { return MARGIN - 8; }
float area3DY() { return LIST_TOP + 6; }

void setup3D() {
  int w = width - LEGEND_WIDTH - MARGIN * 2 + 16;
  int h = height - LIST_TOP - 20;
  if (g3 != null) g3.dispose();   // free the old one after a resize
  g3 = createGraphics(w, h, P3D);
  sx3 = new float[plays.size()];
  sy3 = new float[plays.size()];
}

Play drawView3D() {
  if (!dragging3D && millis() - lastTouch3D > 3000) rotY += 0.002;   // slow spin

  long first = dayNumber(days.get(0));
  long last = dayNumber(days.get(days.size() - 1));
  float floorW = (last - first) * DAY_GAP_3D;

  g3.beginDraw();
  g3.clear();                          // see-through, so my background shows
  g3.textFont(bodyFont);
  g3.sphereDetail(14);
  g3.ambientLight(110, 95, 100);
  g3.directionalLight(255, 235, 240, -0.3, 0.7, -0.6);
  // ortho = no perspective, so spheres stay round and nothing near the
  // camera looks stretched (like an isometric city)
  g3.ortho();
  g3.pushMatrix();
  g3.translate(g3.width / 2, g3.height * 0.62, 0);
  // 916 x 668 is the 3D area at the normal window size; a bigger
  // (maximised) window makes the whole scene bigger to match
  g3.scale(zoom3D * min(g3.width / 916.0, g3.height / 668.0));
  g3.rotateX(rotX);
  g3.rotateY(rotY);

  for (int d = 0; d < days.size(); d++) {
    ArrayList<Play> today = playsOn(days.get(d));
    float x = (dayNumber(days.get(d)) - first) * DAY_GAP_3D - floorW / 2;
    float depth = today.size() * PLAY_GAP_3D;

    // the day's plate, tinted by the mood change that day
    int change = totalMoodChange(today);
    g3.noStroke();
    if (change > 0) g3.fill(MOOD_UP, 120);
    else if (change < 0) g3.fill(MOOD_DOWN, 140);
    else g3.fill(70, 60, 66, 160);
    g3.pushMatrix();
    g3.translate(x, 2, 0);
    g3.box(DAY_GAP_3D * 0.75, 3, depth);
    g3.popMatrix();

    // date written flat on the floor in front of the plate
    g3.pushMatrix();
    g3.translate(x, 0, depth / 2 + 14);
    g3.rotateX(HALF_PI);
    g3.rotateZ(-HALF_PI);
    g3.fill(INK);
    g3.textSize(9);
    g3.textAlign(LEFT, CENTER);
    g3.text(dayLabel(days.get(d)), 0, 0);
    g3.popMatrix();

    for (int i = 0; i < today.size(); i++) {
      Play p = today.get(i);
      float z = -depth / 2 + (i + 0.5) * PLAY_GAP_3D;
      drawPlay3D(p, x, z);
    }
  }
  drawStarScale(-floorW / 2 - 30);
  g3.popMatrix();
  g3.endDraw();

  image(g3, area3DX(), area3DY());
  return play3DUnderMouse();
}

// One play: pillar + sphere. Also remembers where it lands on screen.
void drawPlay3D(Play p, float x, float z) {
  int index = plays.indexOf(p);
  float h = constrain(p.stars, 0, MAX_STARS) * STAR_HEIGHT;

  if (!p.isShown()) {
    g3.noStroke();
    g3.fill(255, 40);
    g3.pushMatrix();
    g3.translate(x, -2, z);
    g3.box(3);
    g3.popMatrix();
    sx3[index] = -1000;
    return;
  }

  // drop in from above when the view opens, like the 2D pop-in
  float t = p.popTime();
  float drop = t < 0 ? -t * 0.8 : 0;

  g3.stroke(styleColour(p.mapStyle.equals("HYBRID") ? "JUMP" : p.mapStyle));
  if (p.mapStyle.equals("HYBRID")) {
    // hybrid pillars alternate pink and white, like the hybrid arc
    for (int k = 0; k < 6; k++) {
      g3.stroke(k % 2 == 0 ? ACCENT : INK);
      g3.strokeWeight(1.5);
      g3.line(x, -h * k / 6, z, x, -h * (k + 1) / 6, z);
    }
  } else {
    g3.strokeWeight(1.5);
    g3.line(x, 0, z, x, -h, z);
  }

  float r = map(constrain(p.accuracy, MIN_ACCURACY, 100), MIN_ACCURACY, 100, 2.5, 7.5);
  g3.noStroke();
  g3.fill(rankColour(p.rankLetter(), p.hasMod("HD") || p.hasMod("FL")));
  g3.pushMatrix();
  g3.translate(x, -h - drop, z);
  g3.sphere(r);
  if (p == selected) {
    g3.noFill();
    g3.stroke(ACCENT);
    g3.strokeWeight(2);
    g3.sphereDetail(8);
    g3.sphere(r + 5);
    g3.sphereDetail(14);
  }
  sx3[index] = area3DX() + g3.screenX(0, 0, 0);
  sy3[index] = area3DY() + g3.screenY(0, 0, 0);
  g3.popMatrix();
}

// A pole at the left end with marks at 2, 4, 6 and 8 stars.
void drawStarScale(float x) {
  g3.stroke(255, 120);
  g3.strokeWeight(1);
  g3.line(x, 0, 0, x, -MAX_STARS * STAR_HEIGHT, 0);
  g3.fill(INK);
  g3.textSize(10);
  g3.textAlign(RIGHT, CENTER);
  for (int s = 2; s <= MAX_STARS; s += 2) {
    float y = -s * STAR_HEIGHT;
    g3.line(x - 4, y, 0, x + 4, y, 0);
    g3.text(s + "*", x - 6, y, 0);
  }
}

// The shown play whose sphere is nearest the mouse (within 10 pixels).
Play play3DUnderMouse() {
  Play best = null;
  float bestD = 10;
  for (int i = 0; i < plays.size(); i++) {
    float d = dist(mouseX, mouseY, sx3[i], sy3[i]);
    if (d < bestD) {
      bestD = d;
      best = plays.get(i);
    }
  }
  return best;
}

void start3DDrag() {
  Play p = play3DUnderMouse();
  if (p != null) {
    selected = p;
    playSfx("select");
    return;
  }
  if (mouseX < width - LEGEND_WIDTH && mouseY > LIST_TOP) dragging3D = true;
}

void drag3D() {
  if (!dragging3D) return;
  rotY += (mouseX - pmouseX) * 0.01;
  rotX = constrain(rotX - (mouseY - pmouseY) * 0.01, -1.5, 0.1);
  lastTouch3D = millis();
}

void zoom3D(float clicks) {
  zoom3D = constrain(zoom3D - clicks * 0.08, 0.5, 2.5);
}

void draw3DLegend(float lx, float y) {
  y += 34;
  legendHeading("Every play is a sphere on a pillar", lx, y);
  y += 22;
  String[] lines = {
    "Height = stars (harder = taller)",
    "Sphere colour = rank",
    "Sphere size = accuracy",
    "Pillar colour = map type",
    "Floor plates = days, left to right",
    "Plate colour = that day's mood change",
  };
  for (int i = 0; i < lines.length; i++) {
    fill(INK);
    textSize(11);
    textAlign(LEFT, TOP);
    text(lines[i], lx, y);
    y += 17;
  }
  y += 10;

  // small samples of the colours used
  legendHeading("Colours", lx, y);
  y += 22;
  String[] letters = {"S", "A", "B", "C", "D"};
  for (int i = 0; i < letters.length; i++) {
    noStroke();
    fill(rankColour(letters[i], false));
    ellipse(lx + 8 + i * 26, y + 6, 12, 12);
    fill(MUTED);
    textSize(9);
    textAlign(CENTER, TOP);
    text(letters[i], lx + 8 + i * 26, y + 14);
  }
  noStroke();
  fill(MOOD_UP, 150);
  rect(lx + 150, y, 18, 10);
  fill(MOOD_DOWN, 150);
  rect(lx + 200, y, 18, 10);
  fill(MUTED);
  textAlign(CENTER, TOP);
  text("up", lx + 159, y + 14);
  text("down", lx + 209, y + 14);
  y += 40;

  legendHeading("Controls", lx, y);
  y += 20;
  legendText("Drag to turn, wheel to zoom, click a sphere to see that play below. It spins slowly when left alone.", lx, y);
}
