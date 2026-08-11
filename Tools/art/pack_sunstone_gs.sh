#!/bin/bash
# Packs Sunstone's Golden Sun art into what the engine loads.
#
# TILE ORDER IS A CONTRACT: index 1 is the first name below and the list must
# match LEGEND then DECOR_LEGEND in Tools/maps/build_maps.py, in that order.
# Change one, change both.
set -euo pipefail
cd "$(dirname "$0")/../.."

ART=SwiftUI2048/Resources/Art
SRC=Tools/art/src/sunstone_gs

ORDER=t01_dirt,t02_dirt_stony,t03_paving,t04_paving_old,t05_grass_short,t06_grass_dry,\
t07_grass_long,t08_sand,t09_boardwalk,t10_floorboards,t11_flagstones,t12_water_deep,\
t13_water_shallow,t14_cliff,t15_crag,t16_wall_interior,t17_roof,t18_tree_olive,\
t19_cypress,t20_boulder,t21_bush,t22_flowers,t23_doorway,t24_fence,t25_amphora,\
t26_barrel,t27_cart,t28_well,t29_rubble,t30_campfire,t31_tuft,t32_debris,\
t33_dirt_b,t34_dirt_c,t35_grass_b,t36_grass_c,t37_paving_b,t38_sand_b,t39_grass_long_b

python3 Tools/art_postprocess.py --pack-tileset "$SRC/tiles" \
    --order "$ORDER" --out "$ART/tiles/sunstone_tiles.png"

# The walkers arrive as poses (down/up/side); the engine wants frames named
# <who>_<direction>_<step>, and one painted profile serves both ways.
python3 Tools/art/build_sunstone_sprites.py

python3 Tools/art_postprocess.py --pack build/sprites_sunstone \
    --out "$ART/atlases/sunstone_sprites.png"
