"""Draws the icons of the web version into web/, like assets/icon.png. Needs Pillow.
python3 tools/make_web_icons.py"""
from PIL import Image, ImageDraw

GREEN, GOLD = (22, 66, 40, 255), (222, 180, 90, 255)
ornament = Image.open("assets/art/ornaments.png").convert("RGBA").crop((864, 0, 1008, 144))


def icon(name, size, disc, full):
    """disc: diameter of the disc; full: background up to the corners, the system cuts it."""
    image = Image.new("RGBA", (1024, 1024), GREEN if full else (0, 0, 0, 0))
    edge = round((1 - disc) * 512)
    ImageDraw.Draw(image).ellipse((edge, edge, 1023 - edge, 1023 - edge), fill=GREEN, outline=GOLD, width=36)
    width = round(960 * disc)
    image.alpha_composite(ornament.resize((width, width), Image.LANCZOS), ((1024 - width) // 2, (1024 - width) // 2 - 16))
    image = image.resize((size, size), Image.LANCZOS)
    (image.convert("RGB") if full else image).save(f"web/{name}.png", optimize=True)


icon("icon-192", 192, 0.97, False)
icon("icon-512", 512, 0.97, False)
icon("icon-maskable", 512, 0.76, True)
icon("icon-apple", 180, 0.88, True)
