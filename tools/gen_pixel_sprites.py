#!/usr/bin/env python3
"""Generate sci-fi pixel art sprites for the platformer."""
from PIL import Image, ImageDraw
import os

OUT_SPRITES = "assets/sprites"
OUT_TILES   = "assets/tilesets"
os.makedirs(OUT_SPRITES, exist_ok=True)
os.makedirs(OUT_TILES, exist_ok=True)

def save(img, path):
    img.save(path)
    print(f"  {path}")

def px(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)

def rect(img, x0, y0, x1, y1, c):
    for y in range(y0, y1+1):
        for x in range(x0, x1+1):
            px(img, x, y, c)

def outline(img, x0, y0, x1, y1, c):
    for x in range(x0, x1+1):
        px(img, x, y0, c); px(img, x, y1, c)
    for y in range(y0, y1+1):
        px(img, x0, y, c); px(img, x1, y, c)

# Palette
BLK  = (10, 10, 12, 255)
WHT  = (220, 230, 240, 255)
TRAN = (0, 0, 0, 0)

# ---------- TILE 32x32 ----------
def make_tile():
    img = Image.new("RGBA", (32, 32), TRAN)
    DARK  = (25, 40, 70, 255)
    MID   = (40, 65, 110, 255)
    LIGHT = (60, 95, 155, 255)
    RIVET = (80, 120, 180, 255)
    SHINE = (100, 150, 210, 255)
    rect(img, 0, 0, 31, 31, MID)
    # Panel border
    outline(img, 0, 0, 31, 31, DARK)
    outline(img, 1, 1, 30, 30, LIGHT)
    # Inner panel
    rect(img, 3, 3, 28, 28, DARK)
    rect(img, 4, 4, 27, 27, MID)
    # Horizontal scan lines
    for y in range(6, 26, 4):
        for x in range(5, 27):
            px(img, x, y, LIGHT)
    # Rivets
    for (rx, ry) in [(3,3),(28,3),(3,28),(28,28)]:
        px(img, rx, ry, RIVET)
        px(img, rx+1, ry, SHINE)
    return img

# ---------- PLAYER 16x32 ----------
def make_player():
    img = Image.new("RGBA", (16, 32), TRAN)
    SUIT  = (20, 160, 220, 255)
    DARK  = (10, 80, 120, 255)
    VISOR = (180, 240, 255, 255)
    VBACK = (80, 180, 230, 255)
    BOOT  = (30, 30, 50, 255)
    PACK  = (15, 60, 100, 255)
    # Legs
    rect(img, 3, 24, 6, 31, DARK)
    rect(img, 9, 24, 12, 31, DARK)
    rect(img, 3, 29, 6, 31, BOOT)
    rect(img, 9, 29, 12, 31, BOOT)
    # Body
    rect(img, 2, 14, 13, 24, SUIT)
    outline(img, 2, 14, 13, 24, DARK)
    # Backpack
    rect(img, 0, 16, 2, 22, PACK)
    # Arms
    rect(img, 0, 15, 2, 22, DARK)
    rect(img, 13, 15, 15, 22, DARK)
    # Gun arm right
    rect(img, 13, 19, 15, 20, (180, 180, 190, 255))
    # Head / helmet
    rect(img, 3, 4, 12, 13, SUIT)
    outline(img, 3, 4, 12, 13, DARK)
    # Visor
    rect(img, 4, 5, 11, 11, VBACK)
    rect(img, 5, 6, 10, 10, VISOR)
    # Highlight on visor
    for x in range(5, 9):
        px(img, x, 6, WHT)
    return img

# ---------- ROBOT 16x32 ----------
def make_robot():
    img = Image.new("RGBA", (16, 32), TRAN)
    BODY  = (180, 90, 20, 255)
    DARK  = (90, 40, 5, 255)
    EYE   = (255, 60, 40, 255)
    METAL = (140, 140, 150, 255)
    JOINT = (60, 60, 70, 255)
    TREAD = (50, 50, 60, 255)
    # Treads/feet
    rect(img, 1, 27, 14, 31, TREAD)
    outline(img, 1, 27, 14, 31, JOINT)
    for x in range(2, 14, 2):
        px(img, x, 29, METAL)
    # Body
    rect(img, 2, 14, 13, 27, BODY)
    outline(img, 2, 14, 13, 27, DARK)
    # Chest panel
    rect(img, 4, 16, 11, 24, DARK)
    for y in range(17, 24, 2):
        for x in range(5, 11):
            px(img, x, y, (120, 60, 10, 255))
    # Arms
    rect(img, 0, 15, 2, 25, METAL)
    rect(img, 13, 15, 15, 25, METAL)
    rect(img, 0, 22, 2, 25, JOINT)
    rect(img, 13, 22, 15, 25, JOINT)
    # Head
    rect(img, 2, 4, 13, 13, BODY)
    outline(img, 2, 4, 13, 13, DARK)
    # Eyes
    rect(img, 3, 7, 5, 9, EYE)
    rect(img, 10, 7, 12, 9, EYE)
    # Antenna
    px(img, 7, 1, METAL); px(img, 7, 2, METAL)
    px(img, 7, 3, EYE)
    return img

# ---------- TURRET 32x24 ----------
def make_turret():
    img = Image.new("RGBA", (32, 24), TRAN)
    BASE  = (100, 20, 20, 255)
    DARK  = (50, 5, 5, 255)
    METAL = (150, 150, 160, 255)
    DMETA = (80, 80, 90, 255)
    GLOW  = (255, 80, 0, 255)
    # Base platform
    rect(img, 0, 18, 31, 23, BASE)
    outline(img, 0, 18, 31, 23, DARK)
    for x in range(2, 30, 3):
        px(img, x, 20, (130, 30, 30, 255))
    # Turret body
    rect(img, 8, 10, 23, 18, BASE)
    outline(img, 8, 10, 23, 18, DARK)
    # Barrel
    rect(img, 23, 13, 31, 15, METAL)
    outline(img, 23, 13, 31, 15, DMETA)
    px(img, 31, 14, GLOW)
    # Eye/sensor
    rect(img, 12, 12, 19, 16, DARK)
    rect(img, 13, 13, 18, 15, GLOW)
    # Bolts
    for (bx, by) in [(9,11),(22,11),(9,17),(22,17)]:
        px(img, bx, by, DMETA)
    return img

# ---------- DRONE 24x16 ----------
def make_drone():
    img = Image.new("RGBA", (24, 16), TRAN)
    HULL  = (100, 30, 160, 255)
    DARK  = (50, 10, 80, 255)
    ROTOR = (160, 160, 180, 255)
    GLOW  = (200, 100, 255, 255)
    EYE   = (255, 50, 200, 255)
    # Rotors
    rect(img, 0, 1, 6, 2, ROTOR)
    rect(img, 17, 1, 23, 2, ROTOR)
    # Body
    rect(img, 5, 3, 18, 13, HULL)
    outline(img, 5, 3, 18, 13, DARK)
    # Glow stripe
    for x in range(6, 18):
        px(img, x, 6, GLOW)
    # Eye
    rect(img, 10, 8, 13, 11, DARK)
    rect(img, 11, 9, 12, 10, EYE)
    # Exhaust
    px(img, 7, 14, GLOW); px(img, 11, 15, GLOW); px(img, 16, 14, GLOW)
    return img

# ---------- BULLET 8x4 ----------
def make_bullet():
    img = Image.new("RGBA", (8, 4), TRAN)
    CORE = (255, 230, 50, 255)
    GLOW = (255, 150, 0, 255)
    TAIL = (255, 80, 0, 180)
    rect(img, 2, 1, 7, 2, CORE)
    px(img, 7, 1, WHT); px(img, 7, 2, WHT)
    px(img, 0, 1, TAIL); px(img, 0, 2, TAIL)
    px(img, 1, 0, GLOW); px(img, 1, 3, GLOW)
    return img

# ---------- HEALTH PACK 16x16 ----------
def make_health_pack():
    img = Image.new("RGBA", (16, 16), TRAN)
    BOX   = (20, 140, 60, 255)
    DARK  = (10, 70, 30, 255)
    CROSS = (200, 255, 200, 255)
    rect(img, 1, 1, 14, 14, BOX)
    outline(img, 1, 1, 14, 14, DARK)
    # Cross
    rect(img, 6, 3, 9, 12, CROSS)
    rect(img, 3, 6, 12, 9, CROSS)
    return img

# ---------- AMMO BOX 16x16 ----------
def make_ammo_box():
    img = Image.new("RGBA", (16, 16), TRAN)
    BOX   = (80, 80, 90, 255)
    DARK  = (40, 40, 50, 255)
    LIGHT = (130, 130, 140, 255)
    YELL  = (220, 200, 50, 255)
    rect(img, 1, 3, 14, 13, BOX)
    outline(img, 1, 3, 14, 13, DARK)
    rect(img, 2, 4, 13, 7, LIGHT)
    # Bullet icons
    for bx in [4, 7, 10]:
        rect(img, bx, 9, bx+1, 12, YELL)
        px(img, bx, 8, LIGHT)
    return img

# ---------- KEYCARD 12x16 ----------
def make_keycard():
    img = Image.new("RGBA", (12, 16), TRAN)
    GOLD  = (200, 160, 20, 255)
    DGOLD = (120, 90, 5, 255)
    CHIP  = (50, 180, 80, 255)
    LGOLD = (240, 210, 80, 255)
    rect(img, 1, 1, 10, 14, GOLD)
    outline(img, 1, 1, 10, 14, DGOLD)
    # Magnetic stripe
    rect(img, 2, 3, 9, 5, DGOLD)
    # Chip
    rect(img, 3, 7, 8, 11, CHIP)
    outline(img, 3, 7, 8, 11, DGOLD)
    # Highlight
    for x in range(2, 9): px(img, x, 2, LGOLD)
    return img

# ---------- TRAP LASER 32x8 ----------
def make_trap_laser():
    img = Image.new("RGBA", (32, 8), TRAN)
    EMT   = (160, 20, 20, 255)
    DEMT  = (80, 5, 5, 255)
    BEAM  = (255, 60, 60, 200)
    BCORE = (255, 200, 200, 255)
    # Emitters
    rect(img, 0, 0, 5, 7, EMT)
    outline(img, 0, 0, 5, 7, DEMT)
    rect(img, 26, 0, 31, 7, EMT)
    outline(img, 26, 0, 31, 7, DEMT)
    # Beam
    rect(img, 6, 2, 25, 5, BEAM)
    rect(img, 6, 3, 25, 4, BCORE)
    return img

# ---------- TRAP SPIKE 32x12 ----------
def make_trap_spike():
    img = Image.new("RGBA", (32, 12), TRAN)
    BASE  = (80, 40, 10, 255)
    SPIKE = (180, 160, 80, 255)
    DARK  = (40, 20, 5, 255)
    SHINE = (230, 220, 150, 255)
    # Base
    rect(img, 0, 8, 31, 11, BASE)
    outline(img, 0, 8, 31, 11, DARK)
    # Spikes (5 of them)
    for sx in [2, 8, 14, 20, 26]:
        for dy in range(8):
            w = max(1, 3 - dy // 3)
            for dx in range(-w+1, w):
                px(img, sx+dx, dy, SPIKE)
        px(img, sx, 0, SHINE)
    return img

print("Generating sci-fi pixel art sprites...")
save(make_tile(),        f"{OUT_TILES}/sci_fi_tiles.png")
save(make_player(),      f"{OUT_SPRITES}/player.png")
save(make_robot(),       f"{OUT_SPRITES}/robot.png")
save(make_turret(),      f"{OUT_SPRITES}/turret.png")
save(make_drone(),       f"{OUT_SPRITES}/drone.png")
save(make_bullet(),      f"{OUT_SPRITES}/bullet.png")
save(make_health_pack(), f"{OUT_SPRITES}/health_pack.png")
save(make_ammo_box(),    f"{OUT_SPRITES}/ammo_box.png")
save(make_keycard(),     f"{OUT_SPRITES}/keycard.png")
save(make_trap_laser(),  f"{OUT_SPRITES}/trap_laser.png")
save(make_trap_spike(),  f"{OUT_SPRITES}/trap_spike.png")
print("Done.")
