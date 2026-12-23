#!/usr/bin/env python3
"""Derives helper images from the artwork and prints the fairy light positions.

Needs: pillow, numpy, scipy.  Run from the repository root.
"""
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
from scipy import ndimage

ART = "assets/art/"
room = Image.open(ART + "room.jpg").convert("RGB")

# Blurred room: fills the window next to / above the actual picture.
small = room.resize((216, 288)).filter(ImageFilter.GaussianBlur(9))
small.save(ART + "room_blur.jpg", quality=88)

# Soft radial glow for lights, candles, fire and star.
n = 128
y, x = np.mgrid[0:n, 0:n]
d = np.hypot(x - n / 2 + .5, y - n / 2 + .5) / (n / 2)
a = np.clip(1 - d, 0, 1) ** 2.2
glow = np.dstack([np.full((n, n, 3), 255), (a * 255)]).astype("uint8")
Image.fromarray(glow, "RGBA").save(ART + "glow.png")

# App icon: first ornament on a dark green disc.
sheet = Image.open(ART + "ornaments.png")
orn = sheet.crop((864, 0, 1008, 144)).resize((240, 240), Image.LANCZOS)
icon = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
ImageDraw.Draw(icon).ellipse((16, 16, 1008, 1008), fill=(22, 66, 40, 255),
                             outline=(222, 180, 90, 255), width=36)
icon = icon.resize((256, 256), Image.LANCZOS)
icon.alpha_composite(orn, (8, 4))
icon.save("assets/icon.png")

# Bulbs: small, very bright, yellowish blobs inside the tree.
rgb = np.asarray(room).astype(int)
mask = (rgb[..., 0] > 240) & (rgb[..., 1] > 205) & (rgb[..., 2] > 90)
mask[:200] = False
mask[930:] = False
mask[:, :175] = False
mask[:, 690:] = False
lab, cnt = ndimage.label(ndimage.binary_dilation(mask, iterations=2))
pts = [(round(cx), round(cy)) for i, (cy, cx) in
       enumerate(ndimage.center_of_mass(mask, lab, range(1, cnt + 1)), 1)
       if (mask & (lab == i)).sum() >= 12]
print(len(pts), "bulbs")
print(", ".join(f"Vector2({px}, {py})" for px, py in pts))
