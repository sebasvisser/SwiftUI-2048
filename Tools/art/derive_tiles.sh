#!/bin/bash
# Terrain variants derived from another tile's grain rather than generated.
#
# Two reasons a tile ends up here.
#
# 1. The API refuses the prompt. t_sand trips IMAGE_RECITATION deterministically,
#    however it is reworded.
# 2. The palette cannot express the colour. The Compass palette is a UI palette:
#    its only mid-warm tones are terracotta, so grading an earth texture toward
#    it turns every path bright orange no matter how firmly the prompt says
#    "not orange". Terrain therefore uses a few earth tones mixed between
#    existing palette families, applied to a generated grain.
set -euo pipefail
cd "$(dirname "$0")/../.."
SRC=Tools/art/src/tiles
PP="python3 Tools/art_postprocess.py"

$PP "$SRC/t_dirt.png"       --out "$SRC/t_sand.png"       --recolour "#E3D4A6" --size 32x32
$PP "$SRC/t_dirt.png"       --out "$SRC/t_dirt.png"       --recolour "#B39777" --size 32x32
$PP "$SRC/t_dirt_worn.png"  --out "$SRC/t_dirt_worn.png"  --recolour "#A38B6C" --size 32x32
$PP "$SRC/t_grass_dry.png"  --out "$SRC/t_grass_dry.png"  --recolour "#C3B071" --size 32x32
$PP "$SRC/t_shallow.png"    --out "$SRC/t_shallow.png"    --recolour "#82CFD8" --size 32x32
