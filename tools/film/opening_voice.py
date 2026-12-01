#!/usr/bin/env python3
"""The opening film's voice and its timeline (lane L93).

The owner's ElevenLabs read of the opening narration (2026-12-01) is the
film's clock: every caption, every cut and every score section is placed on
it. This file is the one place those times live.

  python3 tools/film/opening_voice.py      # writes audio/voice/opening_film.ogg

Source: /mnt/project-files/film/narration/feyre_intro_voiceover.mp3 (2:42,
mono). The take repeats three passages at its end; CUTS keeps one read of
each and opens the pause before her name. Times in LINES and BEATS are
seconds in that source file; film_time() maps them onto the film.

gen_film_data.py writes the captions and beats from here, and
tools/audio/film.py places the score's sections from here and ducks it
under the voice.
"""
import os
import subprocess
import sys
import tempfile

import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SOURCE = "/mnt/project-files/film/narration/feyre_intro_voiceover.mp3"
OUT = os.path.join(ROOT, "audio", "voice", "opening_film.ogg")
SR = 44100

## The film opens on cream and black for this long before she speaks.
VOICE_AT = 1.5
## (source in, source out, silence inserted before it). Edits sit in breaths.
CUTS = [
    (0.00, 84.75, 0.0),
    # "...ash wood can kill them." [pause] "My name is Feyre." The Wall falls
    # behind her and the film crosses into the real world in this pause.
    (84.75, 135.85, 3.3),
    # Repeated: "This winter is the worst yet... my sisters won't" (135.9-141.1,
    # second read drops "my father can't hunt"). Kept from it: "So I hunt."
    # and the first read of "They say some of them are getting through...".
    (141.40, 149.30, 0.5),
    # Repeated: "They say ... out of Prythian" (150.6-156.0). Kept: the last line.
    # Dropped after it: a second, broken-off "If I meet one" (160.5-161.5).
    (156.80, 160.00, 0.3),
]
TAIL = 0.6
FADE = 0.012

## Each caption's spoken span in the source (start of first word, end of last).
## The read follows the Keeper-approved order (traitor before the killing;
## "Five hundred years on" opening the iron line), so the captions do too.
LINES = [
    ("op_01", 0.05, 7.45), ("op_02", 8.14, 11.72), ("op_03", 12.42, 22.86),
    ("op_04", 23.54, 28.13), ("op_05", 28.81, 37.08), ("op_06", 37.75, 40.85),
    ("op_07", 41.57, 46.97), ("op_08", 47.71, 51.94), ("op_09", 52.67, 57.82),
    ("op_10", 58.52, 67.31), ("op_11", 68.02, 77.14), ("op_12", 77.85, 84.34),
    ("op_13", 85.21, 89.30), ("op_14", 90.21, 97.22), ("op_15", 98.04, 104.63),
    ("op_16", 105.16, 115.16), ("op_17", 115.87, 127.89), ("op_18", 128.59, 135.40),
    ("op_19", 141.65, 142.93), ("op_20", 143.63, 148.82), ("op_21", 157.12, 159.37),
]

## Each beat on the word it belongs to (source seconds), or None for the
## ones placed in film time below. The words are in the comments.
BEATS_SRC = [
    ("land_fill", 7.6),     # "Once, the whole of this land belonged to the faeries."
    ("court", 12.1),        # "The greatest of them, the High Fae"
    ("beasts", 23.3),       # "But not every faerie looked like a lord."
    ("eye_open", 27.2),     # "...the shapes of beasts."
    ("slaves", 28.7),       # "For thousands of years, we were their slaves."
    ("war", 37.6),          # "Until, at last, we rose against them."
    ("war_crack", 47.5),    # "Still the killing went on... until the ground was red."
    ("treaty", 52.4),       # "Six human queens signed a Treaty"
    ("seal", 56.9),         # "A promise."
    ("wall", 58.3),         # "The faeries kept the north"
    ("wash", 68.6),         # "The war was so terrible"
    ("ripple", 73.6),       # "...as warnings for our children."
    ("to_world", 83.0),     # "...that ash wood can kill them." (the veil closes on it)
    ("interior", 87.9),     # "...the youngest of three sisters." (the world loads under the pause; the exterior holds first)
    ("mother", 89.9),       # "When I was eight, my mother died."
    ("fall_house", 101.0),  # "My father was a merchant... we were rich."
    ("fall_ships", 106.9),  # "...three trading ships... All three sank"
    ("fall_men", 115.7),    # "The men he owed money took our house"
    ("cane", 123.2),        # "His men smashed my father's knee... a cane"
    ("foxglove", 127.95),   # "This winter is the worst yet."
    ("larder", 130.7),      # "We are starving."
    ("dawn", 135.6),        # (breath) ... "So I hunt."
    ("shoulder", 143.4),    # "They say some of them are getting through the Wall"
    ("wolf_eye", 157.8),    # "If I meet one, I'll kill it." (the eye opens under it)
]


def _spans():
    """[(src_in, src_out, film_in)] for every kept piece."""
    out, t = [], VOICE_AT
    for a, b, gap in CUTS:
        t += gap
        out.append((a, b, t))
        t += b - a
    return out


def voice_length() -> float:
    """The voice file's length: it starts at film time 0."""
    a, b, t = _spans()[-1]
    return t + (b - a) + TAIL


def film_time(src: float) -> float:
    """Where a moment of the source read lands in the film."""
    for a, b, t in _spans():
        if a <= src <= b:
            return round(t + src - a, 2)
    raise ValueError("%.2f s of the source read is cut from the film" % src)


def timeline():
    """(beats, lines): beats [(name, at)], lines {id: (at, hold)} in film time."""
    b = {name: film_time(s) for name, s in BEATS_SRC}
    b["black_open"] = 0.0
    # Through the black at the Wall: the scene changes, then the cottage
    # fades in for "My name is Feyre."
    b["change_scene"] = round(b["to_world"] + 2.0, 2)
    b["cottage_ext"] = round(b["change_scene"] + 1.8, 2)
    # After the last line: the wolf's eye, the title, the hand-over.
    b["title"] = round(b["wolf_eye"] + 4.0, 2)
    b["handover"] = round(b["title"] + 7.0, 2)
    lines = {}
    for i, (lid, s, e) in enumerate(LINES):
        at = film_time(s)
        end = film_time(e)
        # A caption stays up until just before the next one (it reads at its own pace).
        nxt = film_time(LINES[i + 1][1]) - 0.15 if i + 1 < len(LINES) else end + 1.4
        lines[lid] = (round(at, 2), round(max(end + 0.5, min(nxt, end + 1.2)) - at, 2))
    beats = sorted(b.items(), key=lambda kv: kv[1])
    return beats, lines


LENGTH_AFTER_HANDOVER = 2.0


def film_length() -> float:
    beats, _ = timeline()
    return round(dict(beats)["handover"] + LENGTH_AFTER_HANDOVER, 2)


def _decode(path: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def build() -> np.ndarray:
    src = _decode(SOURCE)
    f = int(FADE * SR)
    ramp = np.linspace(0.0, 1.0, f)
    # The file starts with the film, so its clock is the film's clock.
    parts = [np.zeros(int(round(VOICE_AT * SR)))]
    for a, b, gap in CUTS:
        parts.append(np.zeros(int(round(gap * SR))))
        x = src[int(round(a * SR)):int(round(b * SR))].copy()
        x[:f] *= ramp
        x[-f:] *= ramp[::-1]
        parts.append(x)
    parts.append(np.zeros(int(TAIL * SR)))
    x = np.concatenate(parts)
    # Speech at about -19 dBFS RMS (loud parts only), peaks under -1 dBFS.
    loud = x[np.abs(x) > 0.02]
    x *= 10 ** (-19 / 20) / max(np.sqrt(np.mean(loud ** 2)), 1e-9)
    peak = np.max(np.abs(x))
    if peak > 0.89:
        x *= 0.89 / peak
    return x


def write(x: np.ndarray) -> None:
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with tempfile.TemporaryDirectory() as tmp:
        raw = os.path.join(tmp, "v.raw")
        with open(raw, "wb") as fh:
            fh.write(pcm)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", raw,
                        "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", "-fflags", "+bitexact",
                        "-flags:a", "+bitexact", OUT], check=True)


if __name__ == "__main__":
    if not os.path.exists(SOURCE):
        sys.exit("The owner's read is not at %s" % SOURCE)
    v = build()
    write(v)
    print("%s  %.2f s  %d KB" % (os.path.relpath(OUT, ROOT), len(v) / SR, os.path.getsize(OUT) // 1024))
    beats, lines = timeline()
    for n, t in beats:
        print("  beat %-13s %7.2f" % (n, t))
    print("  length %.2f" % film_length())
