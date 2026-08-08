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

## 5. Generation and post-processing

Rules for producing sprites that match the above:

1. **Paste the chosen palette's hex list into every prompt**, and say "flat
   colour, no gradients on surfaces, no outlines".
2. **Quantise every output to that exact palette in post.** This is the single
   most effective consistency step. Generation will drift; quantisation pulls
   it back.
3. Generate on flat magenta `#FF00FF` and key it out — transparent backgrounds
   from image models are unreliable.
4. Chain reference images: one canonical figure, then every other pose and
   direction generated *from that image*.
5. Ask for sheets (a four-frame walk in one image), not four separate images.
6. Fixed canvases, integer scaling only: tiles 32×32, characters 32×48,
   portraits 256×256, item icons 64×64, battle sprites 96×96.

Build `Tools/art_postprocess.py` (key-out, quantise, pack atlas) **before**
generating volume.

### Rendering gotcha
`.interpolation(.none)` on every pixel-art `Image`, or SwiftUI blurs it.

---

## 6. What to actually look at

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
