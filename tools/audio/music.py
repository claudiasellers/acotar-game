"""The soundtrack: recorded tracks by Kevin MacLeod (incompetech.com), CC BY 4.0.

    python3 tools/audio/music.py <dir of the source mp3s>   # re-encode audio/music/*.ogg
    python3 tools/audio/gen_act1_audio.py <x>                # rewrites the bank and CREDITS.md

The source mp3s are not committed (R15); fetch them from the track pages below
(the mp3 link on each page) into one folder, named as `src` says. Each file is
encoded to OGG Vorbis at the bitrate that keeps it under MAX_BYTES (R15 aims
for 5 MB). gen_act1_audio.py imports CUES, SPACE_MUSIC, DREAD_MUSIC and
credit_lines() from here, so the bank and the credits list every track.

Moods (R3): the human realm is bleak and cold (somber piano, a lone lute, cold
drones); the Spring Court, the manor and the fae village are pastel princess
beauty (harps, celesta, flutes, waltzes); the horror is genuinely frightening
(unnerving strings and drones), and rises with dread over any space music.
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "audio" / "music"
MAX_BYTES = int(4.6 * 1024 * 1024)
MAX_KBPS = 128
MIN_KBPS = 56
ARTIST = "Kevin MacLeod (incompetech.com)"
LICENCE = "CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)"
PAGE = "https://incompetech.com/music/royalty-free/index.html?isrc=%s"
# Flag the Spring Court's music waits for (lore/07-story/timeline-overview.md).
# Canon: the arrival is hushed, breeze and small birds, no music.
SPRING_MUSIC_AFTER = "first_dinner_eaten"

# file: (title, isrc, source mp3, what it scores)
TRACKS = {
    "cottage": ("Dreams Become Real", "USUAN1500027", "Dreams_Become_Real.mp3",
                "The cottage: somber piano, a family going hungry"),
    "hunting_forest": ("Ossuary 6 - Air", "USUAN1500048", "Ossuary_6_Air.mp3",
                       "The winter hunting forest: cold, bleak drones"),
    "workshop": ("Winter Reflections", "USUAN1100580", "Winter_Reflections.mp3",
                 "The workshop and woodlots: a quiet winter pad"),
    "village": ("Teller of the Tales", "USUAN1400020", "Teller_of_the_Tales.mp3",
                "The human village: a lone, somber lute"),
    "manor_estate": ("Canon in D for Two Harps", "USUAN2000015", "Canon_in_D_for_Two_Harps.mp3",
                     "The manor and its gardens: two concert harps"),
    "border_woods": ("Fairytale Waltz", "USUAN1100232", "Fairytale_Waltz.mp3",
                     "The Border Woods once she belongs: celesta, oboe, a faerie edge"),
    "blossom_vale": ("Morning", "USUAN2300003", "Morning.mp3",
                     "Blossom Vale: harp, flutes and guitar in the morning light"),
    "rosewild": ("Night Vigil", "USUAN1900047", "Night_Vigil.mp3",
                 "The Rosewild: choir and flute, beautiful with something waiting in it"),
    "solstice_meadow": ("Devonshire Waltz Allegretto", "USUAN2100017", "Devonshire_Waltz_Allegretto.mp3",
                        "Solstice Meadow and the solstice dance: a ballroom waltz"),
    "autumn_foothills": ("Ascending the Vale", "USUAN1600064", "Ascending_the_Vale.mp3",
                         "The Autumn Foothills: harp, choir and flute, mystical and calm"),
    "fae_village": ("Village Consort", "USUAN1700007", "Village_Consort.mp3",
                    "The fae village: recorders, gemshorn and drum"),
    "eastern_woods": ("Enchanted Valley", "USUAN1200093", "Enchanted_Valley.mp3",
                      "The Eastern Woods: celesta and flutes, playful and strange"),
    "western_fells": ("Healing", "USUAN1200048", "Healing.mp3",
                      "The Western Fells: a calm, mystical flute over strings"),
    "starlight_glen": ("Frost Waltz", "USUAN1100516", "Frost_Waltz.mp3",
                       "Starlight Glen at night: celesta and glockenspiel"),
    "hill_of_the_rite": ("Magic Forest", "USUAN1600044", "Magic_Forest.mp3",
                         "The Hill of the Rite: dark, mystical strings"),
    "suriel_glade": ("Gathering Darkness", "USUAN1100849", "Gathering_Darkness.mp3",
                     "The Suriel's glade: eerie, unnerving drones"),
    "blighted_reaches": ("Lightless Dawn", "USUAN1100655", "Lightless_Dawn.mp3",
                         "The Blighted Reaches: the blight, somber and unnerving"),
    "horror": ("Unseen Horrors", "USUAN1400043", "Unseen_Horrors.mp3",
               "The horror layer: rises with dread over any space (wolves, the beast, naga, the Bogge, the Attor)"),
}
FILES = {"music/" + k for k in TRACKS}

# cue id: (files, volume_db, pitch_jitter, loop, music, max_distance), as in gen_act1_audio.CUES.
# The story's solstice dance plays music_spring_estate by name (story/act6/solstice_night.gd).
_CUE_FILE = {"music_" + k: k for k in TRACKS if k not in ("solstice_meadow", "horror")}
_CUE_FILE["music_spring_estate"] = "solstice_meadow"
_CUE_FILE["music_dread"] = "horror"
CUES = {cid: (["music/" + f], -8 if f == "horror" else -9, 0, True, True, 0) for cid, f in _CUE_FILE.items()}
DREAD_MUSIC = "music_dread"

SPACE_MUSIC = {
    "cottage": "music_cottage", "cottage_interior": "music_cottage",
    "hunting_forest": "music_hunting_forest", "workshop": "music_workshop",
    "village": "music_village",
    "manor_estate": "music_manor_estate", "border_woods": "music_border_woods",
    "blossom_vale": "music_blossom_vale", "rosewild": "music_rosewild",
    "solstice_meadow": "music_spring_estate", "autumn_foothills": "music_autumn_foothills",
    "fae_village": "music_fae_village", "eastern_woods": "music_eastern_woods",
    "western_fells": "music_western_fells", "starlight_glen": "music_starlight_glen",
    "hill_of_the_rite": "music_hill_of_the_rite", "suriel_glade": "music_suriel_glade",
    "blighted_reaches": "music_blighted_reaches",
}


def credit_lines():
    lines = ["## Soundtrack", "",
             "Recorded music by %s, licensed under %s. Encoded to OGG by `tools/audio/music.py`." % (ARTIST, LICENCE),
             "", "| File | Title | Artist | Source | Licence | Scores |", "|---|---|---|---|---|---|"]
    for f, (title, isrc, _src, what) in sorted(TRACKS.items()):
        lines.append("| audio/music/%s.ogg | \"%s\" | %s | %s | CC BY 4.0 | %s |" % (f, title, ARTIST, PAGE % isrc, what))
    return lines


def _seconds(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
                         check=True, capture_output=True, text=True).stdout
    return float(out.strip())


def encode(src_dir):
    OUT.mkdir(parents=True, exist_ok=True)
    for f, (title, _isrc, src, _what) in sorted(TRACKS.items()):
        path = Path(src_dir) / src
        kbps = int(min(MAX_KBPS, max(MIN_KBPS, MAX_BYTES * 8 / 1000 / _seconds(path) * 0.94)))
        dest = OUT / (f + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-map_metadata", "-1", "-vn",
                        "-ar", "44100", "-ac", "2", "-c:a", "libvorbis", "-b:a", "%dk" % kbps,
                        "-metadata", "title=%s" % title, "-metadata", "artist=%s" % ARTIST,
                        "-metadata", "license=%s" % LICENCE, str(dest)], check=True)
        size = dest.stat().st_size
        assert size < MAX_BYTES * 1.08, "%s is %d bytes" % (dest, size)
        print("%-22s %4d kbps %5d KB  %s" % (f, kbps, size // 1024, title))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    encode(sys.argv[1])
