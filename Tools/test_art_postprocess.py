#!/usr/bin/env python3
"""Tests for the art post-processor.

The pipeline runs unattended over hundreds of assets, and its failures are
silent: a key-out that cuts nothing produces a sprite with a magenta block
behind it, and nothing complains. These cover the cases that actually went
wrong during the Salt and Rust set.

    python3 Tools/test_art_postprocess.py
"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from PIL import Image

import art_postprocess as ap


def sprite(background, subject=(10, 120, 180), size=64, radius=20):
    """A disc of `subject` on a flat `background`."""
    img = Image.new("RGB", (size, size), background)
    px = img.load()
    centre = size // 2
    for y in range(size):
        for x in range(size):
            if ((x - centre) ** 2 + (y - centre) ** 2) ** 0.5 < radius:
                px[x, y] = subject
    return img


class KeyDetection(unittest.TestCase):

    def test_detects_the_exact_key_colour(self):
        self.assertEqual(ap.detect_key_colour(sprite((255, 0, 255))), (255, 0, 255))

    def test_detects_the_magenta_the_model_actually_returns(self):
        # The real failure: asked for #FF00FF, got this, and keying against the
        # literal hex missed it by a few units of distance and cut nothing.
        observed = (219, 61, 132)
        self.assertEqual(ap.detect_key_colour(sprite(observed)), observed)

    def test_falls_back_when_the_background_is_not_magenta(self):
        # A terracotta background is what the palette restriction produced before
        # the prompt carried a background override. It must NOT be keyed away —
        # silently cutting a legitimate background would be far worse.
        self.assertEqual(ap.detect_key_colour(sprite((196, 91, 40))), ap.KEY_COLOUR)

    def test_a_busy_border_is_not_mistaken_for_a_key(self):
        noisy = Image.new("RGB", (64, 64))
        px = noisy.load()
        for y in range(64):
            for x in range(64):
                px[x, y] = ((x * 7) % 256, (y * 5) % 256, (x * y) % 256)
        self.assertEqual(ap.detect_key_colour(noisy), ap.KEY_COLOUR)


class KeyOut(unittest.TestCase):

    def test_off_hex_magenta_is_still_removed(self):
        out = ap.key_out(sprite((219, 61, 132)).convert("RGBA"))
        pixels = list(out.get_flattened_data())
        transparent = sum(1 for p in pixels if p[3] == 0)
        self.assertGreater(transparent, len(pixels) * 0.5,
                           "most of the frame is background and should have been cut")
        self.assertEqual(out.getpixel((32, 32))[3], 255, "the subject must survive")

    def test_a_non_magenta_background_survives(self):
        out = ap.key_out(sprite((196, 91, 40)).convert("RGBA"))
        self.assertEqual(out.getpixel((1, 1))[3], 255)


class Palette(unittest.TestCase):

    def test_quantise_lands_only_on_palette_colours(self):
        out = ap.apply_palette(sprite((255, 0, 255)).convert("RGBA"), 1.0)
        colours = {p[:3] for p in out.get_flattened_data() if p[3] > 0}
        self.assertTrue(colours <= set(ap.PALETTE), f"off-palette colours: {colours - set(ap.PALETTE)}")

    def test_grade_moves_toward_the_palette_without_snapping(self):
        source = (10, 120, 180)
        out = ap.apply_palette(sprite((255, 0, 255), subject=source).convert("RGBA"), 0.35)
        graded = out.getpixel((32, 32))[:3]
        self.assertNotEqual(graded, source, "grading should have moved the colour")
        self.assertNotIn(graded, ap.PALETTE, "grading should not snap all the way")
        self.assertLess(ap.distance2(graded, ap.nearest(source)),
                        ap.distance2(source, ap.nearest(source)),
                        "grading should move closer to the palette, not further")

    def test_nearest_is_luma_weighted(self):
        # Straight RGB distance treats a green shift as cheaply as a blue one.
        # This palette is dominated by blues, so the weighting is what keeps
        # sea tones landing on sea colours.
        self.assertEqual(ap.nearest((0, 119, 180)), ap.hex_to_rgb("#0077B6"))


class Resize(unittest.TestCase):

    def test_transparent_edges_do_not_go_black(self):
        keyed = ap.key_out(sprite((255, 0, 255), size=128, radius=40).convert("RGBA"))
        small = ap.resize(keyed, (32, 32), pixel_art=False)
        halo = [p for p in small.get_flattened_data() if 32 < p[3] < 255 and max(p[:3]) < 40]
        self.assertEqual(halo, [], "Lanczos on straight alpha would drag black into the edge")

    def test_enlarging_pixel_art_uses_nearest_and_keeps_alpha_binary(self):
        keyed = ap.key_out(sprite((255, 0, 255), size=32, radius=10).convert("RGBA"))
        big = ap.resize(keyed, (128, 128), pixel_art=True)
        alphas = {p[3] for p in big.get_flattened_data()}
        self.assertTrue(alphas <= {0, 255}, f"enlargement must not soften edges: {alphas}")

    def test_shrinking_pixel_art_averages_rather_than_point_sampling(self):
        # Point-sampling a large detailed image down to a tile picks one pixel in
        # a thousand and returns confetti. This was a real bug: the first batch of
        # Thalassa tiles came out as noise.
        detailed = Image.new("RGB", (512, 512))
        px = detailed.load()
        for y in range(512):
            for x in range(512):
                px[x, y] = (255, 255, 255) if (x + y) % 2 == 0 else (0, 0, 0)

        small = ap.resize(detailed.convert("RGBA"), (32, 32), pixel_art=True)
        greys = [p[0] for p in small.get_flattened_data()]
        # An averaged checkerboard is uniformly mid-grey; a point-sampled one is
        # pure black and white.
        self.assertTrue(all(60 < g < 195 for g in greys),
                        "shrinking must average, not point-sample")

    def test_harden_alpha_restores_crisp_edges(self):
        keyed = ap.key_out(sprite((255, 0, 255), size=128, radius=40).convert("RGBA"))
        small = ap.harden_alpha(ap.resize(keyed, (32, 32), pixel_art=True))
        alphas = {p[3] for p in small.get_flattened_data()}
        self.assertTrue(alphas <= {0, 255}, f"hardening must leave alpha binary: {alphas}")
        self.assertEqual(small.getpixel((16, 16))[3], 255, "the subject must survive")


class BorderTrim(unittest.TestCase):

    def test_a_painted_frame_is_removed(self):
        framed = Image.new("RGB", (100, 100), (18, 22, 28))
        framed.paste(sprite((196, 91, 40), size=80), (10, 10))
        trimmed = ap.trim_border(framed.convert("RGBA"))
        self.assertLess(trimmed.width, 100)
        self.assertGreaterEqual(trimmed.width, 80)

    def test_a_calm_edge_is_not_eaten(self):
        # An empty sky is flat too, and must survive. max_fraction is the guard.
        sky = Image.new("RGB", (100, 100), (202, 240, 248))
        trimmed = ap.trim_border(sky.convert("RGBA"))
        self.assertGreaterEqual(trimmed.width, 70)

class Seamless(unittest.TestCase):
    """A visible grid across the map is the thing that makes a generated tileset
    look wrong, and it is entirely an edge-matching problem."""

    def gradient(self, size=256):
        # Left edge black, right edge white: the worst possible seam.
        img = Image.new("RGB", (size, size))
        px = img.load()
        for y in range(size):
            for x in range(size):
                px[x, y] = (x * 255 // (size - 1),) * 3
        return img.convert("RGBA")

    def test_edge_mismatch_measures_what_it_claims(self):
        # The gradient runs left to right only, so its horizontal seam is a full
        # 255 and its vertical seam is zero. The score averages both directions,
        # which puts a one-directional worst case at about half.
        self.assertGreater(ap.edge_mismatch(self.gradient()), 120)
        flat = Image.new("RGBA", (64, 64), (100, 120, 140, 255))
        self.assertEqual(ap.edge_mismatch(flat), 0)

    def test_blending_removes_most_of_the_seam(self):
        before = ap.edge_mismatch(self.gradient())
        after = ap.edge_mismatch(ap.make_seamless(self.gradient()))
        self.assertLess(after, before * 0.25,
                        f"seam went from {before:.0f} to {after:.0f}; expected far less")

    def test_the_middle_of_the_tile_is_left_alone(self):
        source = self.gradient()
        blended = ap.make_seamless(source)
        # The centre is well outside the blend band and must be untouched, or the
        # tile has been smeared rather than joined.
        self.assertEqual(blended.getpixel((128, 128)), source.getpixel((128, 128)))

    def test_a_real_shipped_tile_tiles_cleanly(self):
        tile = Path(__file__).resolve().parent / "art" / "src" / "tiles" / "t_grass.png"
        if not tile.is_file():
            self.skipTest("tiles not generated in this checkout")
        self.assertLess(ap.edge_mismatch(Image.open(tile)), 40,
                        "this tile will show a grid when laid out across a map")

if __name__ == "__main__":
    unittest.main(verbosity=2)
