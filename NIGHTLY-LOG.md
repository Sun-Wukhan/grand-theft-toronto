# Grand Theft Toronto: Nightly Log

## 2026-12-05 (first nightly run)
- Theme: (f) gameplay, first step toward the parody open world.
- Sync check: GitHub main head e1952f5. Blob SHAs for city.gd, project.godot and README.md matched the stage exactly. The stage was ahead of GitHub, not behind: props.gd, props_placement.json and the Props node in main.tscn (placed by the Blender assets job) existed locally but were not yet on GitHub. No divergence from GitHub, so the run proceeded and pushed those files.
- Asset integration: no new .glb files in the Blender pack beyond the 45 already in assets/props. The existing 43 prop placements in props_placement.json were verified live in the headless run (props.gd placed 43 props).
- Improvement: new player.gd, a walkable explorer rig added as a separate Player node in main.tscn. Orange capsule spawn on Front Street near the CN Tower and Rogers Centre, WASD and arrow key movement, Q and E turning, Shift to hurry, F toggles the player camera. city.gd is untouched and its capture cameras behave as before. No gravity or building collision yet.
- Verification: Godot 4.5 headless, exit 0, 12,333 buildings kept, 43 props placed, player spawned, no script errors. Same pre-existing warnings as the baseline run (image resource warnings and dummy renderer RID leaks at exit). Screenshots were not refreshed in headless mode, same as baseline.
- Push: text files via GitHub connector push-files in one batch under 1 MB (props.gd, props_placement.json, main.tscn, player.gd, NIGHTLY-LOG.md). Commit SHA recorded in the run report.
