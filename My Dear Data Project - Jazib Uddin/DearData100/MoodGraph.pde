// View 2: "Does osu! cheer me up?" as a line graph across the weeks.
//
// For every day I played: the dashed line is my average mood BEFORE
// playing, the solid line is my average mood AFTER. The bar between them
// shows the change (white = osu! cheered me up, pink = it made it worse).
// Days are spaced by the calendar, so breaks show up as gaps, and the
// shaded bands are weeks (Monday to Sunday) with that week's average change.
// Under the graph every play is a small square, so all of them are shown.
// Only plays that pass the filter buttons are used.

final int SQ_SIZE = 5;    // size of one play's square
final int SQ_COLS = 3;    // squares side by side under each day

// filled in while drawing, so a click can find the square under the mouse
ArrayList<Play> squarePlays = new ArrayList<Play>();
ArrayList<PVector> squarePos = new ArrayList<PVector>();

// "2026-10-22" -> days since 1970, so dates can be placed on a timeline.
long dayNumber(String isoDate) {
  try {
    return java.time.LocalDate.parse(isoDate).toEpochDay();
  } catch (Exception e) {
    return 0;
  }
}

// 0 = Monday ... 6 = Sunday
int weekday(long dayNum) {
  return java.time.LocalDate.ofEpochDay(dayNum).getDayOfWeek().getValue() - 1;
}

float moodLeft() { return MARGIN + 34; }
float moodRight() { return width - LEGEND_WIDTH - MARGIN - 10; }
float moodTop() { return LIST_TOP + 44; }
float moodBottom() { return height - 230; }

// Mood 1..5 -> y on the graph
float moodGraphY(float mood) {
  return map(mood, 1, 5, moodBottom(), moodTop());
}

Play drawMoodView() {
  // the timeline runs from the Monday of the first week to the Sunday of
  // the last week, so every week band is the same width
  long first = dayNumber(days.get(0));
  first -= weekday(first);
  long last = dayNumber(days.get(days.size() - 1));
  last += 6 - weekday(last);
  float left = moodLeft();
  float right = moodRight();
  float dayW = (right - left) / (last - first + 1);
  float baseY = height - 100;   // bottom of the square stacks

  // week bands
  long monday = first;
  int week = 1;
  for (long d = monday; d <= last; d += 7) {
    float x0 = max(left, left + (d - first) * dayW);
    float x1 = min(right, left + (d + 7 - first) * dayW);
    noStroke();
    fill(week % 2 == 0 ? color(255, 10) : color(0, 0, 0, 110));
    rect(x0, moodTop() - 34, x1 - x0, baseY - moodTop() + 50);

    float change = averageChange(d, d + 6);
    fill(INK);
    useBold(true);
    textSize(11);
    textAlign(LEFT, TOP);
    text("Week " + week, x0 + 6, moodTop() - 30);
    useBold(false);
    textSize(10);
    if (Float.isNaN(change)) {
      fill(MUTED);
      text("no plays", x0 + 6, moodTop() - 16);
    } else {
      fill(change > 0.005 ? MOOD_UP : (change < -0.005 ? MOOD_DOWN : MUTED));
      text("avg " + (change >= 0 ? "+" : "") + nf(change, 0, 2) + " per play", x0 + 6, moodTop() - 16);
    }
    week++;
  }

  // mood grid lines 1..5
  for (int m = 1; m <= 5; m++) {
    float y = moodGraphY(m);
    stroke(255, m == 3 ? 40 : 20);
    strokeWeight(1);
    line(left, y, right, y);
    fill(MUTED);
    noStroke();
    textSize(10);
    textAlign(RIGHT, CENTER);
    text(m, left - 8, y);
  }
  pushMatrix();
  translate(MARGIN - 4, (moodTop() + moodBottom()) / 2);
  rotate(-HALF_PI);
  textAlign(CENTER, CENTER);
  text("mood (1 = awful, 5 = great)", 0, 0);
  popMatrix();

  // one point per day: average mood before and after
  FloatList xs = new FloatList();
  FloatList before = new FloatList();
  FloatList after = new FloatList();
  squarePlays.clear();
  squarePos.clear();
  String hoveredDay = null;
  float lastLabelX = -1000;

  for (int i = 0; i < days.size(); i++) {
    ArrayList<Play> today = shownOn(days.get(i));
    float x = left + (dayNumber(days.get(i)) - first + 0.5) * dayW;

    // date under each day's squares (skipped if it would hit the last one)
    if (x - lastLabelX > 30) {
      fill(MUTED);
      textSize(9);
      textAlign(CENTER, TOP);
      text(dayLabel(days.get(i)), x, baseY + 6);
      lastLabelX = x;
    }

    if (today.size() == 0) continue;
    float b = 0;
    float a = 0;
    for (Play p : today) {
      b += p.moodBefore;
      a += p.moodAfter;
    }
    b /= today.size();
    a /= today.size();
    xs.append(x);
    before.append(b);
    after.append(a);

    if (abs(mouseX - x) < dayW / 2 && mouseY > moodTop() - 34 && mouseY < baseY) hoveredDay = days.get(i);

    // squares: one per play, stacked up from the base line
    for (int k = 0; k < today.size(); k++) {
      Play p = today.get(k);
      float sx = x - SQ_COLS * (SQ_SIZE + 1) / 2.0 + (k % SQ_COLS) * (SQ_SIZE + 1);
      float sy = baseY - (k / SQ_COLS + 1) * (SQ_SIZE + 1);
      squarePlays.add(p);
      squarePos.add(new PVector(sx, sy));
    }
  }

  // highlight the day under the mouse
  if (hoveredDay != null) {
    float x = left + (dayNumber(hoveredDay) - first + 0.5) * dayW;
    noStroke();
    fill(ACCENT, 40);
    rect(x - dayW / 2, moodTop() - 2, dayW, baseY - moodTop() + 2);
  }

  // the change on each day: a thick bar from before to after
  for (int i = 0; i < xs.size(); i++) {
    float y0 = moodGraphY(before.get(i));
    float y1 = moodGraphY(after.get(i));
    float change = after.get(i) - before.get(i);
    color c = change > 0.001 ? MOOD_UP : (change < -0.001 ? MOOD_DOWN : MOOD_SAME);
    stroke(c, 150);
    strokeWeight(min(10, dayW * 0.45));
    strokeCap(SQUARE);
    line(xs.get(i), y0, xs.get(i), y0 == y1 ? y1 - 1 : y1);
    strokeCap(ROUND);
  }

  // before: dashed line, after: solid line
  for (int i = 1; i < xs.size(); i++) {
    stroke(MUTED);
    strokeWeight(1.5);
    dashedLine(xs.get(i - 1), moodGraphY(before.get(i - 1)), xs.get(i), moodGraphY(before.get(i)));
    stroke(INK);
    strokeWeight(2.5);
    line(xs.get(i - 1), moodGraphY(after.get(i - 1)), xs.get(i), moodGraphY(after.get(i)));
  }
  for (int i = 0; i < xs.size(); i++) {
    noStroke();
    fill(INK);
    ellipse(xs.get(i), moodGraphY(after.get(i)), 7, 7);
    stroke(MUTED);
    strokeWeight(1.5);
    fill(BG);
    ellipse(xs.get(i), moodGraphY(before.get(i)), 6, 6);
  }

  // every play as a square, coloured by its own mood change
  Play hovered = null;
  for (int i = 0; i < squarePlays.size(); i++) {
    Play p = squarePlays.get(i);
    PVector s = squarePos.get(i);
    int change = p.moodChange();
    noStroke();
    fill(change > 0 ? MOOD_UP : (change < 0 ? MOOD_DOWN : MOOD_SAME));
    rect(s.x, s.y, SQ_SIZE, SQ_SIZE);
    if (p == selected) {
      noFill();
      stroke(ACCENT);
      strokeWeight(1.5);
      rect(s.x - 1.5, s.y - 1.5, SQ_SIZE + 3, SQ_SIZE + 3);
    }
    if (mouseX >= s.x - 0.5 && mouseX < s.x + SQ_SIZE + 0.5 && mouseY >= s.y - 0.5 && mouseY < s.y + SQ_SIZE + 0.5) hovered = p;
  }

  fill(MUTED);
  textSize(10);
  textAlign(LEFT, TOP);
  text("Each square = one play (hover or click one)", left, baseY + 22);

  if (hovered == null && hoveredDay != null) drawDayTooltip(hoveredDay);
  return hovered;
}

// The play whose square is under the mouse (uses the last frame's squares).
Play moodPlayUnderMouse() {
  for (int i = 0; i < squarePos.size(); i++) {
    PVector s = squarePos.get(i);
    if (mouseX >= s.x - 0.5 && mouseX < s.x + SQ_SIZE + 0.5 && mouseY >= s.y - 0.5 && mouseY < s.y + SQ_SIZE + 0.5) {
      return squarePlays.get(i);
    }
  }
  return null;
}

// Plays on that date that pass the filters.
ArrayList<Play> shownOn(String date) {
  ArrayList<Play> result = new ArrayList<Play>();
  for (Play p : playsOn(date)) {
    if (p.isShown()) result.add(p);
  }
  return result;
}

// Average mood change per play between two day numbers (inclusive),
// or NaN if there were no (shown) plays.
float averageChange(long fromDay, long toDay) {
  int total = 0;
  int n = 0;
  for (Play p : plays) {
    long d = dayNumber(p.date);
    if (d >= fromDay && d <= toDay && p.isShown()) {
      total += p.moodChange();
      n++;
    }
  }
  if (n == 0) return Float.NaN;
  return total / float(n);
}

void dashedLine(float x1, float y1, float x2, float y2) {
  float len = dist(x1, y1, x2, y2);
  int dashes = max(1, int(len / 6));
  for (int i = 0; i < dashes; i += 2) {
    float t0 = i / float(dashes);
    float t1 = min(1, (i + 1) / float(dashes));
    line(lerp(x1, x2, t0), lerp(y1, y2, t0), lerp(x1, x2, t1), lerp(y1, y2, t1));
  }
}

void drawDayTooltip(String date) {
  ArrayList<Play> today = shownOn(date);
  int up = 0;
  int down = 0;
  int secs = 0;
  for (Play p : today) {
    if (p.moodChange() > 0) up++;
    if (p.moodChange() < 0) down++;
    secs += p.duration;
  }
  Play firstPlay = today.get(0);
  Play lastPlay = today.get(today.size() - 1);
  String s = date + "\n" + plural(today.size(), "play") + ", " + (secs / 60) + "m" + nf(secs % 60, 2) + "s played\n"
             + "Started at mood " + firstPlay.moodBefore + ", ended at " + lastPlay.moodAfter + "\n"
             + up + " up, " + down + " down, net " + (totalMoodChange(today) >= 0 ? "+" : "") + totalMoodChange(today);
  drawTextBox(s);
}

void drawMoodLegend(float lx, float y) {
  y += 34;
  legendHeading("Lines = average mood that day", lx, y);
  y += 22;
  stroke(MUTED);
  strokeWeight(1.5);
  dashedLine(lx, y + 6, lx + 40, y + 6);
  noStroke();
  fill(INK);
  textAlign(LEFT, CENTER);
  textSize(11);
  text("before playing", lx + 50, y + 6);
  y += 20;
  stroke(INK);
  strokeWeight(2.5);
  line(lx, y + 6, lx + 40, y + 6);
  noStroke();
  text("after playing", lx + 50, y + 6);
  y += 28;

  legendHeading("Bar = change that day", lx, y);
  y += 22;
  noStroke();
  fill(MOOD_UP, 150);
  rect(lx + 2, y, 8, 22);
  fill(MOOD_DOWN, 150);
  rect(lx + 102, y, 8, 22);
  fill(INK);
  textAlign(LEFT, CENTER);
  text("cheered me up", lx + 16, y + 11);
  text("made it worse", lx + 116, y + 11);
  y += 38;

  legendHeading("Squares = every play", lx, y);
  y += 22;
  color[] cs = {MOOD_UP, MOOD_DOWN, MOOD_SAME};
  String[] labels = {"mood up", "mood down", "no change"};
  for (int i = 0; i < 3; i++) {
    noStroke();
    fill(cs[i]);
    rect(lx + i * 88, y + 2, 9, 9);
    fill(INK);
    textAlign(LEFT, CENTER);
    text(labels[i], lx + 14 + i * 88, y + 6);
  }
  y += 30;

  legendHeading("Bands = weeks (Mon to Sun)", lx, y);
  y += 22;
  y = legendText("Each week shows its average mood change per play. Gaps between days are days I didn't play.", lx, y);
  y += 16;
  legendText("Use the filters to compare, e.g. home vs uni, or HR vs no mod.", lx, y);
}

// A tooltip box with several lines of text, next to the mouse.
void drawTextBox(String s) {
  textSize(12);
  String[] lines = split(s, '\n');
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
  for (int i = 0; i < lines.length; i++) text(lines[i], tx + 10, ty + 7 + i * 16);
}
