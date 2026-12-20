"""Unpack the map's split BC4 DDS files into grayscale Godot textures."""
from io import BytesIO
from pathlib import Path
import struct

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/rimworld" / "Resources" / "Textures"
OUTPUT = ROOT / "assets" / "terrain" / "decoded"


def load_bc4(path: Path) -> Image.Image:
    raw = path.read_bytes()
    if raw[:4] != b"DDS " or raw[84:88] != b"DX10" or struct.unpack_from("<I", raw, 128)[0] != 80:
        raise ValueError(f"Expected BC4_UNORM DDS in {path}")
    height, width, _, _, levels = struct.unpack_from("<5I", raw, 12)
    blocks = sum(
        ((max(1, width >> i) + 3) // 4) * ((max(1, height >> i) + 3) // 4)
        for i in range(levels)
    )
    payload = raw[148:]
    if len(payload) != blocks * 8:
        raise ValueError(f"Unexpected mip chain size in {path}")
    # BC4Encode.hlsl packs two endpoints followed by 16 three-bit indices.
    # The split files group endpoints for all mip levels before the indices.
    endpoints = payload[:2 * blocks]
    indices = payload[2 * blocks:]
    packed = bytearray(len(payload))
    for i in range(2):
        packed[i::8] = endpoints[i::2]
    for i in range(6):
        packed[i + 2::8] = indices[i::6]
    return Image.open(BytesIO(raw[:148] + packed)).convert("L")


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name in ("WoodFloor", "TileStone", "RoughHewnRock", "RoughStone", "GenericFloorTile",
                 "Wall_Atlas_Planks", "Wall_Atlas_Bricks"):
        folder = "Things/Building/Linked/Wall" if name.startswith("Wall_") else "Terrain/Surfaces"
        load_bc4(SOURCE / folder / f"{name}.psd.dds").save(OUTPUT / f"{name}.png")
