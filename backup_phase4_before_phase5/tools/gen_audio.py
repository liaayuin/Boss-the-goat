#!/usr/bin/env python3
"""Generates ALL placeholder audio for Abay procedurally (original, no licensing issues).
Run from the project root:  python3 tools/gen_audio.py
Real voice acting and music by Ethiopian performers should replace these (see docs/audio_plan.md)."""
import numpy as np, wave, os, subprocess, shutil
from scipy.signal import butter, lfilter

rng = np.random.default_rng(7)
OUT = "audio"
os.makedirs(OUT, exist_ok=True)

def save(name, x, sr):
    x = np.clip(x, -1, 1)
    pcm = (x * 32767).astype("<i2")
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes(pcm.tobytes())

def lp(x, fc, sr, o=2): b, a = butter(o, fc / (sr / 2), "low"); return lfilter(b, a, x)
def hp(x, fc, sr, o=2): b, a = butter(o, fc / (sr / 2), "high"); return lfilter(b, a, x)
def bp(x, lo, hi, sr, o=2): b, a = butter(o, [lo / (sr / 2), min(hi, sr / 2 - 100) / (sr / 2)], "band"); return lfilter(b, a, x)
def norm(x, peak=0.8): return x / (np.max(np.abs(x)) + 1e-9) * peak
def env_ad(n, a, d, sr): t = np.arange(n) / sr; return np.minimum(t / max(a, 1e-4), 1) * np.exp(-t / d)

def loopify(x, fade):
    w = np.linspace(0, 1, fade)
    y = x[:-fade].copy()
    y[:fade] = x[:fade] * w + x[-fade:] * (1 - w)
    return y

# ---------------- ambience (22.05 kHz, looped) ----------------
SR = 22050
def wind():
    n = SR * 24
    w = rng.standard_normal(n)
    a = lp(w, 450, SR)
    lfo = lp(rng.standard_normal(n), 0.35, SR, 1); lfo = (lfo - lfo.min()) / (lfo.max() - lfo.min())
    a *= 0.35 + 0.65 * lfo
    b = bp(w, 700, 1400, SR) * (0.1 + 0.5 * np.roll(lfo, SR * 3) ** 2)
    return loopify(norm(a + b * 0.5, 0.55), SR * 2)

def birds():
    n = SR * 28
    x = np.zeros(n)
    t_ev = 0.5
    while t_ev < 26:
        kind = rng.integers(0, 3)
        f0 = [2600, 3600, 1900][kind]
        for k in range(rng.integers(2, 6)):
            dur = rng.uniform(0.05, 0.14)
            m = int(dur * SR); tt = np.arange(m) / SR
            sweep = f0 * (1 + 0.35 * np.sin(np.pi * tt / dur) * (1 if kind != 2 else -1)) + rng.uniform(-150, 150)
            ph = 2 * np.pi * np.cumsum(sweep) / SR
            s = (np.sin(ph) + 0.3 * np.sin(2 * ph)) * np.sin(np.pi * tt / dur) ** 2
            i = int((t_ev + k * (dur + 0.05)) * SR)
            x[i:i + m] += s * 0.4
        t_ev += rng.uniform(1.2, 4.5)
    return loopify(norm(x, 0.5), SR)

def stream():
    n = SR * 16
    w = rng.standard_normal(n)
    a = bp(w, 350, 2800, SR)
    mod = lp(rng.standard_normal(n), 14, SR, 1); mod = 0.65 + 0.35 * mod / (np.abs(mod).max())
    s = hp(w, 3500, SR) * (0.15 + 0.2 * np.abs(lp(rng.standard_normal(n), 25, SR, 1)) / 0.3)
    return loopify(norm(a * mod + s * 0.35, 0.6), SR)

# ---------------- music (22.05 kHz, looped): pentatonic, krar-like plucks ----------------
def pluck(f, dur, sr, decay=0.9965):
    N = max(int(sr / f), 2); buf = rng.uniform(-1, 1, N) * 0.8; buf = lp(buf, 6000, sr, 1)
    out = np.empty(int(sr * dur))
    for i in range(len(out)):
        j = i % N
        out[i] = buf[j]
        buf[j] = decay * 0.5 * (buf[j] + buf[(j + 1) % N])
    return out * np.linspace(1, 0.85, len(out))

def music():
    bpm = 84; beat = 60 / bpm
    bars = 16; total = bars * 4 * beat
    n = int(total * SR); mix = np.zeros(n + SR * 4)
    root = 196.0  # G3; major pentatonic degrees (1 2 3 5 6) = a tizita-flavoured scale
    degs = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]
    def note(idx, t0, dur, gain, o=0):
        f = root * 2 ** ((degs[idx] + o) / 12)
        s = pluck(f, dur, SR) * gain
        i = int(t0 * SR); mix[i:i + len(s)] += s
    motifs = {"A": [4, None, 5, 4, 3, None, 2, 3], "B": [5, 6, 7, 6, 5, None, 4, 3], "C": [3, 4, 5, None, 7, 6, 5, 4], "D": [2, 3, 4, 3, 2, None, 1, 0]}
    form = "AABA" "AACD" "AABA" "CDAD"
    for bar, m in enumerate(form):
        pat = motifs[m]
        for k, idx in enumerate(pat):
            if idx is None: continue
            note(idx, (bar * 4 + k * 0.5) * beat, 1.6, 0.34)
        # arpeggiated accompaniment (low)
        for k, idx in enumerate([0, 2, 3, 2, 0, 2, 3, 2]):
            note(idx, (bar * 4 + k * 0.5) * beat, 1.2, 0.16, -12)
    # soft drone
    t = np.arange(len(mix)) / SR
    drone = 0.05 * np.sin(2 * np.pi * root / 2 * t) + 0.03 * np.sin(2 * np.pi * root * 0.75 * t)
    mix += drone * (0.7 + 0.3 * np.sin(2 * np.pi * t / (total / 2)))
    # wrap the tail over the head for a seamless loop
    tail = mix[n:]; mix = mix[:n]; mix[:len(tail)] += tail
    return norm(mix, 0.6)

# ---------------- short effects (44.1 kHz) ----------------
S = 44100
def step(kind, seed):
    r = np.random.default_rng(seed); m = int(0.16 * S)
    w = r.standard_normal(m); t = np.arange(m) / S
    if kind == "grass":
        x = lp(w, 2200, S) * np.exp(-t / 0.035) + hp(w, 3500, S) * np.exp(-t / 0.02) * 0.4
    else:
        x = lp(w, 1100, S) * np.exp(-t / 0.03) + np.sin(2 * np.pi * 85 * t) * np.exp(-t / 0.04) * 0.6
    return norm(x, 0.5)

def tone(f, dur, a=0.005, d=0.12, harm=(1.0, 0.3, 0.1)):
    m = int(dur * S); t = np.arange(m) / S
    s = sum(h * np.sin(2 * np.pi * f * (k + 1) * t) for k, h in enumerate(harm))
    return s * env_ad(m, a, d, S)

def seq(notes, gap, dur=0.25, d=0.12):
    out = np.zeros(int((gap * len(notes) + dur + 0.4) * S))
    for i, f in enumerate(notes):
        s = tone(f, dur + 0.3, d=d); j = int(i * gap * S); out[j:j + len(s)] += s * 0.5
    return out

def blip(f1, f2, seed):
    r = np.random.default_rng(seed); m = int(0.075 * S); t = np.arange(m) / S
    saw = 2 * ((261.6 * t) % 1) - 1
    v = bp(saw, f1 * 0.8, f1 * 1.25, S, 1) + 0.7 * bp(saw, f2 * 0.85, f2 * 1.2, S, 1)
    return norm(v * np.minimum(t / 0.006, 1) * np.exp(-t / 0.035), 0.6)

def bleat(f=420, dur=0.7, seed=1):
    m = int(dur * S); t = np.arange(m) / S
    fm = f * (1 + 0.22 * np.exp(-t / 0.25)) * (1 + 0.04 * np.sin(2 * np.pi * 28 * t))
    ph = 2 * np.pi * np.cumsum(fm) / S
    saw = 2 * ((ph / (2 * np.pi)) % 1) - 1
    v = bp(saw, 650, 900, S, 1) + 0.8 * bp(saw, 1150, 1500, S, 1)
    return norm(v * np.minimum(t / 0.04, 1) * np.exp(-t / 0.5) * (1 - 0.25 * np.sin(2 * np.pi * 28 * t) ** 2), 0.6)

def shutter():
    r = np.random.default_rng(3); x = np.zeros(int(0.3 * S))
    for t0, g in ((0.0, 1.0), (0.07, 0.8)):
        m = int(0.02 * S); w = bp(r.standard_normal(m), 1800, 7000, S) * np.exp(-np.arange(m) / (0.004 * S))
        i = int(t0 * S); x[i:i + m] += w * g
    th = np.sin(2 * np.pi * 180 * np.arange(int(0.05 * S)) / S) * np.exp(-np.arange(int(0.05 * S)) / (0.012 * S)); x[:len(th)] += th * 0.6
    return norm(x, 0.7)

def splash():
    m = int(0.35 * S); t = np.arange(m) / S; w = np.random.default_rng(9).standard_normal(m)
    return norm(bp(w, 500, 4500, S) * np.exp(-t / 0.09) * np.minimum(t / 0.01, 1), 0.5)

def cheer():
    m = int(2.2 * S); t = np.arange(m) / S; w = np.random.default_rng(5).standard_normal(m)
    c = bp(w, 500, 2500, S) * (np.minimum(t / 0.3, 1) * np.exp(-np.maximum(t - 0.6, 0) / 0.8))
    c *= 0.7 + 0.3 * np.sin(2 * np.pi * 7 * t)
    return norm(c, 0.6)

def kick():
    m = int(0.14 * S); t = np.arange(m) / S
    return norm(np.sin(2 * np.pi * (120 - 400 * t) * t) * np.exp(-t / 0.04) + lp(np.random.default_rng(2).standard_normal(m), 700, S) * np.exp(-t / 0.02) * 0.5, 0.7)


def clap():
    m = int(0.35 * S); t = np.arange(m) / S; w = np.random.default_rng(21).standard_normal(m)
    return norm(bp(w, 1500, 7000, S) * (np.exp(-t / 0.018) + 0.35 * np.exp(-np.maximum(t - 0.05, 0) / 0.09) * (t > 0.05)), 0.8)

def shout():
    m = int(0.42 * S); t = np.arange(m) / S
    f = 300 + 180 * np.sin(np.pi * np.minimum(t / 0.42, 1)) + 20 * np.sin(2 * np.pi * 9 * t)
    ph = 2 * np.pi * np.cumsum(f) / S; saw = 2 * ((ph / (2 * np.pi)) % 1) - 1
    v = bp(saw, 600, 900, S, 1) + 0.9 * bp(saw, 1100, 1500, S, 1) + 0.4 * bp(saw, 2300, 2900, S, 1)
    return norm(v * np.minimum(t / 0.03, 1) * np.exp(-np.maximum(t - 0.2, 0) / 0.12), 0.7)

def bonk():
    m = int(0.28 * S); t = np.arange(m) / S
    body = np.sin(2 * np.pi * (240 - 500 * t) * t) * np.exp(-t / 0.07)
    click = bp(np.random.default_rng(4).standard_normal(m), 800, 5000, S) * np.exp(-t / 0.008)
    wob = np.sin(2 * np.pi * 620 * t) * np.exp(-t / 0.05) * 0.3
    return norm(body + click * 0.6 + wob, 0.8)

def chatter():
    out = np.zeros(int(0.7 * S))
    for k in range(7):
        m = int(0.055 * S); t = np.arange(m) / S
        f = 1000 + 600 * np.sin(np.pi * t / 0.055) + k * 40
        ph = 2 * np.pi * np.cumsum(f) / S; saw = 2 * ((ph / (2 * np.pi)) % 1) - 1
        v = bp(saw, 900, 1700, S, 1) * np.sin(np.pi * t / 0.055) ** 2
        i = int(k * 0.085 * S); out[i:i + m] += v
    return norm(out, 0.6)

def screech():
    m = int(0.5 * S); t = np.arange(m) / S
    f = 900 + 900 * np.minimum(t / 0.25, 1) * (1 - 0.3 * np.maximum(t - 0.25, 0) / 0.25) + 40 * np.sin(2 * np.pi * 35 * t)
    ph = 2 * np.pi * np.cumsum(f) / S; saw = 2 * ((ph / (2 * np.pi)) % 1) - 1
    return norm(bp(saw, 1100, 2800, S, 1) * np.minimum(t / 0.03, 1) * np.exp(-np.maximum(t - 0.25, 0) / 0.12), 0.65)

def bean():
    return seq([1568, 2093], 0.06, 0.12, 0.07) * 0.7

def whoosh():
    m = int(0.3 * S); t = np.arange(m) / S; w = np.random.default_rng(8).standard_normal(m)
    return norm(bp(w, 400, 3500, S, 1) * np.sin(np.pi * t / 0.3) ** 2, 0.5)

def gong():
    m = int(2.2 * S); t = np.arange(m) / S
    v = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in ((110, 1, 1.2), (176, 0.7, 0.9), (251, 0.5, 0.7), (330, 0.3, 0.5)))
    return norm(v * np.minimum(t / 0.01, 1), 0.7)

def fail():
    return seq([392, 349, 311, 262], 0.22, 0.4, 0.3)

def write_new():
    save("clap", clap(), S); save("shout", shout(), S); save("bonk", bonk(), S)
    save("monkey_chatter", chatter(), S); save("monkey_screech", screech(), S)
    save("bean", bean(), S); save("whoosh", whoosh(), S); save("gong", gong(), S); save("fail", fail(), S)

def write_all():
    save("wind", wind(), SR); save("birds", birds(), SR); save("stream", stream(), SR)
    print("music (slow, plucked-string synthesis)...")
    save("music", music(), SR)
    for i in range(1, 4):
        save(f"step_grass_{i}", step("grass", i), S); save(f"step_dirt_{i}", step("dirt", 10 + i), S)
    save("ui_click", tone(1300, 0.06, d=0.02, harm=(1, 0.2)) * 0.6, S)
    save("ui_confirm", seq([660, 990], 0.08, 0.2), S)
    pent = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5]
    save("pickup", seq([pent[0], pent[2], pent[3], pent[5]], 0.07, 0.25), S)
    save("success", seq([pent[0], pent[2], pent[3], pent[4], pent[5], pent[5] * 1.26], 0.11, 0.4, 0.25), S)
    save("phone_ping", seq([880, 1318], 0.09, 0.15, 0.08), S)
    save("shutter", shutter(), S); save("splash", splash(), S); save("cheer", cheer(), S); save("kick", kick(), S)
    save("goat_bleat", bleat(430, 0.7), S); save("goat_bleat_2", bleat(380, 0.55, 4), S); save("sheep_baa", bleat(300, 0.9, 2), S)
    for i, (f1, f2) in enumerate([(700, 1200), (500, 1700), (350, 800), (800, 2300)], 1):
        save(f"blip_{i}", blip(f1, f2, i), S)
    save("blip_claude", tone(1040, 0.05, a=0.003, d=0.02, harm=(1, 0, 0.15)) * 0.5, S)

import sys
if '--new-only' in sys.argv:
    write_new(); print('new sounds written'); sys.exit(0)
write_all()
write_new()
# Compress long loops to Ogg Vorbis if ffmpeg has it (smaller project)
if shutil.which("ffmpeg"):
    for n in ("wind", "birds", "stream", "music"):
        r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"{OUT}/{n}.wav", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{n}.ogg"])
        if r.returncode == 0: os.remove(f"{OUT}/{n}.wav")
print("done", sorted(os.listdir(OUT)))
