# Sunstone — world bible

## The truths (never stated plainly in game)

**The mountain is one machine.** Old-world solar-hydraulic work on a Mediterranean headland: the summit lamp is the head of a loop that lifted water from the Stone Deep — the cistern under the village — up through the three Water Garden shrines and returned it, feeding terraces and fountain on the way down. The villagers experience it as sacred; both readings are true. Tessa comes closest to saying it: "Lamp at the head, water in the bones, gardens on the skin. Somebody built it to breathe."

**The abilities are jobs, not gifts.** Lift is the roadwright's work, Scorch the firekeeper's, Douse the water-keeper's, Gale the wind-keeper's. Untended, each work goes feral — husks are untended gardens, cinderlings untended fire, whistlers untuned wind, the Sump Thing whatever settles when water stops moving. Defeating a shrine's residue is how the shrine recognises a keeper again: succession by contest. The old way. Terrible, and it works. It is also how the lamp itself passes — which is why the Lamplighter fights, and why part of him wants to lose to the right person.

**The dark winter, in order.** The Sump Thing grew in the Deep and choked the return channel; the loop stopped giving back; the village fountain began failing "a hand a month, starting on a date." Col — Orin's brother, keeper of the cistern, Issa's teacher — went down alone at night, got the sluice half open (which is why the decline has been slow instead of fast), tied off Issa's rope at the wheel, and cut it. A month later Loukas the Lamplighter, watching the return flow die at the summit, met Brann at the door, poured the season's nine jars out on the stone, said "tell Doran the press is his now," and walked the lamp's wick down slow. Nia watched it happen and nobody believes her. A lit lamp over a broken loop drains the village's drinking water to no purpose and tells the coast — and Thalassa across the strait — a thing that is no longer true. A man who counts everything will not keep a false light. He guards the summit so nobody relights it over a broken loop.

**The companions.** Orin wants water, and (unsaid) his brother accounted for; the Ember Shrine was his family's trade. Tessa is the Thalassa lighthouse keeper's granddaughter — the two lamps answered each other across the strait for forty years — and wants to light Sunstone so her grandmother can see it answer again. Brann wants one sentence: why the jars were poured out. The Stone Deep answers him before Loukas can; it hands Orin the truth of Col; it gives Tessa the proof the loop can breathe.

## Ending precedence

`end_kept` (reached_summit + lit_a + lit_b + lit_c + beat_deep) must be checked **before** `end_full` (same minus beat_deep), which precedes `end_summit` (reached_summit only). end_kept: the loop mended and lit — Brann inherits the lamp, Loukas comes down to Maren's. end_full: relit over the broken loop — beautiful, costly, and Sela slowly becomes the next Loukas. end_summit: the dark, kept.

## Dialogue flags (all set and consumed in the writing)

- `knows_name` — Maren gives "Loukas"; unlocks options with Doran and Brann.
- `saw_it_go` — Nia's account; unlocks an option with Cass.
- `knows_oil` — Doran names the boy who carried the jars; unlocks Brann's pre-join backstory.
- `heard_jars` — Brann's poured-out jars; unlocks Maren's "you don't keep what you can't—".
- `heard_col` — Orin first mentions his brother at camp; unlocks Issa's confession that she never told Orin about the rope.
- `knows_rope` — Issa's missing rope; unlocks the report back to her (and pairs with Orin's after_deep scene).

## Cross-references planted

- Jori's Cape Vela story is Salt and Rust's commons ending: the water-finder off the road, the rota on the wall nobody wrote.
- Doran's "shoals off Vela" and the island boats that lined up on Sunstone's light.
- Thalassa's kept lamp and its keeper — Tessa's grandmother — including the keeper-to-keeper double dip in end_kept.

## Palette (art bible §2)

Village = Dawn. Ember/Tide shrines and terraces = Water Garden. Summit stair = Night. Warden's Hall set = the Sunstone chamber. Stone Deep = Deep Night, below everything.
