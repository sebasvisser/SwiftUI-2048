#!/usr/bin/env python3
"""Assemble Sunstone's tileset from the forge and the generated props.

Terrain comes from tileforge.py, because terrain has to agree with itself.
Props — trees, barrels, amphorae, the well — stay model-generated, because
those want the organic variety a generator is bad at.

TILE ORDER IS A CONTRACT: 1..17 terrain and 18..32 props in LEGEND order,
then the forge's extra variants after them.
"""

import json
import shutil
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
FORGE = ROOT / "Tools/art/src/sunstone_forge"
GEN = ROOT / "Tools/art/src/sunstone_gs/tiles"
ART = ROOT / "SwiftUI2048/Resources/Art"
TILE = 32
COLUMNS = 4

PROPS = [
    (18, "t18_tree_olive"), (19, "t19_cypress"), (20, "t20_boulder"),
    (21, "t21_bush"), (22, "t22_flowers"), (23, "t23_doorway"),
    (24, "t24_fence"), (25, "t25_amphora"), (26, "t26_barrel"),
    (27, "t27_cart"), (28, "t28_well"), (29, "t29_rubble"),
    (30, "t30_campfire"), (31, "t31_tuft"), (32, "t32_debris"),
]

# Which materials interlock with what lies under them, and how many extra
# variants of each to scatter.
BENEATH = {3: 1, 5: 1, 6: 1, 7: 1, 8: 1, 13: 8, 17: 1}
VARIANT_OF = [1, 2, 5, 6, 7, 8, 3, 12]


def forged(index, variant=0):
    """The forge writes <index>_<name>[_v<n>].png; variant 0 has no suffix."""
    matches = []
    for path in (FORGE / "tiles").glob(f"{index:02d}_*.png"):
        has_suffix = "_v" in path.stem
        if variant == 0 and not has_suffix:
            matches.append(path)
        elif variant and path.stem.endswith(f"_v{variant}"):
            matches.append(path)
    if not matches:
        raise SystemExit(f"forge is missing tile {index} variant {variant}")
    return Image.open(matches[0]).convert("RGBA")


def main():
    tiles = {}
    for index in range(1, 18):
        tiles[index] = forged(index)
    for index, name in PROPS:
        path = GEN / f"{name}.png"
        if not path.is_file():
            raise SystemExit(f"missing prop {name}")
        image = Image.open(path).convert("RGBA")
        if image.size != (TILE, TILE):
            image = image.resize((TILE, TILE), Image.NEAREST)
        tiles[index] = image

    # Extra variants land after the contract range.
    variants = {}
    next_index = 33
    for base in VARIANT_OF:
        twins = []
        for v in (1, 2):
            tiles[next_index] = forged(base, v)
            twins.append(next_index)
            next_index += 1
        variants[str(base)] = twins

    count = max(tiles)
    rows = (count + COLUMNS - 1) // COLUMNS
    sheet = Image.new("RGBA", (COLUMNS * TILE, rows * TILE), (0, 0, 0, 0))
    for index in range(1, count + 1):
        image = tiles.get(index)
        if image is None:
            continue
        slot = index - 1
        sheet.paste(image, ((slot % COLUMNS) * TILE, (slot // COLUMNS) * TILE))
    (ART / "tiles").mkdir(parents=True, exist_ok=True)
    sheet.save(ART / "tiles/sunstone_tiles.png")

    # Edge sheets, copied through with the names the manifest points at.
    edges = {}
    for path in sorted((FORGE / "edges").glob("edge_*.png")):
        index = int(path.stem.split("_")[1])
        shutil.copy(path, ART / "tiles" / f"{path.stem}.png")
        edges[str(index)] = {"sheet": path.stem, "beneath": BENEATH.get(index, 1)}

    (ART / "tiles/sunstone_tiles.json").write_text(json.dumps({
        "_comment": "Ground variants and interlocking edges. Variants are picked "
                    "from a tile's own coordinates so the grid never shows. An "
                    "edge entry means the material is drawn over 'beneath', cut "
                    "to the arrangement of its eight neighbours — which is why "
                    "grass meets dirt along a real boundary rather than a ruled "
                    "line, with no edge data in any map.",
        "variants": variants,
        "edges": edges,
    }, indent=1) + "\n")

    print(f"packed {count} tiles ({COLUMNS}x{rows}) + {len(edges)} edge sets")


if __name__ == "__main__":
    main()
