#!/usr/bin/env python3
"""Draws the OpenGame banner, assets/opengame/banner.png (1920x1080), in the style of the itch.io cover
(tools/make_cover.py): drawn at 480x270, the game's own screen size, from the Urizen tiles and DINOBYTE
in the Sweetie-16 colours, then scaled by 4. Run: python3 -I tools/make_banner.py"""
import os
import random
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sheet = Image.open(os.path.join(ROOT, 'tools/data/urizen_onebit_tileset__v2d0.png')).convert('RGB')
font = Image.open(os.path.join(ROOT, 'tools/data/dbyte_1x.png')).convert('RGBA')
BLACK, PURPLE, RED, ORANGE, YELLOW, LIME, GREEN, NAVY, CYAN, WHITE, LIGHT, MID, DARK = (
    (v >> 16, v >> 8 & 255, v & 255) for v in (
        0x1A1C2C, 0x5D275D, 0xB13E53, 0xEF7D57, 0xFFCD75, 0xA7F070, 0x38B764, 0x29366F, 0x73EFF7,
        0xF4F4F4, 0x94B0C2, 0x566C86, 0x333C57))
W, H, UP = 480, 270, 4
img = Image.new('RGB', (W, H), BLACK)


def put(x, y, color, s=1):
    img.paste(color, (x, y, x + s, y + s))


def tile(col, row, x, y, scale, color):
    for ty in range(12):
        for tx in range(12):
            if max(sheet.getpixel((13 * col + 1 + tx, 13 * row + 1 + ty))) > 0:
                put(x + tx * scale, y + ty * scale, color, scale)


def text(s, y, scale, color, shadow=None):
    x0 = (W - len(s) * 6 * scale) // 2
    for dx, c in ((scale // 2 + 1, shadow), (0, color)):
        if c is None:
            continue
        for i, ch in enumerate(s.encode('cp437')):
            for gy in range(8):
                for gx in range(6):
                    if font.getpixel((ch % 16 * 6 + gx, ch // 16 * 8 + gy))[3] > 0:
                        put(x0 + (i * 6 + gx) * scale + dx, y + gy * scale + dx, c, scale)


rng = random.Random(20261230)
for _ in range(150):
    put(rng.randrange(W), rng.randrange(H), rng.choice([DARK, DARK, MID, NAVY, LIGHT]), rng.choice([1, 1, 2]))

text("CLUSTER", 12, 6, CYAN, NAVY)
text("CONQUERORS", 64, 6, CYAN, NAVY)
text("of SPLORR!!", 118, 3, WHITE, DARK)

# Yer home at the left, a rival's star at the right, the moth at the Clubhouse's porch light between.
tile(78, 19, 24, 190, 4, GREEN)
for i in range(30):
    put(76 + i * 10, 214 - i // 4, GREEN, 2)
tile(59, 7, 110, 184, 3, GREEN)
tile(59, 7, 154, 190, 3, GREEN)
tile(64, 7, 198, 182, 3, LIME)
tile(28, 13, 40, 142, 2, PURPLE)
tile(79, 21, 262, 158, 2, YELLOW)
for col, row, dx, dy in ((40, 48, 0, 0), (41, 48, 1, 0), (40, 49, 0, 1), (41, 49, 1, 1)):
    tile(col, row, 292 + dx * 24, 146 + dy * 24, 2, LIGHT)
tile(79, 21, 378, 184, 4, YELLOW)
tile(68, 7, 430, 166, 3, RED)
tile(54, 7, 430, 208, 3, RED)
text("Everybody hates you.", 246, 2, LIGHT)

# An affine transform, not resize: this machine's Pillow 12.1.1 cannot enlarge with resize.
out = os.path.join(ROOT, 'assets/opengame/banner.png')
img.transform((W * UP, H * UP), Image.AFFINE, (1 / UP, 0, 0, 0, 1 / UP, 0), Image.NEAREST).save(out, optimize=True)
print("assets/opengame/banner.png", (W * UP, H * UP))
