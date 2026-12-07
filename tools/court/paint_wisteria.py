"""The wisteria's frond picture (CourtGreatTrees "wisteria"; tools/blender/estate_tree.py's
curtain tiles it down every strand): two racemes side by side, each a tile high, florets
opening pale at the top and closing to dark buds at the tip. A painted value: the tree
shader bands it shadow -> mid -> light in the species' colours.
    python3 tools/court/paint_wisteria.py
"""
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "../../world/spring_court/wider/assets/trees/great/frond_wisteria.png")
SIZE = 512


def main():
    rng = random.Random(7)
    big = SIZE * 2
    val = Image.new("L", (big, big), 0)
    alpha = Image.new("L", (big, big), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    for col in range(2):
        cx = big * (0.25 + 0.5 * col)
        half = big * 0.25
        # the stalk, so a tile joins the one above it
        da.line([(cx, 0), (cx, big)], fill=255, width=6)
        dv.line([(cx, 0), (cx, big)], fill=70, width=6)
        florets = []
        for i in range(300):
            t = rng.random() ** 0.8                      # 0 the raceme's shoulder, 1 its tip
            width = half * 0.86 * (1.0 - t) ** 0.7 * (0.35 + 0.65 * min(1.0, t * 9.0))
            x = cx + rng.uniform(-1, 1) * width
            y = big * (0.03 + 0.95 * t)
            r = big * rng.uniform(0.022, 0.036) * (1.0 - 0.5 * t)
            lum = 0.95 - 0.62 * t + rng.uniform(-0.12, 0.1)
            florets.append((y, x, r, lum))
        for y, x, r, lum in sorted(florets):
            box = [x - r, y - r * 1.15, x + r, y + r * 1.15]
            da.ellipse(box, fill=255)
            dv.ellipse(box, fill=int(255 * max(0.16, lum)))
            # the keel: a floret's lower half is deeper
            dv.pieslice(box, 20, 160, fill=int(255 * max(0.1, lum - 0.26)))
    val = val.filter(ImageFilter.GaussianBlur(1.2)).resize((SIZE, SIZE), Image.LANCZOS)
    alpha = alpha.resize((SIZE, SIZE), Image.LANCZOS)
    Image.merge("RGBA", (val, val, val, alpha)).save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
