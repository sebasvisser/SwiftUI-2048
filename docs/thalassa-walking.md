# Walking in Thalassa's towns — findings so far

*Working notes. The approach is not settled until the research lands.*

## The constraint that matters

Thalassa once had walkable tilemap towns and they were rejected, in the
owner's words, as "an empty gameboard with some blocks". Sunstone owns the
procedural isometric language, and the three games are meant to look like
three games. So walking must arrive **without** regressing to a board, and
**without** making Thalassa look like Sunstone.

## What we already have

- **A four-direction player sprite and ten NPC sprites**, still in
  `Art/atlases/thalassa_sprites.png`. Someone to walk already exists.
- **A walking engine**: `TMWorld` does grid position, facing, step
  interpolation, collision, warps, zones, objects and NPC wander, with no
  timers and injected randomness. Sunstone uses it; nothing stops a second
  consumer.
- **Eleven painted scenes**, all exactly 1536×864, already carrying 55
  hotspots with authored text.

## The finding

I flood-filled a first-pass walkable region from the bottom edge of each
painting and looked at the results. **Most of these paintings are already
stages, not vistas** — they were prompted at standing height with a floor in
the foreground, so they have somewhere to walk:

| Scene | Ground |
|---|---|
| The Pans | a white causeway running from the frame's bottom edge into the distance between the pans — a corridor by construction |
| The Pens | an L-shaped stone quay along the pen rails |
| The Weigh-Shed | a plank floor, walls at the sides, doorway at the left |
| The Lamp Room | a boarded floor around the lamp housing |
| The Yard | a swept dirt yard between racks and hut |
| The Quay | **the exception** — a view *across* water, no foreground floor |

That is the difference between "walk on the paintings" being a rewrite and
being an addition. Only one painting would need recomposing.

## The candidate approach

Pre-rendered-background adventure grammar (Final Fantasy VII–IX towns,
Resident Evil, Baldur's Gate): a **painted backdrop**, an **authored
walkable region**, and a character sprite **scaled by depth** rather than
sorted against cut-out scenery. Depth-by-scale is what makes this cheap — it
needs no occlusion masks and no re-rendered art.

- Walkable ground authored as a 48×27 grid (32px cells) per scene:
  `Tools/scenes/build_walk.py --draft | --preview`, then hand-corrected. The
  preview tints the walkable cells over the painting so a wrong cell is
  something you see rather than something you discover by walking into it.
- Hotspots stop being taps at a distance and become **places you walk to**.
- Tap-to-move suits a phone; the d-pad stays for direct control.

**Open until the research reports:** whether this beats top-down tile towns
outright, how to handle the few genuine occluders, and which touch control
the best mobile ports actually settled on.
