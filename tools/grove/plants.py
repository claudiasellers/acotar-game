"""The species sheets and the plants built from them (tools/grove/grove.py).

A sheet says what the species is: how it branches, its bark, its leaf, its
colours. A form says what its site made of it (grown in the open, at a wood's
edge, in a forest). A plant is a species in a form, from a seed.

Run:  <bpy python> tools/grove/plants.py [--only oak_open_a,bluebell_a] [--out dir]
"""

import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import grove as G  # noqa: E402

hexc = G.hexc

# The world's greens (the glen's turf reads about 5FBA5C in daylight): every
# plant's foot is near the ground's own colour, so it grows out of it.
TURF = (0.30, 0.60, 0.31)
MOSS = (0.44, 0.68, 0.42)
BARK = hexc("8E6A6E")           # the world's rose-taupe bark

OAK = {
    "height": 15.0, "trunk": 0.046, "kink": 22.0,
    "bark": {"trunk": G.shade(BARK, 0.86), "twig": (0.64, 0.52, 0.52), "furrow": 7.0, "contrast": 0.22,
             "moss": 0.85, "moss_height": 0.45, "moss_col": MOSS},
    "leaf": {"shape": "oak", "size": 0.62, "area": 0.36, "cover": 0.3, "cluster": 0.112, "squash": 0.72, "droop": 0.5, "cup": 0.16,
             "deep": (0.20, 0.46, 0.34), "mid": (0.40, 0.70, 0.44), "light": (0.68, 0.89, 0.56), "new": (0.86, 0.95, 0.64),
             "young": 0.3, "heart": 0.86},
    "forms": {
        # grown alone on open ground: wider than tall, boughs low and level
        "open": {"spread": 1.25, "leader": 0.52, "clear": 0.2, "boughs": 6, "hubs": 3, "rise": (8.0, 48.0), "sag": 12.0, "lift": 30.0,
                 "bough": 0.6, "low_reach": 0.82, "high_reach": 0.62, "roots": 6, "root_reach": 1.25, "lean": 0.02,
                 "crown_limbs": 4, "crown_rise": 54.0, "wood_tris": 4600},
    },
}

BIRCH = {
    "height": 13.0, "trunk": 0.017, "kink": 9.0,
    "bark": {"trunk": (0.93, 0.92, 0.89), "twig": (0.46, 0.36, 0.38), "furrow": 2.0, "contrast": 0.05,
             "band": (0.27, 0.22, 0.24), "moss": 0.3, "moss_height": 0.12, "moss_col": MOSS},
    "leaf": {"shape": "birch", "size": 0.3, "area": 0.4, "cover": 0.34, "cluster": 0.062, "squash": 1.35, "droop": 0.9, "cup": 0.12,
             "deep": (0.28, 0.56, 0.38), "mid": (0.50, 0.79, 0.50), "light": (0.78, 0.94, 0.62), "new": (0.90, 0.96, 0.68),
             "young": 0.2, "heart": 0.8},
    "forms": {
        # at a wood's edge: a straight white stem, a narrow airy crown, twigs that hang
        "edge": {"spread": 0.42, "leader": 0.84, "clear": 0.42, "boughs": 8, "hubs": 5, "rise": (34.0, 58.0), "sag": 4.0, "lift": -34.0,
                 "bough": 0.3, "low_reach": 0.95, "high_reach": 0.6, "roots": 4, "root_reach": 0.9, "lean": 0.045,
                 "crown_limbs": 3, "crown_rise": 66.0, "wood_tris": 2600},
    },
}

GRASS_GLADE = {"blades": 18, "radius": 0.17, "height": 0.2, "lean": 42.0, "width": 0.022,
               "foot": TURF, "blade": (0.33, 0.65, 0.32), "tip": (0.54, 0.81, 0.42)}
GRASS_TALL = {"blades": 14, "radius": 0.14, "height": 0.62, "lean": 30.0, "width": 0.02,
              "foot": TURF, "blade": (0.40, 0.70, 0.38), "tip": (0.74, 0.88, 0.52)}
# the sward: what covers the floor between everything else, broad soft blades in a wide low tuft
GRASS_SWARD = {"blades": 44, "radius": 0.46, "height": 0.25, "lean": 46.0, "width": 0.036,
               "foot": TURF, "blade": (0.31, 0.63, 0.31), "tip": (0.52, 0.80, 0.40)}
# the sward from further off (CourtSward draws it past its near cells): a third of the blades, broader
GRASS_SWARD_FAR = dict(GRASS_SWARD, blades=15, width=0.085)
BLUEBELL = {"height": 0.42, "bell": 0.05, "leaf_deep": (0.22, 0.50, 0.36), "leaf": (0.38, 0.68, 0.44), "stem": (0.42, 0.44, 0.62),
            "bell_deep": (0.33, 0.35, 0.80), "bell_light": (0.64, 0.68, 0.97)}
BLUEBELL_WHITE = dict(BLUEBELL, stem=(0.50, 0.66, 0.52), bell_deep=(0.86, 0.88, 0.95), bell_light=(0.98, 0.98, 1.0))
SNOWDROP = {"height": 0.24, "petal": 0.055, "stems": 3, "leaf_deep": (0.26, 0.52, 0.42), "leaf": (0.46, 0.72, 0.56),
            "white": (0.95, 0.96, 0.93), "white_tip": (1.0, 1.0, 0.98), "green_mark": (0.45, 0.74, 0.42)}
CROCUS = {"height": 0.2, "petal": 0.085, "stems": 3, "leaf_deep": (0.24, 0.50, 0.36), "leaf": (0.44, 0.70, 0.46),
          "white": (0.93, 0.92, 0.96), "gold": (0.98, 0.72, 0.22),
          "colours": [(hexc("5B3FA8"), hexc("8F6FD8"), hexc("CDB8F2")), (hexc("5B3FA8"), hexc("8F6FD8"), hexc("CDB8F2")),
                      (hexc("E0A020"), hexc("F6C83C"), hexc("FCE48A")), (hexc("D4CCE8"), hexc("F4F1FA"), hexc("FFFFFF"))]}
# kingcups (marsh marigold): the Golden Ford's, the only gold in the glen
KINGCUP = {"height": 0.24, "petal": 0.085, "leaf_size": 0.17, "stems": 4, "leaves": 10, "leaf_deep": (0.18, 0.46, 0.30),
           "leaf": (0.36, 0.66, 0.36), "stem": (0.52, 0.72, 0.36), "gold_deep": (0.96, 0.68, 0.10), "gold": (1.0, 0.84, 0.18),
           "gold_light": (1.0, 0.92, 0.40), "heart": (0.88, 0.58, 0.08)}
# fallen petals: white under the brae's thorn gate, pink under the Blossom Knoll's cherry
PETALS_WHITE = {"petals": 34, "radius": 0.75, "petal": 0.055, "colours": [(0.97, 0.95, 0.94), (0.99, 0.97, 0.96), (0.96, 0.90, 0.92)],
                "tip": (1.0, 1.0, 1.0)}
PETALS_PINK = dict(PETALS_WHITE, colours=[(0.97, 0.72, 0.82), (0.99, 0.82, 0.89), (0.94, 0.62, 0.76)], tip=(1.0, 0.93, 0.96))
# wood anemones: the Oak Glade's floor of white stars
ANEMONE = {"height": 0.13, "petal": 0.075, "leaf_size": 0.12, "stems": 3, "leaf_deep": (0.16, 0.42, 0.28), "leaf": (0.32, 0.62, 0.36),
           "stem": (0.52, 0.56, 0.44), "white_deep": (0.90, 0.90, 0.94), "white": (1.0, 1.0, 0.98), "gold": (0.96, 0.80, 0.24)}
# Blossom Vale's floor (owner, 2026-12-06: "a pastel pink and pastel blue theme", "secret groves of color
# ground cover"): the blue is kept low, the pink is overhead and in the cushions and spires beside the ways.
PETALS_LILAC = dict(PETALS_WHITE, colours=[(0.80, 0.72, 0.95), (0.90, 0.85, 0.99), (0.70, 0.62, 0.90)], tip=(0.97, 0.95, 1.0))
PETALS_BLUSH = dict(PETALS_WHITE, colours=[(0.99, 0.84, 0.88), (1.0, 0.91, 0.93), (0.97, 0.76, 0.83)], tip=(1.0, 0.97, 0.97))
PETALS_ROSE = dict(PETALS_WHITE, colours=[(0.90, 0.48, 0.66), (0.96, 0.64, 0.78), (0.80, 0.36, 0.56)], tip=(0.99, 0.82, 0.89))
# skybells: the vale's floor flower, the blue under the pink (the glen's bluebell in powder blue: the glen
# keeps the violet one). Gathered at the trunks' feet in shade, a wash in the east.
SKYBELL = dict(BLUEBELL, stem=(0.40, 0.56, 0.60), bell_deep=(0.34, 0.52, 0.90), bell_light=(0.72, 0.86, 1.0))
# forget-me-nots: the Spring Pool's thread flower, and nowhere else (a line of them is a way to the pool);
# an odd pink one among them (they open pink)
FORGETMENOT = {"height": 0.25, "leaf_size": 0.085, "leaves": 5, "stems": 3, "flowers": 5, "spray": 0.05, "flower": 0.024,
               "leaf_deep": (0.16, 0.42, 0.32), "leaf": (0.32, 0.62, 0.42), "deep": (0.33, 0.52, 0.92), "light": (0.66, 0.82, 1.0),
               "eye": (1.0, 0.96, 0.72), "odd": 0.07, "odd_col": (0.98, 0.72, 0.86)}
# pink daisies: the cushions at a way's edge (the wood anemone's build, taller, in the vale's pinks)
DAISY_PINK = dict(ANEMONE, height=0.2, petal=0.07, leaf_size=0.1, stems=4, white_deep=(0.93, 0.50, 0.68), white=(1.0, 0.82, 0.89),
                  gold=(0.99, 0.84, 0.36), stem=(0.46, 0.60, 0.42))
# the borders' candles: lupin-pink and larkspur-blue spires
SPIRE_PINK = {"height": 0.95, "leaf_size": 0.22, "leaves": 6, "rows": 13, "floret": 0.06, "leaf_deep": (0.16, 0.42, 0.30),
              "leaf": (0.34, 0.64, 0.40), "stem": (0.50, 0.58, 0.44), "deep": (0.86, 0.42, 0.62), "light": (1.0, 0.76, 0.85),
              "tip": (1.0, 0.93, 0.95)}
SPIRE_BLUE = dict(SPIRE_PINK, height=1.1, deep=(0.38, 0.50, 0.88), light=(0.70, 0.84, 1.0), tip=(0.92, 0.96, 1.0))
# the Spring Pool's boulders (the owner's rock-pool picture): grey stone with a lilac shade, moss over the top
BOULDER = {"radius": 0.62, "squash": 0.72, "level": 4, "cuts": 6, "stone_deep": (0.52, 0.51, 0.58), "stone": (0.70, 0.69, 0.72),
           "stone_light": (0.88, 0.86, 0.84), "foot": (0.34, 0.36, 0.43), "moss_deep": (0.30, 0.50, 0.28), "moss": (0.54, 0.72, 0.36),
           "moss_from": 0.52, "moss_cover": 0.92, "lichen": (0.86, 0.87, 0.74)}
# and the bare ones that stand in the water: no moss, wet-dark
BOULDER_WET = dict(BOULDER, moss_cover=0.25, stone=(0.62, 0.62, 0.67), stone_light=(0.80, 0.80, 0.80), squash=0.6, level=3)
# the mill pond's lilies: pads on the water, pink cups among them
LILY = {"pads": 6, "spread": 0.75, "pad": 0.34, "pad_deep": (0.14, 0.38, 0.30), "pad_light": (0.36, 0.60, 0.40), "flowers": 1, "flower": 0.15,
        "petal": (1.0, 0.86, 0.91), "petal_mid": (0.98, 0.70, 0.82), "petal_heart": (0.90, 0.50, 0.68), "gold": (0.99, 0.84, 0.36)}
# the Bee Meadow's flowers (docs/lanes/court-planting-by-place.md, Blossom Vale, 9: "a pastel wildflower
# meadow, pink and blue and white"): tall daisies that stand in the grass, and every patch a mix with
# one colour leading, so a drift of pink has blue and white through it and no patch is one stamp
# (they stand over the sward, which is knee-high: at 0.3 m the meadow was grass with specks in it)
# (and a stem has one leaf, not a collar of three: in the grass a collar is triangles nobody sees,
# and a meadow is three thousand patches)
# (and on the Mac the first meadow was pink lines on black wires: flat stars seen edge-on from a
# standing eye, on hair stalks that shaded to nothing. So the heads nod and cup, 0.19 m across with
# a heart you can see, and the stalk is a green one)
MEADOW_PINK = dict(DAISY_PINK, height=0.56, petal=0.095, stems=2, collar=1, nod=(0.25, 0.8), cup=(0.55, 0.95), stalk=0.0065,
                   leaf_deep=(0.30, 0.56, 0.34), stem=(0.52, 0.74, 0.46))
MEADOW_BLUE = dict(MEADOW_PINK, height=0.62, white_deep=(0.42, 0.56, 0.92), white=(0.74, 0.86, 1.0), gold=(0.98, 0.95, 0.80))
MEADOW_WHITE = dict(MEADOW_PINK, height=0.68, white_deep=(0.86, 0.86, 0.82), white=(1.0, 1.0, 0.97), gold=(0.99, 0.82, 0.30))


def meadow_sheet(first, share):
    """A meadow patch's sheet: `first` leads (0 pink, 1 blue, 2 white) with `share` of the plants."""
    kinds = [MEADOW_PINK, MEADOW_BLUE, MEADOW_WHITE]
    weights = [(1.0 - share) / 2.0] * 3
    weights[first] = share
    return dict(kinds[first], mix=kinds, weights=weights)


FERN = {"fronds": 9, "height": 0.75, "deep": (0.18, 0.44, 0.33), "mid": (0.34, 0.64, 0.42), "light": (0.60, 0.83, 0.50)}
# a shuttlecock fern, for wet shade (Blossom Vale's Mill Fall and its stream): the fronds go up and
# arch out at waist height, where the low fern lies in the grass like a rosette
FERN_TALL = dict(FERN, fronds=11, height=1.3, rise=(72, 84), droop=(7, 11.5),
                 deep=(0.10, 0.38, 0.22), mid=(0.20, 0.56, 0.30), light=(0.44, 0.74, 0.38))

# plant -> (kind, sheet, form or None). The trees here are studies, built only
# by name; the glade's floor is what the court uses today.
PLANTS = {
    "grass_glade_a": ("grass", GRASS_GLADE, None),
    "grass_glade_b": ("grass", GRASS_GLADE, None),
    "grass_glade_c": ("grass", GRASS_GLADE, None),
    "grass_tall_a": ("grass", GRASS_TALL, None),
    "grass_tall_b": ("grass", GRASS_TALL, None),
    "grass_sward_a": ("grass", GRASS_SWARD, None),
    "grass_sward_b": ("grass", GRASS_SWARD, None),
    "grass_sward_c": ("grass", GRASS_SWARD, None),
    "grass_sward_far_a": ("grass", GRASS_SWARD_FAR, None),
    "grass_sward_far_b": ("grass", GRASS_SWARD_FAR, None),
    "grass_sward_far_c": ("grass", GRASS_SWARD_FAR, None),
    # the glen's three flowers (book ch 18), as the patches a drift is laid from: (kind, sheet, plants, radius m)
    "bluebell_patch_a": ("patch", BLUEBELL, ("bluebell", 9, 0.42)),
    "bluebell_patch_b": ("patch", BLUEBELL, ("bluebell", 9, 0.42)),
    "bluebell_patch_c": ("patch", BLUEBELL, ("bluebell", 6, 0.34)),
    # the odd white one among the blue
    "bluebell_white": ("patch", BLUEBELL_WHITE, ("bluebell", 3, 0.16)),
    "snowdrop_patch_a": ("patch", SNOWDROP, ("snowdrop", 6, 0.3)),
    "snowdrop_patch_b": ("patch", SNOWDROP, ("snowdrop", 4, 0.24)),
    "crocus_patch_a": ("patch", CROCUS, ("crocus", 6, 0.34)),
    "crocus_patch_b": ("patch", CROCUS, ("crocus", 6, 0.34)),
    "crocus_patch_c": ("patch", CROCUS, ("crocus", 4, 0.26)),
    "kingcup_patch_a": ("patch", KINGCUP, ("kingcup", 6, 0.3)),
    "kingcup_patch_b": ("patch", KINGCUP, ("kingcup", 3, 0.17)),
    "petals_white": ("litter", PETALS_WHITE, None),
    "petals_pink": ("litter", PETALS_PINK, None),
    "anemone_patch_a": ("patch", ANEMONE, ("anemone", 8, 0.42)),
    "petals_lilac": ("litter", PETALS_LILAC, None),
    "petals_blush": ("litter", PETALS_BLUSH, None),
    "petals_rose": ("litter", PETALS_ROSE, None),
    # (every vale flower in several patches: a full one, a small one, a wide drift's worth and a
    # thin scatter, so a swathe has a heart and a ragged edge and no two metres of it are one stamp)
    "skybell_patch_a": ("patch", SKYBELL, ("bluebell", 9, 0.42)),
    "skybell_patch_c": ("patch", SKYBELL, ("bluebell", 6, 0.34)),
    "skybell_patch_d": ("patch", SKYBELL, ("bluebell", 15, 0.74)),
    "skybell_patch_e": ("patch", SKYBELL, ("bluebell", 4, 0.55)),
    "forgetmenot_patch_a": ("patch", FORGETMENOT, ("forgetmenot", 9, 0.46)),
    "forgetmenot_patch_b": ("patch", FORGETMENOT, ("forgetmenot", 6, 0.3)),
    "forgetmenot_patch_c": ("patch", FORGETMENOT, ("forgetmenot", 15, 0.8)),
    "daisy_pink_patch_a": ("patch", DAISY_PINK, ("anemone", 7, 0.36)),
    "daisy_pink_patch_b": ("patch", DAISY_PINK, ("anemone", 13, 0.64)),
    "daisy_pink_patch_c": ("patch", DAISY_PINK, ("anemone", 3, 0.22)),
    "spire_pink_patch_a": ("patch", SPIRE_PINK, ("spire", 5, 0.34)),
    "spire_pink_patch_b": ("patch", SPIRE_PINK, ("spire", 9, 0.62)),
    "spire_pink_patch_c": ("patch", SPIRE_PINK, ("spire", 2, 0.16)),
    "spire_blue_patch_a": ("patch", SPIRE_BLUE, ("spire", 5, 0.34)),
    "spire_blue_patch_b": ("patch", SPIRE_BLUE, ("spire", 9, 0.62)),
    "spire_blue_patch_c": ("patch", SPIRE_BLUE, ("spire", 2, 0.16)),
    "meadow_pink_patch_a": ("patch", meadow_sheet(0, 0.7), ("meadow", 12, 0.8)),
    "meadow_blue_patch_a": ("patch", meadow_sheet(1, 0.7), ("meadow", 12, 0.8)),
    "meadow_white_patch_a": ("patch", meadow_sheet(2, 0.7), ("meadow", 12, 0.8)),
    "meadow_mix_patch_b": ("patch", meadow_sheet(0, 0.34), ("meadow", 6, 0.62)),
    "lily_a": ("lily", LILY, None),
    "lily_b": ("lily", dict(LILY, pads=4, flowers=0, spread=0.55), None),
    "boulder_a": ("boulder", BOULDER, None),
    "boulder_b": ("boulder", BOULDER, None),
    "boulder_c": ("boulder", BOULDER, None),
    "boulder_wet_a": ("boulder", BOULDER_WET, None),
    "boulder_wet_b": ("boulder", BOULDER_WET, None),
    "fern_a": ("fern", FERN, None),
    "fern_b": ("fern", FERN, None),
    "fern_c": ("fern", FERN, None),
    "fern_tall_a": ("fern", FERN_TALL, None),
    "fern_tall_b": ("fern", FERN_TALL, None),
}
STUDIES = {
    "oak_open_a": ("tree", OAK, "open"),
    "birch_edge_a": ("tree", BIRCH, "edge"),
    "bluebell_a": ("bluebell", BLUEBELL, None),
    "snowdrop_a": ("snowdrop", SNOWDROP, None),
    "crocus_a": ("crocus", CROCUS, None),
}
# what a patch's far cushion is topped with, and how high it stands: kind -> (colours, height)
FAR = {
    "bluebell": lambda sh: ([G.mix(sh["leaf"], sh["bell_deep"], 0.6), G.mix(sh["bell_deep"], sh["bell_light"], 0.5),
                             G.mix(sh["bell_deep"], sh["bell_light"], 0.7), G.mix(sh["leaf"], sh["bell_light"], 0.45)], sh["height"] * 0.6),
    "snowdrop": lambda sh: ([sh["white"], G.mix(sh["leaf"], sh["white"], 0.6), G.mix(sh["leaf"], sh["white"], 0.4)], sh["height"] * 0.8),
    "crocus": lambda sh: ([G.mix(sh["leaf"], c[1], 0.75) for c in sh["colours"]] + [sh["leaf"]], sh["height"] * 0.7),
    "anemone": lambda sh: ([sh["white"], sh["white_deep"], G.mix(sh["leaf"], sh["white"], 0.6), G.mix(sh["leaf"], sh["white"], 0.4)],
                           sh["height"] * 0.9),
    "kingcup": lambda sh: ([sh["gold"], G.mix(sh["leaf"], sh["gold"], 0.7), G.mix(sh["leaf"], sh["gold_light"], 0.55), sh["leaf"]],
                           sh["height"] * 0.75),
}
FAR["forgetmenot"] = lambda sh: ([sh["deep"], sh["light"], G.mix(sh["leaf"], sh["light"], 0.6), G.mix(sh["leaf"], sh["deep"], 0.55)],
                                 sh["height"] * 0.9)
FAR["spire"] = lambda sh: ([sh["light"], G.mix(sh["deep"], sh["light"], 0.5), G.mix(sh["leaf"], sh["light"], 0.5), sh["leaf"]], sh["height"] * 0.7)
FAR["meadow"] = lambda sh: ([sh["white"], G.mix(sh["white_deep"], sh["white"], 0.5), G.mix(sh["leaf"], sh["white"], 0.5), sh["leaf"]], sh["height"] * 0.85)
SMALL = {"lily": G.lily, "meadow": lambda sheet, rng: G.anemone(rng.choices(sheet["mix"], weights=sheet["weights"])[0], rng), "boulder": G.boulder, "forgetmenot": G.forgetmenot, "spire": G.spire, "grass": G.grass, "bluebell": G.bluebell, "snowdrop": G.snowdrop, "crocus": G.crocus, "kingcup": G.kingcup, "anemone": G.anemone, "litter": G.litter, "fern": G.fern}


def build(name, out_dir):
    kind, sheet, form = (PLANTS.get(name) or STUDIES[name])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rng = random.Random(sum(ord(c) * (i + 1) for i, c in enumerate(name)))
    if kind == "tree":
        (verts, faces), soft, facts = G.tree(sheet, form, rng)
        objs = [G.wood_object(verts, faces), G.soft_object(soft)]
        note = "wood %5d  soft %6d  %.1f m tall, %.1f m across, trunk %.2f m, %d clusters" % (
            len(faces), soft.tris(), facts["height"], facts["spread"] * 2.0, facts["trunk"] * 2.0, facts["clusters"])
    elif kind == "patch":
        of, count, radius = form
        soft = G.patch(SMALL[of], sheet, rng, count, radius)
        objs = [G.soft_object(soft)]
        note = "soft %6d" % soft.tris()
        size = G.export(name, objs, out_dir)
        print("%-16s %s  %5.0f KB" % (name, note, size / 1024.0))
        # and the same patch from far off
        bpy.ops.wm.read_factory_settings(use_empty=True)
        tops, height = FAR[of](sheet)
        far = G.far_patch(tops, G.mix(sheet["leaf_deep"], sheet["leaf"], 0.5), height, radius, rng)
        size = G.export(name + "_far", [G.soft_object(far)], out_dir)
        print("%-16s soft %6d  %5.0f KB" % (name + "_far", far.tris(), size / 1024.0))
        # and from the middle distance: fewer plants, each a third bigger, over the same ground
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mid = G.patch(SMALL[of], sheet, rng, max(2, round(count / 2.4)), radius, size=(1.2, 1.5))
        name, objs, note = name + "_mid", [G.soft_object(mid)], "soft %6d" % mid.tris()
    else:
        soft = SMALL[kind](sheet, rng)
        objs = [G.soft_object(soft)]
        note = "soft %6d" % soft.tris()
    size = G.export(name, objs, out_dir)
    print("%-16s %s  %5.0f KB" % (name, note, size / 1024.0))


def main():
    out_dir = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else G.OUT
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else list(PLANTS)
    for name in only:
        build(name, out_dir)


if __name__ == "__main__":
    main()
