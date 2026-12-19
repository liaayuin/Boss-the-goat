#!/usr/bin/env python3
"""Generates PLACEHOLDER spoken dialogue (English, Amharic, Afaan Oromo) with eSpeak NG, one voice per character.
Robotic on purpose: replace with real voice actors (docs/localization.md). Output: audio/voice/<lang>/<key>.ogg
Needs: espeak-ng, ffmpeg.   Run from the project root: python3 tools/gen_voice.py"""
import json, os, re, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor

LANG = {"en": "en-us", "am": "am", "om": "om"}
# prefix -> (variant, pitch, speed)
VOICES = [
    ("hana.", "f3", 64, 165), ("almaz.", "f2", 28, 135), ("biniam.", "m3", 58, 175), ("view.", "m1", 38, 150), ("lean.", "m1", 38, 150),
    ("afar.ali", "m2", 40, 150), ("afar.", "f3", 60, 160), ("harari.shop", "m5", 35, 145), ("harari.", "f4", 66, 165),
    ("tigray.", "f3", 58, 160), ("oromia.", "f5", 56, 160), ("claude.", "robosoft3", 52, 170),
]

def pick(key):
    for pre, var, pitch, speed in VOICES:
        if key.startswith(pre):
            return var, pitch, speed
    return None

def render(args):
    lang, key, text = args
    v = pick(key)
    out = f"audio/voice/{lang}/{key}.ogg"
    with tempfile.TemporaryDirectory() as td:
        wav = os.path.join(td, "t.wav")
        subprocess.run(["espeak-ng", "-v", f"{LANG[lang]}+{v[0]}", "-p", str(v[1]), "-s", str(v[2]), "-w", wav, text], check=True, capture_output=True)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-ac", "1", "-ar", "22050", "-c:a", "libvorbis", "-q:a", "1", out], check=True)
    return out

def main():
    en = json.load(open("data/strings_en.json"))
    jobs = []
    for lang in LANG:
        os.makedirs(f"audio/voice/{lang}", exist_ok=True)
        tr = en if lang == "en" else json.load(open(f"data/strings_{lang}.json"))
        for key, text in tr.items():
            if key.endswith(".name") or "%" in en.get(key, "") or not pick(key) or not text.strip():
                continue
            jobs.append((lang, key, text.replace("\n", " ")))
    with ThreadPoolExecutor(max_workers=6) as ex:
        done = list(ex.map(render, jobs))
    print("voice files:", len(done))

if __name__ == "__main__":
    main()
