import statistics
import time
import unittest

from ai_service.grid_world import road_modules, validate_layers
from ai_service.world_generation import generate, save_world, load_world
from tempfile import TemporaryDirectory
from pathlib import Path


class GridWorldTests(unittest.TestCase):
    def test_seed_sweep(self):
        hashes = set()
        durations = []
        for seed in range(100):
            with self.subTest(seed=seed):
                started = time.perf_counter()
                world = generate(seed, layout_mode='grid')
                durations.append(time.perf_counter() - started)
                self.assertNotIn(world['content_hash'], hashes)
                hashes.add(world['content_hash'])
                layout = world['layout']
                self.assertEqual(layout['size'], [12800, 12800])
                self.assertEqual(layout['tile_world']['chunk_tiles'], 32)
                self.assertEqual(validate_layers(layout), [])
                self.assertEqual(len(layout['shelter_access']), 5)
                self.assertEqual(len(layout['pois']), 5)
                roads = layout['roads']
                elevated = {node for road in roads if road.get('elevated')
                            for node in (road['from'], road['to'])}
                for road in roads:
                    endpoints = {road['from'], road['to']}
                    if road.get('ramp'):
                        self.assertEqual(len(endpoints & elevated), 1)
                    elif not road.get('elevated'):
                        self.assertFalse(endpoints & elevated)
        if durations:
            print(f'GridWorld sweep: {len(durations)} maps, median {statistics.median(durations):.3f}s')

    def test_determinism_and_saved_world(self):
        settings = dict(layout_mode='grid', grid_width=288, grid_height=256, grid_tile_metres=2)
        world = generate(42, **settings)
        self.assertEqual(world['content_hash'], generate(42, **settings)['content_hash'])
        self.assertEqual(set(road_modules()), set(range(1, 16)))
        with TemporaryDirectory() as directory:
            path = Path(directory) / 'world.json'
            save_world(world, path)
            self.assertEqual(load_world(path)['content_hash'], world['content_hash'])
