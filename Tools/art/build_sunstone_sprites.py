#!/usr/bin/env python3
"""Assemble Sunstone's sprite frames from the generated poses.

The image model draws poses (facing the viewer, from behind, in profile); the
engine wants frames named `<who>_<direction>_<step>`. One painted profile
serves both ways along a street, mirrored — which is what every 2D RPG has
always done, and it halves the art.

The object sprites (braziers, doors, boulders) are carried through from
wherever they currently live, so a tileset change never silently drops the
puzzle furniture.
"""

import shutil
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
GS = ROOT / "Tools/art/src/sunstone_gs/sprites"
OBJECTS = ROOT / "Tools/art/src/sunstone"
OUT = ROOT / "build/sprites_sunstone"

# pose file -> the frames it provides. A "mirror" frame is the pose flipped.
WALKERS = {
    "w_hero_down":  [("hero_down_0", False)],
    "w_hero_up":    [("hero_up_0", False)],
    "w_hero_side":  [("hero_right_0", False), ("hero_left_0", True)],
    "w_elder":      [("npc_old", False)],
    "w_woman":      [("npc_farmer", False), ("npc_diver", False)],
    "w_child":      [("npc_kid", False)],
    "w_smith":      [("npc_shop", False)],
    "w_warden":     [("npc_climber", False), ("npc_keeper", False)],
}


def main():
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)

    missing = []
    for pose, frames in WALKERS.items():
        source = GS / f"{pose}.png"
        if not source.is_file():
            missing.append(pose)
            continue
        image = Image.open(source).convert("RGBA")
        for name, mirror in frames:
            out = image.transpose(Image.FLIP_LEFT_RIGHT) if mirror else image
            out.save(OUT / f"{name}.png")

    if missing:
        raise SystemExit("no pose generated for: " + ", ".join(missing))

    # Everything that is not a walker — the puzzle furniture and the battlers.
    carried = 0
    if OBJECTS.is_dir():
        for path in sorted(OBJECTS.glob("*.png")):
            if path.stem.startswith("w_"):
                continue
            shutil.copy(path, OUT / path.name)
            carried += 1

    print(f"sunstone sprites: {len(list(OUT.glob('*.png')))} frames "
          f"({carried} carried through from the object set)")


if __name__ == "__main__":
    main()
