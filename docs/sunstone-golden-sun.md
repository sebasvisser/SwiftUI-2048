# Sunstone, as Golden Sun

*The conversion away from the procedural isometric look, and why.*

## Why the change

Sunstone was drawn in the Vesper/Monument Valley language: procedural
isometric prisms, flat colour, one accent per scene. It was handsome, and it
was also the wrong body for this game. Two reasons.

**It was the wrong genre signal.** Sunstone's four abilities — Lift, Douse,
Scorch, Gale — are field tools *and* combat spells. That is Psynergy, exactly.
The game has been a Golden Sun homage since its first commit; only its
rendering disagreed.

**It cost the third language.** Thalassa now walks around inside painted
scenes. Salt and Rust is prose and painted stills. If Sunstone stays
isometric-procedural it is the only one of the three you cannot walk through
in a way that reads as a *place* rather than a diagram.

So: **Game Boy Advance three-quarter top-down, on square tiles.**

## What that means precisely

Golden Sun is **not isometric**. It is a three-quarter top-down view on
square tiles — you look down at the ground at a steep angle, verticals stay
vertical, and height is drawn by giving a thing a lit top edge and a shaded
face below it. That is why its towns can be walked through in four directions
without the diagonal confusion an isometric grid brings.

Our maps have always been square grids with per-tile collision. They need no
change at all. What changes is the renderer and the art.

- **Renderer**: `TilemapCanvasView`, which already existed and was dormant —
  ground, decor and overlay layers, actors depth-sorted, sprites anchored to
  the bottom of their tile, camera following the walker, `.interpolation(.none)`
  throughout.
- **Tile size**: 32px source art, drawn at a whole multiple so pixels stay
  crisp. About eleven tiles across a phone held upright.
- **Tileset**: 32 tiles, index-addressed. **The order is a contract** — index
  1 is the first name in `Tools/art/pack_sunstone_gs.sh` and it must match
  `LEGEND` then `DECOR_LEGEND` in `Tools/maps/build_maps.py`.

## Two things the art pipeline had to learn

**1. The Compass palette is a user-interface palette.** Its only earth tones
are four saturated terracottas — no neutral brown, no tan, no ochre. Grading
a gouache painting toward it is lovely. Snapping a 32px ground tile to it
means "warm grey-brown dust" can only land on grey or orange, and the first
run produced exactly that: grey dirt and an orange path. Pixel tiles now
quantise to a dedicated `TILESET_PALETTE` with proper earth, stone and
foliage ramps (`--palette tileset`). Compass still governs the UI and the
painterly art; this is a deliberate, scoped exception.

**2. A model asked for "pixel art" at 1K draws 1024px detail.** Downscaled to
32 that is noise, not pixels. Every tile prompt now carries the mosaic rule:
*the image is exactly 32×32 large flat blocks, nothing smaller than one
block, like cross-stitch*. Coarse and deliberate beats detailed and mushy.

And the old lesson, paid for again: **the reference image beats the words next
to it.** Short grass chained to a dirt tile came back brown. Chains now stay
inside a material family, with one anchor each — earth, stone, foliage, wood,
water, rock, roof, props, figures.

## What is not changing

The content. Every map, puzzle, ability, dialogue, ending and test stays
exactly as it is: this is a change of skin, not of game. The isometric files
(`Models/Iso/`, `Views/Iso/`) remain for now because the maps' art direction
(palette per map, accent per scene) is still meaningful, and because deleting
a working renderer in the same change that introduces a new one is how you
end up with neither.
