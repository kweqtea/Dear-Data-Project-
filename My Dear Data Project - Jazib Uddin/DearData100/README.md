# osu! plays (Dear Data 100 sketch)

Open `DearData100.pde` in Processing 4 and press Run. No extra libraries are needed (it uses the built-in P2D/P3D renderers).

The same `Play` objects are shown in four views (tabs at the top, or keys 1-4):

1. **Glyphs**: one hit circle per play, one row per day. Circles pop in like osu! hit circles when the sketch starts (press `r` to replay). Click (or hover) a map type in the legend, under "Arc colour = map type", to see an animated example of that kind of map; click it again to close it.
2. **Mood**: my average mood before (dashed) and after (solid) playing, day by day across the weeks, with every play as a small square underneath.
3. **Stats**: a radar chart per mod (accuracy, stars, full combos, misses, mood lift, plays) and tiles with totals and records (time played, best accuracy, hardest pass...).
4. **3D**: every play as a sphere on a pillar in a 3D skyline of days. Drag to turn, wheel to zoom, click a sphere to select it.

The filter buttons under the title (map type, mod, place) work in every view, e.g. "uni" vs "home". Press `c` to clear them.

- `DearData100.pde` loads the data, lays out one bar per day, draws the background, title, tabs and legend, and handles the mouse and keys.
- `Play.pde` is the class: each CSV row becomes one `Play` object that stores and draws itself (including its pop-in animation).
- `Mods.pde` draws the mod marks and the hand-drawn circle (used by the glyphs and the legend).
- `Filters.pde`: `FilterButton` and `FilterBar` classes for the filter buttons.
- `MoodGraph.pde`: the mood view.
- `Stats.pde`: the `ModGroup` class (one object per mod) and the radar chart and tiles.
- `View3D.pde`: the 3D view, drawn into a P3D `PGraphics`.
- `MapPreview.pde`: the animated map type examples in the legend.
- `Clips.pde`: click a map type in the legend a second time to open a big overlay that plays a short clip of my own gameplay for that map type (click outside or Esc to close, click the clip to pause). Each clip is a folder of numbered pictures, `data/clips/<maptype>/0001.jpg, 0002.jpg, ...` (15 per second) plus `audio.wav` for its sound (the menu music pauses while it plays), so no video library is needed. Without a clip it shows the animated example big instead.
- `Sounds.pde`: short sound effects from my skin for hovering and clicking plays, changing view, filters, map previews, music on/off, `r` and `s`. They are in `data/sfx/` (16-bit WAV, one file per action, swap any by replacing the file). Press `n` or click the SFX button to turn them off.
- `Music.pde`: menu music (my skin's pause loop) that loops in the background. Press `m` or click the Music button next to the tabs to pause/play. It uses Java's built-in sound, so no library is needed. The file must be `data/menu-music.wav` (16-bit WAV). Without it the sketch runs silently and the button says "no music".
- `data/plays.csv` holds only the header row. Add one row per play, or keep your log in Excel and save it as "CSV UTF-8" over this file. Until it has rows, the sketch shows a "No plays logged yet" message.

Keep the folder layout: the folder must be called `DearData100`, with all the `.pde` files inside it and the CSV in `data/`.

Styled after my osu! skin: dark red background, rank and mod colours from the skin. Everything except the two background pictures is drawn in code.

## Art credit

The two faded pictures behind the chart, the background music and the sound effects are not my work. They all come from the **Aira × Off Script** osu! skin (the pictures are cropped from its song select screen) and are used only as background decoration. Credit to the skin's creators:

- `data/art-left.png`: the guitar corner (bottom left)
- `data/art-right.png`: "Aira" with the "BLEH!!" text (bottom right)
- `data/menu-music.wav`: the skin's pause-loop sound, converted to WAV, used as background music
- `data/sfx/*.wav`: the skin's interface sounds, trimmed and converted to WAV (hover = click-short, select = menuhit, tab = click-short-confirm, filter-on/off = check-on/check-off, preview-open = select-difficulty, preview-close = click-close, music-play/pause = pause-continue-click/pause-back-click, replay = pause-retry-click, screenshot = sectionpass)

| Field | Shown as |
|---|---|
| rank | circle colour and letter (X = SS, F = failed; X/S silver with HD or FL) |
| stars | circle size |
| accuracy | arc round the circle (empty = 80% or less, full = 100%) |
| mapStyle | arc colour: jump pink, speed white, hybrid pink+white, reading orange, tech teal |
| misses | paint drips (none = full combo, up to 4 for 11+) |
| mods (e.g. `HD+DT`, `NM` = none) | DT red ring, NC purple dashed ring, HT green half ring, HD faded circle; on the left: HR red spike, EZ green spike, FL red dot, NF green ring, RX blue square |
| moodBefore, moodAfter | stem on the right: white arrow up = happier, red arrow down = worse |
| time | order within the day (busy days wrap onto more lines) |
| song, difficulty | "Song [Difficulty]" in the hover tooltip; in the card you get by clicking a circle, the song with the difficulty on the line below (long names wrap) |
| duration (m:ss, e.g. `2:27`; also 2m27s or seconds) | card: "Duration: 2m27s  Attempt: #1" |
| attempt, energy, place, note | hover tooltip and card |

The right-hand column adds up each day's mood changes. Click a circle (or a square in the mood view, or a sphere in 3D) to pin its details in the card at the bottom right (it stays until you click another). Press `s` to save a PNG into a `screenshots` folder inside the sketch folder (Processing creates it the first time). Each file is named with the date and time, e.g. `dear-data-2026-10-22_235930.png`.
