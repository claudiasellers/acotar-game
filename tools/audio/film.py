"""The opening film's score ("Once", L33; retimed to the owner's voiceover by
L93): one continuous cue, merged into gen_act1_audio.py's SOUNDS and CUES.
Self-made, CC0.

Every section starts on a beat of the film, read from tools/film/opening_voice.py
(the voice is the film's clock), and the whole score ducks under her voice
(audio/voice/opening_film.ogg) so the words always sit on top:
  black_open lullaby hum | court harp and celesta | beasts horror drone |
  slaves work drum | war drums and choir | treaty bell, slow lullaby |
  wall glass shimmer and wind | cottage_ext hearth cello | wolf_eye silence,
  then a sub sting just before the title | title swell.
"""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "film"))
import opening_voice  # noqa: E402

from dsp import (SR, bell, bp, celesta, env_ar, env_exp, fade, harp, hp, lp, midi, pad,
                 piano, place, reverb, reverb_ir, rng, rms_to, saturate, secs,
                 smooth_random, thump, voiced, white, osc_phase)

VOICE = os.path.join(opening_voice.ROOT, "audio", "voice", "opening_film.ogg")
## How far the score sinks while she speaks, and how it moves.
DUCK_DB = 12.0
DUCK_LEAD = 0.15
## The duck holds through the small gaps between words and phrases.
DUCK_HOLD = 0.6
DUCK_ATTACK = 0.08
DUCK_RELEASE = 0.9

# The lullaby: a simple rocking tune in D major (beats of 0.75 s).
LULLABY = [(74, 2), (71, 1), (69, 2), (71, 1), (74, 2), (76, 1), (74, 3),
           (71, 2), (69, 1), (67, 2), (69, 1), (71, 2), (69, 1), (66, 3)]


def _hum(f, s, r):
    """A lone voice humming 'mm': soft harmonics through a closed-mouth formant."""
    n = secs(s)
    t = np.arange(n) / SR
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.4, 0, 1)
    v = voiced(r, np.full(n, f) * vib, [(280, 3, 1.0), (2400, 6, 0.08)], breath=0.03, rough=0.05)
    return lp(v, 2500) * env_ar(n, 0.12, 0.35, max(s - 0.47, 0))


def _melody(voice_fn, start, beat, gain, notes, ev, transpose=0, pan=0.1):
    t = start
    for m, d in notes:
        ev.append((t, voice_fn(midi(m + transpose), d * beat + 0.4), gain, pan))
        t += d * beat
    return t


def _cello(f, s, r):
    """A bowed cello line: rich harmonics, slow bow attack, vibrato."""
    n = secs(s)
    t = np.arange(n) / SR
    vib = 1 + 0.008 * np.sin(2 * np.pi * 5.0 * t) * np.clip((t - 0.3) / 0.5, 0, 1)
    ph = osc_phase(np.full(n, f) * vib)
    x = sum(np.sin(ph * k) / k ** 1.1 for k in range(1, 14))
    x = bp(x, 70, 2200) + 0.04 * bp(white(r, n), 1500, 4000)
    return x * env_ar(n, 0.35, 0.6, max(s - 0.95, 0))


def _choir(freqs, s, r):
    out = np.zeros(secs(s))
    for f in freqs:
        n = secs(s)
        v = voiced(r, np.full(n, f) * (1 + 0.005 * smooth_random(r, n, 4, -1, 1)),
                   [(750, 4, 1.0), (1150, 5, 0.6), (2600, 7, 0.2)], breath=0.08, rough=0.1)
        out += v / (np.max(np.abs(v)) + 1e-9)
    return out * env_ar(secs(s), 1.0, 2.0, max(s - 3.0, 0)) / len(freqs)


def _drum(r, f=60, decay=0.25, slap=0.3):
    s = 0.9
    x = thump(f, s, decay, 0.5)
    x += lp(white(r, secs(s)), 900) * env_exp(secs(s), 0.03, 0.001) * slap
    return x


def _voice_duck(n):
    """Gain curve (n samples) that sinks DUCK_DB under the voice, a little ahead of it."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", VOICE, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    v = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
    hop = SR // 100
    frames = len(v) // hop
    rms = np.sqrt(np.mean(v[:frames * hop].reshape(frames, hop) ** 2, axis=1) + 1e-12)
    speech = (20 * np.log10(rms) > -42.0).astype(np.float64)
    hold = int(DUCK_HOLD * 100)
    held = speech.copy()
    for k in range(1, hold + 1):
        held[k:] = np.maximum(held[k:], speech[:-k])
    lead = int(DUCK_LEAD * 100)
    speech = np.concatenate([held[lead:], np.zeros(lead)])
    up, down = 1 - np.exp(-1 / (DUCK_ATTACK * 100)), 1 - np.exp(-1 / (DUCK_RELEASE * 100))
    env = np.zeros(frames)
    e = 0.0
    for i in range(frames):
        e += (speech[i] - e) * (up if speech[i] > e else down)
        env[i] = e
    env = np.interp(np.arange(n) / hop, np.arange(frames), env, right=0.0)
    return 10 ** (-DUCK_DB * env / 20)


def _wind(r, s):
    """Snow wind: band-limited noise that gusts slowly."""
    n = secs(s)
    w = bp(white(r, n), 180, 900) * (0.35 + 0.65 * smooth_random(r, n, 0.25, 0, 1) ** 2)
    return w * env_ar(n, 2.5, 3.0, max(s - 5.5, 0))


def opening_film():
    r = rng(1001)
    T = dict(opening_voice.timeline()[0])
    length = opening_voice.film_length()
    ev = []
    beat = 0.75
    # black_open: lullaby hum, one lone voice, a breath of pad under it.
    ev.append((0.0, pad([midi(50), midi(57)], T["court"] + 1.0, 4.0, 3.0, 500, r), 0.35, 0.0))
    _melody(lambda f, s: _hum(f, s, r), 0.8, beat, 0.5, LULLABY[:7], ev, -12)
    # court: harp and celesta, the faeries' beauty (E lydian, glitter).
    t0 = T["court"]
    ev.append((t0, pad([midi(m) for m in (52, 59, 64, 68, 70)], T["beasts"] - t0 + 1.0, 1.5, 2.5, 1800, r), 0.45, 0.0))
    t = t0
    for k in range(24):
        ev.append((t, harp(midi([64, 68, 71, 75, 78, 76][k % 6] + (12 if k >= 12 else 0)), 2.0, r), 0.24, -0.3 + (k % 6) * 0.12))
        t += 0.25
    _melody(lambda f, s: celesta(f, s + 0.6, r), t0 + 1.0, 0.5, 0.3, [(88, 2), (90, 1), (92, 3), (95, 2), (92, 2), (90, 4), (88, 4)], ev, 0, 0.3)
    # beasts: the horror drone, the beauty cut off; sub and a dissonant cluster.
    t0, d = T["beasts"], T["slaves"] - T["beasts"] + 1.0
    for f, g in ((36.7, 0.9), (73.4, 0.3), (77.8, 0.25), (110.0 * 1.06, 0.15)):
        n = secs(d)
        tt = np.arange(n) / SR
        ev.append((t0, np.sin(2 * np.pi * f * tt) * env_ar(n, 0.8, 2.0, d - 2.8), g, 0.0))
    ev.append((t0, bp(white(r, secs(d)), 300, 1200) * env_ar(secs(d), 1.5, 2.0, d - 3.5), 0.05, 0.0))
    # slaves: the work drum, a steady low beat and a dull ostinato.
    t = T["slaves"]
    while t < T["war"]:
        ev.append((t, _drum(r, 58, 0.22, 0.25), 0.55, -0.1))
        ev.append((t + 0.9, _drum(r, 64, 0.15, 0.15), 0.3, 0.1))
        t += 1.5
    ev.append((T["slaves"], pad([midi(38), midi(45), midi(50)], T["war"] - T["slaves"] + 0.5, 1.0, 1.5, 450, r), 0.5, 0.0))
    # war: big drums and a choir in D minor.
    t = T["war"]
    k = 0
    while t < T["treaty"]:
        ev.append((t, _drum(r, 48, 0.4, 0.6), 0.9, -0.4 + 0.8 * (k % 2)))
        if k % 4 == 3:
            ev.append((t + 0.3, _drum(r, 55, 0.3, 0.5), 0.6, 0.0))
        t += 0.75 if k % 8 < 6 else 0.375
        k += 1
    step = (T["treaty"] - T["war"]) / 4.0
    for i, ch in enumerate(([50, 57, 62, 65], [46, 53, 58, 62], [48, 55, 60, 64], [45, 52, 57, 61])):
        ev.append((T["war"] + i * step, _choir([midi(m) for m in ch], step + 1.0, r), 0.5, 0.0))
    # treaty: one bell, then the lullaby slow on piano (it rings on into the Wall).
    ev.append((T["treaty"], bell(midi(50), 6.0, r), 0.5, 0.0))
    _melody(lambda f, s: piano(f, s + 1.0, r), T["treaty"] + 1.5, 0.62, 0.3, LULLABY[:7], ev, 0, 0.1)
    # wall: glass shimmer, beating high partials and sparse glass notes; snow
    # wind comes up as the film crosses the Wall.
    t0, d = T["wall"], T["cottage_ext"] - T["wall"]
    n = secs(d)
    tt = np.arange(n) / SR
    glass = sum(np.sin(2 * np.pi * f * tt) * smooth_random(r, n, 0.2, 0, 1) ** 2 for f in (1760, 1763.5, 2637, 2641, 3520))
    ev.append((t0, glass * env_ar(n, 3.0, 4.0, d - 7.0) * 0.05, 1.0, 0.0))
    t = t0 + 2.0
    while t < T["change_scene"]:
        ev.append((t, bell(midi(int(r.choice([86, 88, 93, 95, 98]))), 3.5, r), 0.12, float(r.uniform(-0.6, 0.6))))
        t += float(r.uniform(2.5, 4.5))
    ev.append((t0, pad([midi(62), midi(69)], d, 4.0, 4.0, 700, r), 0.25, 0.0))
    ev.append((T["wash"], _wind(r, T["cottage_ext"] - T["wash"] + 2.0), 0.16, 0.0))
    # cottage_ext: the hearth, a warm cello line, near silence, a few crackles
    # until she steps out at dawn into the wind.
    cello_line = [(50, 4), (57, 2), (55, 2), (54, 4), (52, 4), (50, 3), (49, 1), (50, 4),
                  (55, 4), (57, 2), (59, 2), (57, 4), (55, 2), (54, 2), (52, 4), (50, 8)]
    t = T["cottage_ext"] + 1.0
    for m, dd in cello_line * 2:
        if t > T["wolf_eye"] - 4.0:
            break
        ev.append((t, _cello(midi(m), dd * 0.9 + 0.5, r), 0.32, -0.15))
        t += dd * 0.9
    for i, ch in enumerate([[38, 45, 50], [43, 50, 55], [38, 45, 50], [45, 52, 57]] * 4):
        if T["cottage_ext"] + i * 4.2 < T["wolf_eye"] - 2.0:
            ev.append((T["cottage_ext"] + i * 4.2, pad([midi(m) for m in ch], 5.5, 1.5, 2.0, 600, r), 0.28, 0.0))
    for _ in range(30):
        at = float(r.uniform(T["cottage_ext"], T["dawn"]))
        g = secs(float(r.uniform(0.003, 0.02)))
        ev.append((at, hp(white(r, g), 1500) * env_exp(g, 0.004, 0.0003), 0.08, float(r.uniform(-0.5, 0.5))))
    ev.append((T["dawn"], _wind(r, T["wolf_eye"] - T["dawn"] + 1.0), 0.12, 0.0))
    # wolf_eye: silence; the wolf's sub sting just before the title; the title swell.
    ev.append((T["title"] - 0.5, saturate(thump(34, 3.0, 1.2, 0.3) * 1.5, 1.5), 0.9, 0.0))
    swell = [midi(m) for m in (50, 57, 62, 66, 69, 74)]
    ev.append((T["title"], pad(swell, 9.0, 5.0, 1.0, 2400, r), 0.8, 0.0))
    for k in range(16):
        ev.append((T["title"] + 1.0 + k * 0.3, harp(midi([62, 66, 69, 74][k % 4] + (12 if k >= 8 else 0)), 2.5, r), 0.22, -0.4 + (k % 4) * 0.25))
    for f in (74, 81, 86):
        ev.append((T["title"] + 5.5, bell(midi(f), 3.5, r), 0.18, 0.0))

    x = np.zeros((2, secs(length)))
    for at, sig, gain, pan in ev:
        place(x, sig, at, gain, pan)
    x = reverb(x, reverb_ir(r, 3.0, 0.6), 0.4)
    # The silence under the wolf's eye is real silence before the sting.
    gate = np.ones(x.shape[1])
    a, b = secs(T["wolf_eye"] - 1.0), secs(T["wolf_eye"] + 0.5)
    gate[a:b] = np.linspace(1, 0, b - a)
    gate[b:secs(T["title"] - 0.6)] = 0.0
    x *= gate
    end = secs(length - 1.5)
    x[:, end:] *= np.linspace(1, 0, x.shape[1] - end)
    # Level first, then the duck, so the music doesn't swell back up between lines.
    return rms_to(x, -20) * _voice_duck(x.shape[1])


SOUNDS = {"music/opening_film": (opening_film, 3, "Opening film score 'Once' (3:05): lullaby, beauty, war, the Wall, hearth, title swell")}
CUES = {"music_opening_film": (["music/opening_film"], -2, 0, False, True, 0)}
