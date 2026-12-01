# GridWorld asset specification

The catalog lives at `resources/world/tile_catalog.json`. The generator
uses the road entries to derive a stable asset ID and rotation for each
connectivity mask. The Godot road renderer uses the selected asset when a
matching GLB exists. The procedural road ribbons and junction surfaces
provide the road appearance in a checkout without authored tile models.

| Field | Meaning |
|---|---|
| Catalog key | Stable asset ID, such as `road_tjunction_01` |
| `category` | Road, sidewalk, building, vegetation, or prop |
| `mesh_path` | Optional GLB path under `assets/tiles/` |
| `footprint` | Nominal module width and depth in tiles |
| `pivot` | Ground centre in local coordinates |
| `mask` | Canonical connection directions for a road or sidewalk module |
| `rotations` | Clockwise, quarter-turn options in degrees |
| `entrance_anchors` | Canonical anchors for future building assets |
| `collision` | Description of the existing gameplay collision representation |
| `materials`, `variants` | Optional references for the asset author |

Use metres in a GLB, Y up, with the ground-centre pivot at the origin and
north facing negative Z. Road masks use north 1, east 2, south 4, west 8.
Keep the render mesh at ground height. Godot positions and rotates it from
the graph node and uses the first imported mesh. Export that mesh with
identity transforms. Keep textures in PNG or embed them in the GLB.
The renderer references mesh resources and does not instantiate asset physics.

The road series is `road_straight_01`, `road_corner_01`,
`road_tjunction_01`, `road_crossroad_01`, and `road_deadend_01`.
Other catalog entries document naming and scale for art production. The
existing building, sidewalk, vegetation and prop renderers still supply
their geometry and materials. Their catalog entries do not replace those
renderers. Inserting art leaves the logical footprint, entrance, navigation
and world hash independent of the asset's mesh contents.
