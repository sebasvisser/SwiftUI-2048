# Art bible

The rules every generated asset in this app obeys. Paste the relevant palette
block and prompt template into **every** generation call — consistency across
hundreds of independently-generated images is the hard problem, not volume.

The palette below is lifted verbatim from `SwiftUI2048/CompassDesignTokens.swift`.
If a token changes there, change it here too, and re-run the post-processor.

---

## 1. The locked palette

Twenty-nine colours, grouped into ramps. Nothing outside this list ships.

### Sea — aegean blues (water, sky, depth, VELA's glow)
```
#0D2D42  navy900     darkest water, night sky
#1B4965  navy700     deep shadow, hull shade
#2D6A8F  navy500     mid water
#0077B6  aegean500   the signature blue
#48CAE4  aegean300   shallow water, highlight
#6AD8F0  aegean200   glow, caustics
#CAF0F8  sky200      pale sky, foam
#E8F8FD  sky100      haze, brightest highlight
```

### Earth — terracotta (roofs, rust, clay, dried blood)
```
#A04820  terra700    deep rust, shadowed clay
#C45B28  terra600    terracotta roof tile
#E07848  terra400    sunlit clay
#D95B43  coral500    warning, wound, painted trim
```

### Sun — gold (light, brass, lamplight, wheat)
```
#F4B942  gold500     direct sun, brass
#FAD87A  gold300     highlight on metal, lamp bloom
```

### Grove — olive (foliage, moss, oxidised copper)
```
#4A6B28  olive700    shadowed leaf
#6B8F3C  olive500    olive canopy
#92B85A  olive300    sunlit leaf, new growth
```

### Stone — cool neutrals (masonry, concrete, bone, metal)
```
#1A1A1A  gray900     true black accents
#546978  gray700     wet stone
#8B95A2  gray500     dry stone, weathered steel
#C8CDD3  gray300     limewash, dust
#E2E6EA  gray100     bright plaster
#F4F5F6  gray50      near-white stone
```

### Warm neutrals (paper, linen, sand, skin base)
```
#FAFBFC  sand50
#F5F5F0  sand100
#FFF8F0  cream50
#FFFFFF  white
```

### Ink — night surfaces (interiors, the Deepwater, UI ground)
```
#0F1923  ink900
#121D27  ink800
#182430  ink700
#1E2D3A  ink600
#243340  ink500
#2D3F4E  ink400
```

### Accent, used sparingly
```
#7B4FA2  plum500     the uncanny — VELA, anomaly, magic
```

**Shading rule.** Ramps shade *within* their family and bottom out in Ink, never
in pure black. Highlights top out in Sky or Warm neutral, never in pure white
except for a specular pinpoint.

---

## 2. Canvas sizes

Never scale by a non-integer factor. Generate large, downsample once, ship exact.

| Asset | Ships at | Generate at | Ratio |
|---|---|---|---|
| Salt and Rust location | 1536×864 | 2K | 16:9 |
| Salt and Rust portrait | 512×512 | 1K | 1:1 |
| Item icon | 128×128 | 1K | 1:1 |
| Enemy sprite | 192×192 | 1K | 1:1 |
| Tile (B/C) | 32×32 | 1K | 1:1 |
| Character walk sheet (B/C) | 256×192 (4 dir × 2 frames of 32×48) | 1K | 4:3 |
| Creature / battler (B/C) | 96×96 | 1K | 1:1 |

---

## 3. Transparency

Image models produce unreliable alpha. **Generate on flat magenta** and key it
out with `Tools/art_postprocess.py --key-out`, which also de-fringes the halo
that keying leaves behind.

Two things that cost a full regeneration to learn:

- **The palette line silently eats the magenta.** "Restrict every colour to this
  palette" is obeyed literally, and `#FF00FF` is not in the palette — so the
  model substitutes terracotta and there is nothing to key. Any prompt asking
  for a keyed background *must* carry an explicit override stating that the
  palette restriction applies to the subject only, and that magenta is
  deliberately outside it. See the `item` and `enemy` templates in
  `Tools/art/saltandrust.json`.
- **You never get the exact hex.** Asking for `#FF00FF` returns something in the
  neighbourhood — `(219, 61, 132)` in practice — which is far enough away to
  miss a tolerance tuned to the literal colour. `key_out` therefore samples the
  border, takes the dominant colour, and keys against *that*, falling back to
  `#FF00FF` only when the border is not convincingly magenta.

Locations and portraits are full-bleed and need no keying; portraits are clipped
to a circle in SwiftUI instead. Items, enemies, tiles and sprites all need it.

---

## 4. The two styles

### A — painterly (Salt and Rust)

Salt and Rust's prose is dry and understated. The art runs **warmer than the
text** as deliberate counterpoint: the writing withholds, the light does not.

```
Mediterranean gouache illustration, painterly, visible brush texture, matte.
Forty years after a quiet collapse — sun-bleached, salt-eaten, weathered, but
never grimy or post-apocalyptic-cliché. Warm raking Mediterranean light,
long shadows, generous colour. Unromantic subjects, beautiful light.
No text, no lettering, no watermark, no signature, no UI, no frame or border.
Restrict every colour to this palette: <PALETTE HEXES>
```

**Portraits:** three-quarter view, head and shoulders, plain mid-tone ground,
eye-level, neutral expression. Faces are lived-in and specific, never heroic or
idealised. Weather, age and work show.

**Locations:** wide establishing view, no people, no visible text or signage,
mid-distance framing, strong single light source.

### B/C — pixel art (Thalassa, Sunstone)

```
16-bit era pixel art sprite, crisp hard pixel edges, no anti-aliasing,
no dithering gradients, limited flat colour with two-step shading,
readable silhouette at small size, flat magenta #FF00FF background.
No text, no watermark, no border, no drop shadow.
Restrict every colour to this palette: <PALETTE HEXES>
```

Pixel art is **hard-quantised** to the palette (`--quantise`). Painterly art is
**graded** toward it (`--grade`) — hard quantisation posterises gouache and
destroys it.

---

## 5. Reference chaining — the thing that actually works

Prompt wording matters far less than feeding a previous image back in.

1. Generate **one canonical asset** per family and approve it by eye.
2. Pass it with `--reference` to every sibling: *"match the style, palette,
   lighting and level of detail of the reference exactly."*
3. For a family with its own sub-look (a faction, a creature type, an area),
   chain a second level: canonical → family anchor → members.

Salt and Rust chains from one canonical portrait and one canonical location per
area. Thalassa chains per creature type. Sunstone chains from Thalassa's tiles
so the two games share a world.

**Sheets, not singles.** Ask for a four-direction walk cycle as one image and
slice it programmatically. Consistency inside one generation beats consistency
across four.

**Chain like with like.** A reference image outweighs the words next to it. Three
interiors chained from an exterior anchor came back as exteriors — a room seen
from the doorway with sea behind it — no matter how firmly the prompt said
"interior". Interiors need an interior anchor. The same will apply to any strong
compositional split: indoor/outdoor, close-up/wide, day/night.

**Never put a character's proper name in a prompt.** The API refuses those with
`finishReason: IMAGE_OTHER`, and refuses them *deterministically* — four
attempts, four refusals. Describe the role and the face instead; the name lives
in the content JSON where it belongs.

---

## 5b. Terrain tiles

A tileset is not a set of small pictures. It is a set of surfaces that will be
repeated hundreds of times, and four things decide whether it reads as a
landscape or as a spreadsheet.

- **Seams.** A tile generated as a standalone image has a left edge that knows
  nothing about its right, and laid out twenty across that mismatch becomes a
  lattice over the whole map. `--seamless` wrap-blends the edges at full
  generation resolution, before the downsample. It took the shipped tiles from
  an edge mismatch of 32 to under 5. `edge_mismatch()` measures it; above about
  15 you will see a grid.
- **Do not hard-quantise terrain.** Snapping a subtle three-tone texture to the
  palette lands every tone on the *same* nearest entry and returns flat colour.
  Terrain is graded (`--grade 0.4`), not quantised; only sprites are quantised.
- **"Low contrast" gets read as "pale".** Ask instead for three or four clearly
  distinct tones and state the material's real colour plainly — *grass is
  green* — or everything comes back washed out.
- **The vignette is the instruction models ignore most.** A brighter centre and
  darker edges turns a tiled field into quilting. Say it at length.

**The palette cannot express earth.** Compass is a UI palette: its only mid-warm
tones are terracotta, so grading a dirt texture toward it produces a bright
orange path however firmly the prompt says otherwise. Terrain therefore uses a
few earth tones mixed between palette families, applied to a generated grain
with `--recolour` (see `Tools/art/derive_tiles.sh`). That tool also exists
because the API refuses some prompts outright — a plain beach-sand texture trips
`IMAGE_RECITATION` deterministically, however it is reworded — and deriving one
surface from another's grain is what an artist would do anyway.

**Decor is cut out, never baked.** A tree tile with ground painted into it puts a
sand square under every tree standing on a plaza. Decor generates on magenta and
is keyed, and `build_maps.py` gives each decor glyph the ground of its
surroundings rather than a fixed one.

**Ground variation must be structural.** Scattering single tiles of a different
material through a plaza reads as damage, not variety. A worn track that goes
somewhere, a grass verge where the town stops — those read as a place. This was
tried both ways; the scatter looked markedly worse.

## 6. Do / don't

**Do** — one strong light source · readable silhouettes · empty, quiet
compositions · texture from brush or pixel, not from noise · leave headroom
around a subject so keying has something to cut.

**Don't** — text or lettering of any kind (models spell badly and it cannot be
localised) · drop shadows baked into a sprite · gradients that leave the palette ·
photographic realism · modern branding · anything that reads as generic
post-apocalyptic concept art.

---

## 7. Pipeline

```bash
# generate, chaining from an approved reference
python3 Tools/art_generate.py \
  --prompt "$(cat prompt.txt)" \
  --reference SwiftUI2048/Resources/Art/portraits/mira.png \
  --aspect-ratio 1:1 --resolution 1K \
  --out /tmp/raw/kostas.png

# painterly: grade toward the palette, resize, no keying
python3 Tools/art_postprocess.py /tmp/raw/kostas.png \
  --out SwiftUI2048/Resources/Art/portraits/kostas.png \
  --size 512x512 --key-out --grade 0.35

# pixel: hard quantise
python3 Tools/art_postprocess.py /tmp/raw/tile.png \
  --out SwiftUI2048/Resources/Art/tiles/shore.png \
  --size 32x32 --key-out --quantise

# pack a directory into an atlas + frame manifest
python3 Tools/art_postprocess.py --pack SwiftUI2048/Resources/Art/creatures \
  --out SwiftUI2048/Resources/Art/creatures.png
```
