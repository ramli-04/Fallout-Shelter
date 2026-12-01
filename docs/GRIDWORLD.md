# GridWorld

GridWorld is the default layout for a new Godot game. Seed 42 generates a
1,280 × 1,280 metre city on 512 × 512 tiles of 2.5 metres. The 256 logical chunks
contain 32 × 32 tiles each. In Godot, X and Z are horizontal, and Y is
elevation. The existing simulation uses ten planar units per metre.

The social scenario supports up to 800 agents. Clear spawn locations and
vehicle bays depend on the world settings and vehicle ownership rate.

## Generate and inspect a map

Start the game in Godot 4.7.2. Under **Settings → Procedural City**, set the
seed, width, height, tile size, road and building densities, vegetation
density, and zoning weights. Use **Generate map** to apply the settings.
The preview can show the logical grid, chunk boundaries, and building
footprints. The existing navigation overlay is available with **F8**.
Generation controls lock during a run. Clearing **GridWorld** re-enables the
legacy size presets. Earlier saved worlds still load through the same
validation path.

The Python API preserves the legacy default for existing callers. Use
`generate(42, layout_mode="grid")` to generate GridWorld explicitly. Python
uses NumPy and Shapely from the local project environment. The generator
does not need the Docker inference service.

## How the systems fit together

1. The existing Python scheduler produces geography, district anchors, and
   shelter reservations. GridWorld uses exact configured dimensions.
2. The street planner places integer-grid boulevards, subdivides intervals
   with secondary and local streets, and removes segments crossing reserved
   land. The existing planar builder nodes all ground intersections, adds
   the Alder Court access and shelter spurs, and connects the elevated
   highway through explicit ramps.
3. Closed ground road loops produce blocks. A seeded weighted draw assigns a
   zone to each block. Green blocks exclude ordinary frontage development.
   Existing district names and dedicated municipal parcels still determine
   required destinations. The zoning settings are sampling weights, so
   realized block counts vary by seed.
4. Frontage candidates reserve complete building envelopes and entrances
   before vegetation is placed. Regular buildings on axial streets use
   envelopes sized in tile increments. A compact flag grid records roads,
   sidewalks, buildings, vegetation, parking, infrastructure, projected
   elevated roads, and junction crossing markers. Separate geometry and
   graph data represent ramps and heights.
5. Python validates road connectivity, obstructions, shelter approaches,
   parcels, parking and the packed layer payload. Godot validates the
   handoff, then builds its vehicle graph, pedestrian free-space graph,
   spatial indexes, and spawn slots. Closures and dynamic occupancy use the
   existing runtime systems.
6. Godot batches terrain and road geometry and instances vegetation through
   the existing renderer. A visual batch may group adjacent logical chunks
   to keep the batch width near 120 metres. Collision bodies and navigation
   remain camera independent.

The world archive records the generator version, seed, input settings,
random streams, semantic destinations, and a hash over its canonical
content. Population, scenario, event and behavior seeds remain separately
configurable. External LLM timing and responses can still vary between runs.

The current implementation keeps compatibility connectors, municipal
parcels, and building geometry in the existing continuous coordinates.
The grid stores their reserved footprint. The pedestrian graph is the
existing obstacle-aware free-space graph, with existing sidewalk, crossing,
and entrance geometry. It does not yet use a sidewalk-only topology.

## Verification and performance

Run the Python seed and archive checks and the Godot integration test from the
repository root.

```powershell
.\.venv\Scripts\python.exe -m unittest tests.test_grid_world
& $GodotExe --headless --path . --script res://tests/test_grid_world.gd
```

The Python suite generated and validated seeds 0?99, with a median of
0.994 seconds in the sweep. The Godot integration test covers population
initialization, shelter paths, spawn clearance, missing road artwork, and
collision state after camera movement. The Director suite checks generation
locking and replay. Godot emitted replay parsing and teardown warnings
while the corresponding tests passed.

For the visual comparison, use the same viewport and renderer for both
modes.

```powershell
& $GodotExe --path . --rendering-driver opengl3_angle --resolution 1280x900 --script res://tests/benchmark_visual_streaming.gd -- gridworld-legacy
& $GodotExe --path . --rendering-driver opengl3_angle --resolution 1280x900 --script res://tests/benchmark_visual_streaming.gd -- gridworld-grid
```

One run per layout on a Windows laptop with an RTX 5070 Ti, Godot 4.7.2
and ANGLE. Both runs used seed 42 and 100 rule-driven agents, with 120 warm-up
frames and 180 measured frames. The default maps have different dimensions,
building counts, and visible populations, so this compares the playable
defaults. The figures do not isolate renderer changes.

| Metric | Legacy | GridWorld |
|---|---:|---:|
| Python generation, median of five uncached calls | 1.63 s | 0.92 s |
| Godot world preparation, including generation and population | 3.38 s | 1.57 s |
| Navigation graph and index construction | 10.12 ms | 4.51 ms |
| Time from view construction to first complete view | 6.57 s | 6.93 s |
| Scene nodes | 13,757 | 8,621 |
| Final-frame draw calls | 2,107 | 599 |
| Godot static memory | 379 MiB | 225 MiB |
| Video memory | 115 MiB | 105 MiB |
| Mean FPS over sampled frames | 47.0 | 25.5 |
| Median frame time | 16.8 ms | 14.7 ms |
| 95th-percentile frame time | 39.6 ms | 48.4 ms |

GridWorld used fewer nodes and less memory. The median frame was faster,
but slower frames reduced average FPS in the sampled run. Benchmark
outputs are written to the ignored `outputs/streaming/` directory.

## Architecture references

- Layered tiles and cells. [Project Zomboid mapping guide on The Indie Stone forums](https://theindiestone.com/forums/topic/21951-the-one-stop-tilezed-mapping-shop/)
- Road hierarchy and frontage zoning. [Cities: Skylines manual](https://steamcdn-a.akamaihd.net/steam/apps/255710/manuals/CitiesSkylines-UserManual_EN.pdf)
  and [SimCity manual](https://akamai.cdn.ea.com/eadownloads/u/f/manuals/GAME-SIMCITY/SimCity_2013.pdf).
- Reproducible world seeds and chunk-local data. [Minecraft seed reference](https://help.minecraft.net/hc/en-us/articles/34467817926925)
  and [Factorio chunk pathfinding](https://direct.factorio.com/blog/post/fff-317).
