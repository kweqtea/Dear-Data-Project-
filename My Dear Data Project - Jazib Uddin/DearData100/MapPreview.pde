// Map type previews: hover a map type in the legend and a small animated
// example of that kind of map plays next to it, drawn in code (hit
// circles, approach circles, sliders and a cursor). This is my version of
// "short example videos": no video library or recorded gameplay needed.
//
// Each pattern is a list of hit objects: {x, y, time} for a circle, or
// {x, y, time, endX, endY, endTime} for a slider. x and y go from 0 to 1
// across the little playfield, times are in milliseconds.

float[][] patternFor(String style) {
  if (style.equals("JUMP")) {
    float[][] p = {{0.12, 0.25, 0}, {0.88, 0.75, 300}, {0.15, 0.8, 600}, {0.85, 0.2, 900},
                   {0.5, 0.9, 1200}, {0.5, 0.1, 1500}, {0.1, 0.5, 1800}, {0.9, 0.5, 2100}};
    return p;
  }
  if (style.equals("SPEED")) {
    // a stream: lots of circles close together, very quickly
    float[][] p = new float[16][];
    for (int i = 0; i < 16; i++) {
      float[] o = {0.1 + 0.8 * i / 15, 0.5 + 0.28 * sin(i * 0.45), i * 85};
      p[i] = o;
    }
    return p;
  }
  if (style.equals("HYBRID")) {
    // jumps first, then a stream
    float[][] p = new float[13][];
    float[][] jumps = {{0.15, 0.2, 0}, {0.85, 0.8, 300}, {0.15, 0.8, 600}, {0.85, 0.2, 900}};
    for (int i = 0; i < 4; i++) p[i] = jumps[i];
    for (int i = 0; i < 9; i++) {
      float[] o = {0.85 - 0.7 * i / 8, 0.25 + 0.5 * i / 8, 1200 + i * 90};
      p[4 + i] = o;
    }
    return p;
  }
  if (style.equals("READING")) {
    // overlapping, out-of-order notes that are hard to read
    float[][] p = {{0.45, 0.5, 0}, {0.55, 0.45, 260}, {0.48, 0.36, 520}, {0.3, 0.62, 780},
                   {0.62, 0.62, 1040}, {0.4, 0.42, 1300}, {0.82, 0.3, 1560}, {0.2, 0.3, 1820}};
    return p;
  }
  if (style.equals("TECH")) {
    // sliders and an awkward rhythm
    float[][] p = {{0.12, 0.72, 0, 0.4, 0.28, 350}, {0.55, 0.35, 480}, {0.63, 0.5, 560},
                   {0.78, 0.78, 800, 0.88, 0.22, 1000}, {0.5, 0.82, 1250},
                   {0.32, 0.5, 1400, 0.1, 0.2, 1700}};
    return p;
  }
  // ALT: a spaced stream you have to alternate on
  float[][] p = new float[10][];
  for (int i = 0; i < 10; i++) {
    float[] o = {0.1 + 0.09 * i, i % 2 == 0 ? 0.3 : 0.7, i * 130};
    p[i] = o;
  }
  return p;
}

String patternText(String style) {
  if (style.equals("JUMP")) return "Big cursor jumps between far apart circles";
  if (style.equals("SPEED")) return "Streams: many close circles, tapped fast";
  if (style.equals("HYBRID")) return "A mix: jumps, then a stream";
  if (style.equals("READING")) return "Overlapping notes that are hard to read";
  if (style.equals("TECH")) return "Sliders and awkward rhythms";
  return "Spaced streams, alternating fingers";
}

// Time an object ends (sliders end later than they start).
float endTime(float[] o) {
  return o.length > 3 ? o[5] : o[2];
}

// Where the object is at time t (a slider's ball moves along it).
PVector objectPos(float[] o, float t) {
  if (o.length > 3 && t > o[2]) {
    float k = constrain((t - o[2]) / (o[5] - o[2]), 0, 1);
    return new PVector(lerp(o[0], o[3], k), lerp(o[1], o[4], k));
  }
  return new PVector(o[0], o[1]);
}

// The cursor: between two objects it glides from one to the next.
PVector cursorAt(float[][] p, float t) {
  if (t <= p[0][2]) return objectPos(p[0], 0);
  for (int i = 0; i < p.length; i++) {
    if (t <= endTime(p[i])) return objectPos(p[i], t);
    if (i + 1 < p.length && t < p[i + 1][2]) {
      PVector a = objectPos(p[i], endTime(p[i]));
      PVector b = objectPos(p[i + 1], p[i + 1][2]);
      float k = (t - endTime(p[i])) / (p[i + 1][2] - endTime(p[i]));
      k = k * k * (3 - 2 * k);   // ease in and out
      return PVector.lerp(a, b, k);
    }
  }
  return objectPos(p[p.length - 1], t);
}

void drawMapPreview(String style, float px, float py) {
  drawMapPreview(style, px, py, true);
}

// withPanel = false draws only the playfield (used scaled up in Clips.pde).
void drawMapPreview(String style, float px, float py, boolean withPanel) {
  float w = 270;
  float h = 170;
  float[][] p = patternFor(style);
  float approach = style.equals("READING") ? 1000 : 500;
  float period = endTime(p[p.length - 1]) + 900;
  float t = millis() % period - 300;

  // panel
  if (withPanel) drawPreviewPanel(style, px, py, w, h);

  // the little playfield
  float fx = px + 24;
  float fy = py + 50;
  float fw = w - 48;
  float fh = h - 66;
  float cr = style.equals("SPEED") || style.equals("ALT") ? 9 : 12;   // circle radius
  color c = style.equals("HYBRID") ? ACCENT : styleColour(style);

  // later objects are drawn first, so earlier ones sit on top (like in game)
  for (int i = p.length - 1; i >= 0; i--) {
    float[] o = p[i];
    float start = o[2] - approach;
    float end = endTime(o);
    if (t < start || t > end + 200) continue;
    float x = fx + o[0] * fw;
    float y = fy + o[1] * fh;

    if (t > end) {
      // hit: a ring that grows and fades
      float k = (t - end) / 200;
      PVector e = objectPos(o, end);
      noFill();
      stroke(c, 255 * (1 - k));
      strokeWeight(2);
      ellipse(fx + e.x * fw, fy + e.y * fh, cr * 2 * (1 + k), cr * 2 * (1 + k));
      continue;
    }
    float fade = constrain((t - start) / (approach * 0.4), 0, 1);

    if (o.length > 3) {
      // slider body
      stroke(c, 120 * fade);
      strokeWeight(cr * 2);
      line(x, y, fx + o[3] * fw, fy + o[4] * fh);
      stroke(255, 120 * fade);
      strokeWeight(1);
      noFill();
      ellipse(fx + o[3] * fw, fy + o[4] * fh, cr * 2, cr * 2);
    }
    // circle with its combo number
    PVector pos = objectPos(o, t);
    stroke(255, 255 * fade);
    strokeWeight(1.5);
    fill(c, 200 * fade);
    ellipse(fx + pos.x * fw, fy + pos.y * fh, cr * 2, cr * 2);
    fill(BG, 255 * fade);
    noStroke();
    textSize(cr);
    textAlign(CENTER, CENTER);
    text((i % 8) + 1, fx + pos.x * fw, fy + pos.y * fh - 1);
    // approach circle closing in until the hit time
    if (t < o[2]) {
      float k = (t - start) / approach;
      noFill();
      stroke(c, 255 * fade);
      strokeWeight(1.5);
      float ar = lerp(cr * 3, cr, k);
      ellipse(x, y, ar * 2, ar * 2);
    }
  }

  // cursor with a short trail
  for (int k = 6; k >= 0; k--) {
    PVector cp = cursorAt(p, t - k * 18);
    noStroke();
    fill(255, 210, 80, k == 0 ? 255 : 120 - k * 15);
    float s = k == 0 ? 9 : 7 - k * 0.6;
    ellipse(fx + cp.x * fw, fy + cp.y * fh, s, s);
  }
}

void drawPreviewPanel(String style, float px, float py, float w, float h) {
  fill(10, 6, 9, 245);
  stroke(style.equals("HYBRID") ? ACCENT : styleColour(style));
  strokeWeight(2);
  rect(px, py, w, h, 8);
  noStroke();
  fill(INK);
  useBold(true);
  textSize(12);
  textAlign(LEFT, TOP);
  text(style.charAt(0) + style.substring(1).toLowerCase() + " maps", px + 12, py + 8);
  useBold(false);
  fill(MUTED);
  textSize(10);
  text(patternText(style), px + 12, py + 25);

}
