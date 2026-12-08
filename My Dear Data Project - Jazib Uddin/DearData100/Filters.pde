// Filter buttons under the title: pick one map type, one mod and/or one
// place (home vs uni) and every view only shows the plays that match.
// Plays that don't match are faded out, not deleted, so all of them are
// still loaded and counted.
//
// Two classes: FilterButton (one button) and FilterBar (the row of them).

class FilterButton {
  String group;   // "type", "mod" or "place"
  String value;   // e.g. "JUMP", "HR", "UNI", or "ALL"
  String label;   // what the button says
  int count;      // how many plays have this value
  float x, y, w, h;

  FilterButton(String group, String value, String label, int count) {
    this.group = group;
    this.value = value;
    this.label = label;
    this.count = count;
  }

  boolean isUnderMouse() {
    return mouseX > x && mouseX < x + w && mouseY > y && mouseY < y + h;
  }

  void display(boolean active) {
    boolean over = isUnderMouse();
    noStroke();
    if (active) fill(ACCENT);
    else fill(0, 0, 0, over ? 220 : 150);
    rect(x, y, w, h, h / 2);
    if (!active) {
      stroke(255, over ? 120 : 45);
      strokeWeight(1);
      noFill();
      rect(x, y, w, h, h / 2);
    }
    noStroke();
    fill(active || over ? INK : MUTED);
    textSize(10);
    textAlign(CENTER, CENTER);
    text(label, x + w / 2, y + h / 2 - 1);
  }
}

class FilterBar {
  ArrayList<FilterButton> buttons = new ArrayList<FilterButton>();
  // the chosen value in each group, "ALL" = no filter
  String type = "ALL";
  String mod = "ALL";
  String place = "ALL";
  String lastClicked = "";   // value of the last button clicked (for its sound)
  float[] groupLabelX = new float[3];
  float y;

  FilterBar(ArrayList<Play> plays) {
    addGroup("type", STYLES, plays);
    addGroup("mod", KNOWN_MODS, plays);
    String[] places = {"HOME", "UNI", "OTHER"};
    addGroup("place", places, plays);
  }

  // One "all" button, then a button for each value that appears in the data.
  void addGroup(String group, String[] values, ArrayList<Play> plays) {
    buttons.add(new FilterButton(group, "ALL", "all", plays.size()));
    for (int i = 0; i < values.length; i++) {
      int n = 0;
      for (Play p : plays) {
        if (matches(p, group, values[i])) n++;
      }
      if (n > 0) buttons.add(new FilterButton(group, values[i], values[i].toLowerCase(), n));
    }
  }

  // Place the buttons in one row starting at (x, y), with a label before
  // each group.
  void layout(float x, float y, float maxW) {
    this.y = y;
    useBold(false);
    textSize(10);
    float bx = x;
    String lastGroup = "";
    int g = -1;
    for (FilterButton b : buttons) {
      if (!b.group.equals(lastGroup)) {
        if (g >= 0) bx += 12;               // gap between groups
        g++;
        groupLabelX[g] = bx;
        bx += textWidth(groupTitle(b.group)) + 6;
        lastGroup = b.group;
      }
      b.w = textWidth(b.label) + 14;
      b.h = 18;
      b.x = bx;
      b.y = y;
      bx += b.w + 4;
    }
    if (bx - x > maxW) println("Filter buttons are wider than the space for them");
  }

  String groupTitle(String group) {
    if (group.equals("type")) return "Map:";
    if (group.equals("mod")) return "Mod:";
    return "Place:";
  }

  void display() {
    String[] groups = {"type", "mod", "place"};
    fill(MUTED);
    textSize(10);
    textAlign(LEFT, CENTER);
    for (int i = 0; i < 3; i++) text(groupTitle(groups[i]), groupLabelX[i], y + 8);
    for (FilterButton b : buttons) b.display(chosen(b.group).equals(b.value));
  }

  String chosen(String group) {
    if (group.equals("type")) return type;
    if (group.equals("mod")) return mod;
    return place;
  }

  // Returns true if the click hit a button (and changes that group).
  boolean click() {
    for (FilterButton b : buttons) {
      if (b.isUnderMouse()) {
        lastClicked = b.value;
        if (b.group.equals("type")) type = b.value;
        if (b.group.equals("mod")) mod = b.value;
        if (b.group.equals("place")) place = b.value;
        return true;
      }
    }
    return false;
  }

  void clear() {
    type = "ALL";
    mod = "ALL";
    place = "ALL";
  }

  boolean isActive() {
    return !type.equals("ALL") || !mod.equals("ALL") || !place.equals("ALL");
  }

  // Does play p pass all three filters?
  boolean accepts(Play p) {
    return matches(p, "type", type) && matches(p, "mod", mod) && matches(p, "place", place);
  }

  boolean matches(Play p, String group, String value) {
    if (value.equals("ALL")) return true;
    if (group.equals("type")) return p.mapStyle.equals(value);
    if (group.equals("mod")) return value.equals("NM") ? p.mods.equals("NM") : p.hasMod(value);
    return p.place.equalsIgnoreCase(value);
  }

  int countShown() {
    int n = 0;
    for (Play p : plays) {
      if (accepts(p)) n++;
    }
    return n;
  }

  // e.g. "jump, HR, at uni"
  String describe() {
    StringList parts = new StringList();
    if (!type.equals("ALL")) parts.append(type.toLowerCase());
    if (!mod.equals("ALL")) parts.append(mod.equals("NM") ? "no mod" : mod);
    if (!place.equals("ALL")) parts.append("at " + place.toLowerCase());
    return join(parts.array(), ", ");
  }
}
