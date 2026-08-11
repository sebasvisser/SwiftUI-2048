#!/usr/bin/env python3
"""Build a game's art set from a manifest.

Prompts are content, so they live in JSON next to everything else rather than
buried in a shell script. This walks a manifest, generates anything missing,
post-processes it to the shipping size, and writes it into Resources/Art.

It is resumable: an asset whose output already exists is skipped, so a failed
run is fixed by running it again. Assets are built in manifest order, which is
what makes reference chaining work — an anchor is finished before the assets
that reference it are started.

    python3 Tools/art_build.py Tools/art/saltandrust.json
    python3 Tools/art_build.py Tools/art/saltandrust.json --only mira,sofia
    python3 Tools/art_build.py Tools/art/saltandrust.json --force --only mira
    python3 Tools/art_build.py Tools/art/saltandrust.json --dry-run
"""

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GENERATE = ROOT / "Tools" / "art_generate.py"
POSTPROCESS = ROOT / "Tools" / "art_postprocess.py"


def run(cmd):
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        sys.stderr.write(result.stdout + result.stderr)
    return result.returncode == 0


def transparency_ok(path, minimum=0.10):
    """Did the key-out actually cut anything?"""
    try:
        from PIL import Image
    except ImportError:
        return True
    image = Image.open(path).convert("RGBA")
    pixels = list(image.get_flattened_data())
    clear = sum(1 for p in pixels if p[3] == 0)
    return clear >= len(pixels) * minimum


def build(manifest_path, only, force, dry_run, keep_raw):
    manifest = json.loads(Path(manifest_path).read_text())
    style = manifest["style"]
    templates = manifest["templates"]
    out_root = ROOT / manifest["output"]
    raw_root = ROOT / "build" / "art_raw" / Path(manifest_path).stem

    wanted = set(only.split(",")) if only else None
    built = skipped = failed = 0
    suspect = []

    for asset in manifest["assets"]:
        asset_id = asset["id"]
        if wanted and asset_id not in wanted:
            continue

        template = templates[asset["template"]]
        extension = template.get("format", "png")
        # Intermediates — tiles before packing, sprites before atlasing — set
        # their own root so they do not ship in the app bundle.
        root = ROOT / template["output"] if "output" in template else out_root
        final = root / template["category"] / f"{asset_id}.{extension}"

        if final.exists() and not force:
            skipped += 1
            continue

        # A reference is another asset's finished output, so chaining always
        # picks up the palette-corrected version rather than the raw generation.
        references = []
        for ref in asset.get("reference", []) or []:
            ref_path = out_root / ref if "/" in ref else None
            if ref_path is None:
                # Bare id: look it up in whatever category its template uses.
                ref_asset = next((a for a in manifest["assets"] if a["id"] == ref), None)
                if ref_asset is None:
                    raise SystemExit(f"{asset_id}: unknown reference {ref!r}")
                ref_template = templates[ref_asset["template"]]
                ref_root = (ROOT / ref_template["output"]
                            if "output" in ref_template else out_root)
                ref_path = (ref_root / ref_template["category"] /
                            f"{ref}.{ref_template.get('format', 'png')}")
            if not ref_path.exists() and not dry_run:
                raise SystemExit(
                    f"{asset_id}: reference {ref!r} not built yet ({ref_path}). "
                    "Anchors must appear earlier in the manifest than the assets that use them."
                )
            references.append(str(ref_path))

        chain = manifest["chain_instruction"] if references else ""
        prompt = "\n\n".join(p for p in (chain, style, template["prompt"], asset["subject"]) if p)

        raw = raw_root / f"{asset_id}.png"
        print(f"[{asset_id}] {asset['template']}"
              + (f" <- {', '.join(Path(r).stem for r in references)}" if references else ""))

        if dry_run:
            continue

        gen = [sys.executable, str(GENERATE),
               "--prompt", prompt,
               "--out", str(raw),
               "--aspect-ratio", template["aspect"],
               "--resolution", template["resolution"],
               "--force"]
        for ref in references:
            gen += ["--reference", ref]

        if not run(gen):
            print(f"  FAILED to generate {asset_id}", file=sys.stderr)
            failed += 1
            continue

        post = [sys.executable, str(POSTPROCESS), str(raw),
                "--out", str(final), "--size", template["size"]]
        if template.get("trim_border"):
            post.append("--trim-border")
        if template.get("seamless"):
            post.append("--seamless")
        if template.get("key_out"):
            post.append("--key-out")
        if template.get("max_colours"):
            post += ["--max-colours", str(template["max_colours"])]
        if template.get("palette"):
            post += ["--palette", template["palette"]]
        if template.get("quantise"):
            post.append("--quantise")
        elif template.get("grade") is not None:
            post += ["--grade", str(template["grade"])]

        if not run(post):
            print(f"  FAILED to post-process {asset_id}", file=sys.stderr)
            failed += 1
            continue

        # An asset that was meant to be keyed but came back opaque is the silent
        # failure this pipeline is most prone to: the model substitutes a palette
        # colour for the magenta, the key-out finds nothing to cut, and a sprite
        # ships with a solid block behind it. Worse, if it happens to an anchor,
        # every asset chained from it inherits the same background. Say so.
        if template.get("key_out") and not transparency_ok(final, template.get("min_clear", 0.10)):
            print(f"  WARNING: {asset_id} was not keyed — its background is not magenta. "
                  f"If this is an anchor, regenerate it before building what chains from it.",
                  file=sys.stderr)
            suspect.append(asset_id)

        if not keep_raw:
            raw.unlink(missing_ok=True)
        built += 1

    print(f"\nbuilt {built}, skipped {skipped} (already present), failed {failed}")
    if suspect:
        print(f"NOT KEYED ({len(suspect)}): {', '.join(suspect)}")
    return 1 if (failed or suspect) else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("manifest")
    ap.add_argument("--only", help="Comma-separated asset ids")
    ap.add_argument("--force", action="store_true", help="Rebuild even if the output exists")
    ap.add_argument("--dry-run", action="store_true", help="List what would be built")
    ap.add_argument("--keep-raw", action="store_true", help="Keep the pre-processed generations")
    args = ap.parse_args()
    sys.exit(build(args.manifest, args.only, args.force, args.dry_run, args.keep_raw))


if __name__ == "__main__":
    main()
