#!/bin/bash
# Turns the raw art into what the engine actually loads.
#
# Sources live in Tools/art/src — committed, so the sheets can be repacked
# without regenerating anything, but outside Resources so the loose tiles and
# sprites never reach the app bundle.
#
# TILE ORDER IS A CONTRACT: index 1 is the first name below, and it must match
# LEGEND in Tools/maps/build_maps.py. Change one, change both, and re-run
# `python3 Tools/maps/build_maps.py <game>` afterwards.
set -euo pipefail
cd "$(dirname "$0")/../.."

ART=SwiftUI2048/Resources/Art
SRC=Tools/art/src

ORDER=t_dirt,t_dirt_worn,t_paving,t_paving_old,t_grass,t_grass_dry,t_grass_tall,t_sand,\
t_boardwalk,t_floor,t_floorstone,t_water,t_shallow,t_wall,t_crag,t_intwall,t_house,\
t_tree,t_tree_pine,t_rock,t_bush,t_flowers,t_door

python3 Tools/art_postprocess.py \
  --pack-tileset "$SRC/tiles" \
  --out "$ART/tiles/thalassa_overworld.png" \
  --order "$ORDER" --tile-size 32 --columns 6

python3 Tools/art_postprocess.py --pack "$SRC/sprites"  --out "$ART/atlases/thalassa_sprites.png"
python3 Tools/art_postprocess.py --pack "$SRC/sunstone" --out "$ART/atlases/sunstone_sprites.png"
