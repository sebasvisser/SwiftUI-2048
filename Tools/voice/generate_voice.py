#!/usr/bin/env python3
"""Generate character voice lines for Salt and Rust.

Dev tooling only — this never ships. It calls ElevenLabs at build time and
writes MP3s into Resources/Voice; the app plays them with AVAudioPlayer and
makes no network calls at runtime. Same arrangement as the Romanian course
generator in Sebas@Ewals/tools/audio_gen, for the same reasons.

Only *quoted speech* is voiced. A Salt and Rust line mixes narration with
dialogue —

    She is coiling a line and does not stop.
    "Water-finder. If you find any, I'd like it noted that I asked first."

— and reading the narration in the character's own voice would be wrong: she is
not the one describing her hands. The narration stays on the page.

    export ELEVENLABS_API_KEY=...
    python3 Tools/voice/generate_voice.py --speaker Mira --dry-run
    python3 Tools/voice/generate_voice.py --speaker Mira --voice jade
    python3 Tools/voice/generate_voice.py --sample --line start
"""

import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "SwiftUI2048" / "Resources" / "salt_and_rust_content.json"
OUT = ROOT / "SwiftUI2048" / "Resources" / "Voice"

API = "https://api.elevenlabs.io/v1/text-to-speech"
MODEL = "eleven_multilingual_v2"
FORMAT = "mp3_44100_128"

# Candidates researched against the writing rather than picked off the top of
# the default list. Mira is twenty-odd, salt-bleached, and her register is flat
# and unimpressed — "He is stupid in the way that is dangerous, not the way that
# is funny." What that needs is low, dry and a little rough, not warm or bright.
VOICES = {
    "jade":     ("FCYF8vBfwu11whOhvb94", "Jade — edgy, nonchalant, low register with vocal fry"),
    "mithiru":  ("fVUIeVRB3vuo1X2r1gMM", "Mithiru — young, low, husky, calm"),
    "charmion": ("lUCNYQh2kqW2wiie85Qk", "Charmion — British, soft and husky, serious"),
    "mora":     ("YHcCpa6SBWnKDaCPZJQR", "Mora — older, gritty, weathered"),
}

# Settings chosen for a laconic delivery: high stability so she does not emote
# her way through flat lines, low style so it stays underplayed.
SETTINGS = {"stability": 0.55, "similarity_boost": 0.75, "style": 0.15,
            "use_speaker_boost": True}

QUOTED = re.compile(r'"([^"]+)"')


def spoken_parts(text):
    """Just the quoted speech, in order, with the narration dropped."""
    return [m.group(1).strip() for m in QUOTED.finditer(text) if m.group(1).strip()]


def lines_for(speaker, content):
    """Every line that speaker says, as (line id, spoken text)."""
    found = []
    for dialogue in content["dialogues"]:
        for line in dialogue["lines"]:
            if line.get("speaker") != speaker:
                continue
            parts = spoken_parts(line["text"])
            if not parts:
                continue
            # One file per line: the pauses between a character's own sentences
            # are part of the performance and are better left to the model than
            # stitched from separate clips.
            found.append((f"{dialogue['id']}_{line['id']}", " ".join(parts)))
    return found


def synthesise(text, voice_id, api_key):
    body = json.dumps({
        "text": text,
        "model_id": MODEL,
        "voice_settings": SETTINGS,
    }).encode("utf-8")

    request = urllib.request.Request(
        f"{API}/{voice_id}?output_format={FORMAT}",
        data=body, method="POST",
        headers={"xi-api-key": api_key, "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=120) as response:
            return response.read()
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", "replace")[:300] if error.fp else ""
        raise SystemExit(f"ElevenLabs {error.code}: {detail}")


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--speaker", default="Mira", help="Display name as it appears in the content")
    parser.add_argument("--voice", default="jade", choices=sorted(VOICES))
    parser.add_argument("--dry-run", action="store_true", help="List what would be generated")
    parser.add_argument("--sample", action="store_true",
                        help="One line in every candidate voice, for choosing between them")
    parser.add_argument("--line", default=None, help="With --sample: which line id to use")
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()

    content = json.loads(CONTENT.read_text())
    lines = lines_for(args.speaker, content)
    if not lines:
        raise SystemExit(f"{args.speaker} has no quoted speech in the content")

    total = sum(len(text) for _, text in lines)
    print(f"{args.speaker}: {len(lines)} spoken lines, {total} characters")

    if args.dry_run:
        for name, text in lines:
            print(f"  {name:28} {len(text):4}  {text[:70]}")
        return

    api_key = os.environ.get("ELEVENLABS_API_KEY")
    if not api_key:
        raise SystemExit("Set ELEVENLABS_API_KEY (see Sebas@Ewals/tools/audio_gen/.env)")

    if args.sample:
        # The same real line in every candidate, so the choice is made on the
        # writing rather than on a demo sentence.
        chosen = next((l for l in lines if args.line and l[0].endswith(args.line)), lines[0])
        name, text = chosen
        directory = ROOT / "build" / "voice_samples"
        directory.mkdir(parents=True, exist_ok=True)
        print(f'\nsample line: "{text[:80]}"')
        for key, (voice_id, description) in VOICES.items():
            path = directory / f"{args.speaker.lower()}_{key}.mp3"
            path.write_bytes(synthesise(text, voice_id, api_key))
            print(f"  {key:9} {path.stat().st_size // 1024:4} KB  {description}")
        print(f"\nlisten: open {directory}")
        return

    voice_id, description = VOICES[args.voice]
    directory = OUT / args.speaker.lower()
    directory.mkdir(parents=True, exist_ok=True)
    print(f"voice: {description}\n")

    for name, text in lines:
        path = directory / f"{name}.mp3"
        if path.exists() and not args.force:
            print(f"  skip {name}")
            continue
        path.write_bytes(synthesise(text, voice_id, api_key))
        print(f"  {name:28} {path.stat().st_size // 1024:4} KB")

    print(f"\n{len(lines)} clips -> {directory.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
