# Grand Theft Toronto

A funny, parody open-world Toronto built in **Godot 4** — not affiliated
with Rockstar Games. The joke is the premise; the city underneath is real:
every building stands on a real footprint from the City of Toronto's
**3D Massing** open data at its surveyed height, on real terrain, in the
real street layout.

**Status: under nightly development.** Every night at midnight (Toronto
time) the city gets a little better — map detail, graphics, building
realism, props, traffic, pedestrians, life. Check the commit history
for the nightly changelog.

## Run it

1. Install [Godot 4.5](https://godotengine.org/download) (free).
2. Clone this repo and import the project (`project.godot`).
3. Press Play. You start over downtown Toronto with the CN Tower in
   front of you.

Headless check (what the nightly build runs):

```sh
godot --headless --quit-after 30 --path .
```

## What's in the city right now

- 24 city chunks, ~12,300 real buildings: downtown, midtown,
  Scarborough and the Bluffs, Brooklawn/Cliffcrest included
- Real terrain from the Ontario DTM, including the Scarborough Bluffs
  escarpment, with gabled roofs on houses
- PBR facade textures (glass, bronze financial towers, office, tile,
  brick, concrete), a bespoke sky, water, roads from OpenStreetMap
- Data pipeline and texture generators in `tools/`

## The plan

Grow this from a real-scale model of Toronto into a living, funny
open-world parody: drivable streets, traffic with opinions, pedestrians,
props, missions nobody asked for, and a wanted level measured in
parking tickets. One improvement at a time, every night.

## Data sources

- City of Toronto Open Data — 3D Massing 2025
  (building height = AVG_HEIGHT = HEIGHT_MSL − SURF_ELEV)
- OpenStreetMap — roads
- Ontario Digital Terrain Model — terrain

## Screenshots

The `shot-city-*.png` files in the root are captured from this project:
wide city view, the Bluffs from over the lake, and the Brooklawn
plateau in Scarborough.
