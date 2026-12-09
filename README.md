# Dear-Data-Project-
Data Collection of my osu! Performance
I logged my osu! plays over several weeks and used Processing to show the data visually in a way inspired by the osu! skin I use.
The primary focus of this project is to log my mood before and after a play, and how it fluctuates across the weeks.

Credits: The character artwork in the background, the menu music and the sound effects are from the Aira × Off Script osu! skin. They are used for decoration only and are not my own work. The gameplay clips are my own recordings.

Structure
What each record holds: one row per play, with date, time, stars, map type, mods, rank, accuracy, misses, duration, place, song, and mood before and after.

How to run it: open DearData100/DearData100.pde in Processing and press Run. No extra libraries are needed.
- Tabs / keys 1-4: Glyphs, Mood, Stats, 3D
- Hover over or click a circle to see a play's details
- Filter buttons show only one map type, mod or place ("c" clears)
- Click a map type in the legend for a preview, and click again for a gameplay clip
- "m" music, "n" sound effects, "r" replay the pop-in, "s" save a PNG
  Also please refrain from spamming "s", the PNGs will save in the screenshots folder.

Where the data lives: DearData100/data/plays.csv.

Progress: I logged 178 plays from 2026-10-22 to 2026-11-24.

          100 logged plays milestone met on: 2026-11-07

Planned Ideas:

- ~~I want to add some pictures to the background to make it look more like the osu! skin~~ Completed.
- ~~I want to add a scroll bar when logs get too cluttered.~~ Completed 2026-11-14.
- ~~I want to add music to the menu that can be paused and played.~~ Completed, using the skin's pause music.
- ~~I want to add short example videos of each map type (jump, speed, hybrid, tech).~~ Completed with animated previews and clips of my own gameplay.
- ~~I want to add filter buttons to show only one map type, mod or place, like uni vs home.~~ Completed.
- ~~I want to add a mood line graph across the weeks.~~ Completed (Mood tab).
- ~~I want to add a stats panel with averages per mod, best accuracy and total time played, in a radar chart.~~ Completed (Stats tab).
- ~~I want to add animated circles that pop in like hit circles when the sketch starts.~~ Completed.
- ~~I learnt about 3D graphics in class and want to implement it without it being out of place.~~ Completed: a 3D skyline where each day is a plate and each play a pillar.
- I could make the glyph circles be spheres. Decided against it to keep the hand-drawn look; spheres are used in the 3D view instead.
- Better quality gameplay clips for GitHub, coming later.
