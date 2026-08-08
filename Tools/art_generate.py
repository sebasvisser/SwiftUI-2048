#!/usr/bin/env python3
"""Generate a single game asset via the Gemini image API.

The banana skill ships a generate.py that takes a prompt and nothing else. The
one thing that actually holds a few hundred independently-generated assets
together is feeding an approved image back in as a style reference, so this
script exists to do that: --reference is repeatable and each one is sent as an
inline image part alongside the prompt.

Writes exactly where you tell it to, so it can be driven from a manifest.
Standard library only.

    python3 Tools/art_generate.py \
        --prompt "..." --reference approved/mira.png \
        --aspect-ratio 1:1 --resolution 1K --out art/kostas.png
"""

import argparse
import base64
import json
import mimetypes
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

# gemini-2.5-flash-image is the one that works on this machine's key; the 3.x
# previews report limit: 0 without billing. Override with --model if that changes.
DEFAULT_MODEL = "gemini-2.5-flash-image"
API_BASE = "https://generativelanguage.googleapis.com/v1beta/models"

VALID_RATIOS = {"1:1", "16:9", "9:16", "4:3", "3:4", "2:3", "3:2",
                "4:5", "5:4", "1:4", "4:1", "1:8", "8:1", "21:9"}
VALID_RESOLUTIONS = {"512", "1K", "2K", "4K"}   # uppercase; lowercase is silently ignored


def resolve_api_key(explicit=None):
    """Find the key without ever putting it on a command line or in the repo."""
    if explicit:
        return explicit
    for var in ("GOOGLE_AI_API_KEY", "GOOGLE_API_KEY"):
        if os.environ.get(var):
            return os.environ[var]

    env_file = Path.home() / ".banana" / ".env"
    if env_file.is_file():
        for line in env_file.read_text().splitlines():
            line = line.strip()
            if line.startswith("GOOGLE_AI_API_KEY="):
                return line.split("=", 1)[1].strip().strip('"').strip("'")

    key_file = Path.home() / ".banana_key"
    if key_file.is_file():
        return key_file.read_text().strip()

    return None


def image_part(path):
    mime = mimetypes.guess_type(str(path))[0] or "image/png"
    data = base64.b64encode(Path(path).read_bytes()).decode("ascii")
    return {"inline_data": {"mime_type": mime, "data": data}}


def generate(prompt, references, model, aspect_ratio, resolution, api_key, retries=4):
    # References go first: the model reads them as the thing to match, and the
    # prompt that follows as what to change.
    parts = [image_part(p) for p in references]
    parts.append({"text": prompt})

    body = {
        "contents": [{"parts": parts}],
        "generationConfig": {
            "responseModalities": ["IMAGE"],
            "imageConfig": {"aspectRatio": aspect_ratio, "imageSize": resolution},
        },
    }
    payload = json.dumps(body).encode("utf-8")
    url = f"{API_BASE}/{model}:generateContent"

    def request():
        return urllib.request.Request(
            url, data=payload, method="POST",
            headers={"Content-Type": "application/json", "x-goog-api-key": api_key},
        )

    last_problem = "unknown"

    for attempt in range(retries):
        try:
            with urllib.request.urlopen(request(), timeout=180) as resp:
                result = json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8") if e.fp else ""
            if e.code in (429, 500, 502, 503, 504) and attempt < retries - 1:
                wait = 2 ** (attempt + 1)
                print(f"  retry {attempt + 1}/{retries - 1} after {wait}s (HTTP {e.code})",
                      file=sys.stderr)
                time.sleep(wait)
                continue
            raise SystemExit(f"API error {e.code}: {detail[:400]}")
        except urllib.error.URLError as e:
            if attempt < retries - 1:
                time.sleep(2 ** (attempt + 1))
                continue
            raise SystemExit(f"Network error: {e.reason}")

        candidates = result.get("candidates", [])
        if candidates:
            for part in candidates[0].get("content", {}).get("parts", []):
                if "inlineData" in part:
                    return base64.b64decode(part["inlineData"]["data"])
            last_problem = f"finishReason {candidates[0].get('finishReason', 'UNKNOWN')}"
        else:
            last_problem = "blockReason " + result.get("promptFeedback", {}).get(
                "blockReason", "UNKNOWN")

        # A 200 that carries no image — IMAGE_OTHER and friends. These are not
        # deterministic: the same prompt usually succeeds on a later attempt, so
        # a batch of a few hundred assets must not die on the first one.
        if attempt < retries - 1:
            wait = 2 ** (attempt + 1)
            print(f"  no image ({last_problem}); retry {attempt + 1}/{retries - 1} after {wait}s",
                  file=sys.stderr)
            time.sleep(wait)

    raise SystemExit(f"No image after {retries} attempts (last: {last_problem})")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--prompt", required=True)
    ap.add_argument("--reference", action="append", default=[],
                    help="Image to match for style. Repeatable. This is the main consistency lever.")
    ap.add_argument("--out", required=True, help="Where to write the PNG")
    ap.add_argument("--aspect-ratio", default="1:1")
    ap.add_argument("--resolution", default="1K")
    ap.add_argument("--model", default=DEFAULT_MODEL)
    ap.add_argument("--api-key", default=None, help="Prefer ~/.banana/.env over passing this")
    ap.add_argument("--force", action="store_true", help="Regenerate even if --out exists")
    args = ap.parse_args()

    if args.aspect_ratio not in VALID_RATIOS:
        raise SystemExit(f"Invalid aspect ratio. Valid: {sorted(VALID_RATIOS)}")
    if args.resolution not in VALID_RESOLUTIONS:
        raise SystemExit(f"Invalid resolution. Valid: {sorted(VALID_RESOLUTIONS)}")

    out = Path(args.out)
    if out.exists() and not args.force:
        print(f"skip (exists): {out}")
        return

    for ref in args.reference:
        if not Path(ref).is_file():
            raise SystemExit(f"Reference not found: {ref}")

    api_key = resolve_api_key(args.api_key)
    if not api_key:
        raise SystemExit("No API key found in ~/.banana/.env, ~/.banana_key, or the environment")

    png = generate(args.prompt, args.reference, args.model,
                   args.aspect_ratio, args.resolution, api_key)

    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(png)
    print(f"wrote {out} ({len(png) // 1024} KB, {len(args.reference)} reference(s))")


if __name__ == "__main__":
    main()
