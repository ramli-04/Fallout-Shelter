"""Integer street planning and compact, camera-independent grid layers."""
import base64
import math
import json
import random
from pathlib import Path

from shapely import LineString, Polygon, box, contains_xy, get_parts, polygonize, unary_union
import numpy as np

NORTH, EAST, SOUTH, WEST = 1, 2, 4, 8
ROAD, SIDEWALK, BUILDING, VEGETATION, PARKING, INFRASTRUCTURE, ELEVATED, CROSSING = (
    1, 2, 4, 8, 16, 32, 64, 128
)


CATALOG = json.loads(
    (Path(__file__).resolve().parents[1] / 'resources/world/tile_catalog.json').read_text()
)


def road_modules():
    modules = {}
    for asset, record in CATALOG.items():
        if record['category'] != 'road':
            continue
        mask = record['mask']
        for angle in record['rotations']:
            steps = angle // 90
            rotated = ((mask << steps) | (mask >> (4 - steps))) & 15
            modules[rotated] = [asset, angle]
    return modules


def street_plan(size, tile, density, rng):
    """Place boulevards first, subdivide their blocks, then add local streets."""
    width, height = (round(v / tile) for v in size)

    def axis(length):
        low, high = round(length * .055), round(length * .945)
        divisions = max(3, round(length * tile / 1800 * math.sqrt(density)))
        major = [low] + [
            low + (high - low) * i // divisions + rng.randint(-2, 2)
            for i in range(1, divisions)
        ] + [high]
        hierarchy = {p: 'boulevard' for p in major}
        hierarchy[low] = 'residential'
        hierarchy[high] = 'residential'
        for a, b in zip(major, major[1:]):
            mid = (a + b) // 2
            hierarchy[mid] = 'arterial'
            if (b - a) * tile >= 2600:
                hierarchy[(a + mid) // 2] = 'residential'
                hierarchy[(mid + b) // 2] = 'residential'
        return sorted(hierarchy.items())

    xs, ys = axis(width), axis(height)
    segments = []
    for y, kind in ys:
        for (a, _), (b, _) in zip(xs, xs[1:]):
            segments.append(([(a * tile, y * tile), (b * tile, y * tile)], kind))
    for x, kind in xs:
        for (a, _), (b, _) in zip(ys, ys[1:]):
            segments.append(([(x * tile, a * tile), (x * tile, b * tile)], kind))
    return segments


def city_blocks(roads, seed, weights):
    # Ground-level linework is already noded; grade-separated roads never divide blocks.
    boundaries = [LineString(road['points']) for road in roads
                  if not road.get('elevated') and not road.get('ramp')]
    polygons = sorted(get_parts(polygonize(get_parts(unary_union(boundaries)))),
                      key=lambda polygon: (polygon.bounds, polygon.wkb))
    rng = random.Random(seed)
    zones = sorted(weights)
    return [(polygon, rng.choices(zones, [weights[zone] for zone in zones])[0])
            for polygon in polygons]


def build_layers(layout, tile):
    width, height = (round(v / tile) for v in layout['size'])
    flags = np.zeros((height, width), dtype=np.uint8)
    masks = [0] * len(layout['nodes'])

    def paint(shape, flag):
        a, b, c, d = shape.bounds
        x0, y0 = max(0, math.floor(a / tile)), max(0, math.floor(b / tile))
        x1, y1 = min(width, math.ceil(c / tile)), min(height, math.ceil(d / tile))
        if x1 <= x0 or y1 <= y0:
            return
        x = (np.arange(x0, x1) + .5) * tile
        y = (np.arange(y0, y1) + .5) * tile
        area = flags[y0:y1, x0:x1]
        area[contains_xy(shape, x[None, :], y[:, None])] |= flag

    for road in layout['roads']:
        pts = road['points']
        line = LineString(pts)
        half_width = road['width'] / 2
        if road.get('elevated') or road.get('ramp'):
            paint(line.buffer(half_width), ELEVATED)
            continue
        if road['sidewalk']:
            paint(line.buffer(half_width + road['sidewalk']), SIDEWALK)
        paint(line.buffer(half_width), ROAD)
        for node, a, b in ((road['from'], pts[0], pts[1]),
                           (road['to'], pts[-1], pts[-2])):
            dx, dy = b[0] - a[0], b[1] - a[1]
            if abs(dx) > abs(dy):
                masks[node] |= EAST if dx > 0 else WEST
            else:
                masks[node] |= SOUTH if dy > 0 else NORTH
    flags[(flags & ROAD) != 0] &= 255 ^ SIDEWALK
    for i, (x, y) in enumerate(layout['nodes']):
        if masks[i].bit_count() >= 3:
            paint(box(x - tile, y - tile, x + tile, y + tile), CROSSING)
    for record in layout['buildings']:
        x, y, w, h = record['rect']
        paint(box(x, y, x+w, y+h), BUILDING)
    for lot in layout['parking_lots']:
        paint(Polygon(lot['polygon']), PARKING)
    for site in layout['shelter_access'].values():
        x, y, w, h = site['bounds']
        paint(box(x, y, x+w, y+h), INFRASTRUCTURE)
    for tree in layout.get('vegetation', []):
        x, y = (int(v // tile) for v in tree['position'])
        flags[y, x] |= VEGETATION
    return {
        'width': width, 'height': height, 'tile_size': tile,
        'flags_base64': base64.b64encode(flags.tobytes()).decode('ascii'),
        'road_node_masks': masks,
        'road_modules': road_modules(),
    }



def validate_layers(layout):
    grid = layout.get('logical_grid', {})
    tile = layout['grid_tile']
    width, height = (round(v / tile) for v in layout['size'])
    if (grid.get('width'), grid.get('height'), grid.get('tile_size')) != (width, height, tile):
        return ['Missing or invalid logical grid dimensions']
    try:
        flags = np.frombuffer(base64.b64decode(grid.get('flags_base64', ''), validate=True), dtype=np.uint8)
    except (ValueError, TypeError):
        return ['Malformed logical grid storage']
    if len(flags) != width * height:
        return ['Invalid logical grid storage length']
    masks = grid.get('road_node_masks', [])
    errors = []
    if len(masks) != len(layout['nodes']) or any(type(mask) is not int or not 0 <= mask <= 15 for mask in masks):
        errors.append('Invalid road connectivity masks')
    if np.any(((flags & BUILDING) != 0) & ((flags & (ROAD | SIDEWALK | PARKING | INFRASTRUCTURE)) != 0)):
        errors.append('Building overlaps a reserved grid layer')
    return errors
