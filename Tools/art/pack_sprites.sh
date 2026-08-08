#!/bin/bash
# Turns the raw Thalassa art into what the engine actually loads.
#
# Sources live in Tools/art/src — committed, so the sheets can be repacked
# without regenerating anything, but outside Resources so the loose tiles and
# sprites never reach the app bundle.
#
# Tile ORDER is the contract: index 1 is the first name, and it must match
# LEGEND in Tools/maps/build_maps.py.
set -euo pipefail
cd "$(dirname "$0")/../.."

ART=SwiftUI2048/Resources/Art
SRC=Tools/art/src
ORDER=t_dirt,t_paving,t_grass,t_sand,t_water,t_wall,t_tree,t_rock,t_house,t_door,t_floor,t_intwall,t_shallow,t_crag,t_boardwalk

python3 Tools/art_postprocess.py \
  --pack-tileset "$SRC/tiles" \
  --out "$ART/tiles/thalassa_overworld.png" \
  --order "$ORDER" --tile-size 32 --columns 4

python3 Tools/art_postprocess.py \
  --pack "$SRC/sprites" \
  --out "$ART/atlases/thalassa_sprites.png"

# Sunstone shares the tileset; only its object and party sprites need atlasing.
python3 Tools/art_postprocess.py \
  --pack "$SRC/sunstone" \
  --out "$ART/atlases/sunstone_sprites.png"
