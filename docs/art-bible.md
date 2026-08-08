# Art bible

The visual reference for the illustrated games. Everything here is extracted
from two working prototypes whose source and screenshots live in
`docs/reference/` — look at those images before generating anything.

- `docs/reference/vesper/` — a meditative isometric puzzle, four chapters,
  each a different hour of light. Source: `vesper.html`.
- `docs/reference/nocturne/` — an arena game in the same world, five chambers
  descending through night into a boss hall. Source: `nocturne.html`.

Both were drawn entirely in canvas with no image assets at all. That is why
they are useful as a style guide: **every colour and rule is explicit in the
source**, so it can be lifted exactly rather than eyeballed.

---

## 1. The five rules that make this look work

Get these right and generated art will look like one game. Get them wrong and
no amount of prompt-wrangling will save it.

1. **Three flat tones per solid, never a gradient on a face.** Every block has
   a `top`, a `left` and a `right` value. Faces are flat colour. Only the *sky*
   is a gradient. This single rule is what makes the isometric forms read.
2. **One warm accent against a cool ground** (or the reverse at dawn). The
   accent is used for exactly one thing per scene — the goal, the door, the
   thing you want the eye to go to — and for nothing else.
3. **A thin white rim on top edges only** — `rgba(255,255,255,0.22)`, one pixel,
   along the two upper edges of a top face. It reads as sunlight without
   costing a shading system.
4. **The figure is near-white ivory `#FAF5EA`** in every palette, with a cap in
   that scene's accent. The protagonist never changes colour; the world does.
   That is what keeps them findable against five different grounds.
5. **Soft ellipse shadows, never hard ones.** `rgba(20,12,40,0.22-0.25)`,
   flattened to roughly 0.4 of the width.

Supporting notes: silhouettes are simple enough to read at 32px; detail lives
in *colour*, not in linework; there are no outlines anywhere.

---

## 2. Palettes, verbatim

Each scene is a complete set. Do not mix across sets — pick one per area and
stay inside it.

### Vesper — Dawn (apricot / terracotta)
| Role | Hex |
|---|---|
| sky top / bottom | `#F6D8C3` → `#C39AC0` |
| surface top / alt | `#F2E0CD` / `#EED6BD` |
| left face / right face | `#D98F74` / `#B06A72` |
| deep (cypress, shadow mass) | `#8D5570` |
| accent | `#4FB8A8` |
| figure | `#FAF5EA` |

### Vesper — Rose (dusk pink / violet)
| Role | Hex |
|---|---|
| sky top / bottom | `#EFB7C0` → `#7D6B9E` |
| surface top / alt | `#F4DBD6` / `#EECCC9` |
| left / right | `#D38BA0` / `#A06A94` |
| deep | `#7B5484` |
| accent | `#F2C879` |

### Vesper — Water Garden (aegean / olive)
| Role | Hex |
|---|---|
| sky top / bottom | `#9AD7CE` → `#31606E` |
| surface top / alt | `#E9F0E2` / `#DBE8D6` |
| left / right | `#5F9E95` / `#3F7A7C` |
| deep | `#2E5C63` |
| water near / far | `#3D8A86` / `#2F6F74` |
| accent | `#F0A35E` |

### Vesper — Night (indigo)
| Role | Hex |
|---|---|
| sky top / bottom | `#2B2D5C` → `#0E1030` |
| surface top / alt | `#8B8FC4` / `#7D81B8` |
| left / right | `#4A4E8C` / `#343768` |
| deep | `#232451` |
| accent | `#F2C879` |
| stars | `#E8E6F5` |

### Nocturne — the descent
Shares Vesper's Dusk, Twilight and Night sets, and adds two darker ones:

**Deep Night** — sky `#1B1638` → `#070613`, top `#6F6AA8` / `#635E9C`,
faces `#3A3670` / `#2A2757`, enemy mass `#141031`, orb `#C96FAE`

**The Warden's hall** — sky `#241233` → `#0A0512`, top `#7A6198` / `#6D568C`,
faces `#453061` / `#33234C`, enemy mass `#170C26`, orb `#E2698A`

### Enemy treatment
Enemies are a **near-black mass in the scene's own hue** — `#5C4066` at dusk,
`#274B52` at twilight, `#1D1E44` at night — with two small warm eyes
(`#F7D9A0` / `#F2C879`). They are shapes of absence, not creatures with detail.
This is cheap to generate and reads instantly at any size.

---

## 3. Relationship to the Compass Design System

**Compass still governs all UI** — every colour, font, spacing value and radius
in a SwiftUI view. This bible governs *artwork inside the game canvas* only.

They are compatible, which is not a coincidence: Compass is Mediterranean
(aegean, terracotta, olive, gold, navy) and so is Vesper. Direct correspondences:

| Compass token | Nearest scene colour |
|---|---|
| `terracotta` `#C45B28` | Dawn left face `#D98F74` |
| `coral` `#D95B43` | Dawn right face `#B06A72` |
| `gold` `#F4B942` | Night accent `#F2C879` |
| `aegean` `#0077B6` | Water Garden faces `#3F7A7C` |
| `olive` `#6B8F3C` | Water Garden deep `#2E5C63` |
| `navy` `#0D2D42` | Night sky bottom `#0E1030` |

So a Compass-styled HUD sits over this art without clashing. **When they
conflict, Compass wins for UI chrome and the scene palette wins inside the
frame.**

---

## 4. Typography, lifted from the prototypes

Display type is thin, uppercase, and very widely tracked — the tracking is
doing the work, not the weight.

- Title: weight 200, `letter-spacing: 0.34em`, uppercase
- Eyebrow / label: weight 400, `letter-spacing: 0.55em`, uppercase, dimmed
- Body: weight 300, `letter-spacing: 0.14em`, generous line height

In the app this maps onto Compass's serif display faces with `.tracking()`
applied. Do not import a webfont; the prototypes deliberately used a system
stack.

---

---

## 5. What is drawn, and what is generated

The prototypes settle this: **they contain no image assets at all.** The
isometric world — solids, faces, rim light, sky, shadows — is drawn in code,
which is why it stays sharp at any size, weighs nothing in the bundle, and never
drifts between two pieces that were generated an hour apart.

| Thing | How |
|---|---|
| Ground, blocks, water, sky, shadows | **Drawn** in SwiftUI `Canvas`, from the rules in §1 and a palette from §2 |
| The figure, NPCs, enemies | **Drawn** — they are a silhouette plus one accent |
| Portraits, creature art, item icons, location paintings | **Generated**, then quantised to the scene palette |

Generation is for the things that genuinely need illustration. Anything that
repeats, tiles, or has to stay consistent across a whole map is drawn.

A tileset of generated terrain textures was tried first and abandoned: it is the
wrong aesthetic (texture where this language wants flat shape), and it fights
every one of the five rules above.

---

## 6. Generating the things that are generated

### Transparency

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

### Reference chaining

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

### Terrain tiles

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

### Do / don't

**Do** — one strong light source · readable silhouettes · empty, quiet
compositions · texture from brush or pixel, not from noise · leave headroom
around a subject so keying has something to cut.

**Don't** — text or lettering of any kind (models spell badly and it cannot be
localised) · drop shadows baked into a sprite · gradients that leave the palette ·
photographic realism · modern branding · anything that reads as generic
post-apocalyptic concept art.

### Commands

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

---

## 7. What to actually look at

Open these before writing a prompt:

| Image | What to take from it |
|---|---|
| `vesper/01-dawn-the-steps.png` | The three-tone solid, the rim light, warm ground |
| `vesper/03-dusk-water-garden.png` | Cool palette, water shimmer, accent as goal |
| `vesper/04-night-the-summit.png` | Dark scene that stays readable; stars, moon |
| `nocturne/01-dusk.png` | Enemies as dark masses with warm eyes |
| `nocturne/04-the-warden.png` | A boss that is only silhouette plus a halo |
| `nocturne/05-lit-gateway.png` | How an accent-lit goal reads on a floor |
| `nocturne/06-blessing-choice.png` | Card UI over a game scene |
