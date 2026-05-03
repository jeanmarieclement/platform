#!/usr/bin/env python3
"""Import Sci-Fi Incidentals sprites for pickups, drone, turret."""
from PIL import Image
import os, shutil

ROOT  = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE  = os.path.join(ROOT, "docs/sc/Sci-Fi Incidentals (Complete)/sprites")
OSPR  = os.path.join(ROOT, "assets/sprites")


def spr(name):
    """Return the main (non-layer) PNG for a sprite folder."""
    d = os.path.join(BASE, name)
    for f in os.listdir(d):
        if f.endswith(".png") and "layers" not in os.path.join(d, f):
            return os.path.join(d, f)
    raise FileNotFoundError(name)


def copy_resized(src_name, dst_file, size):
    img = Image.open(spr(src_name)).resize(size, Image.LANCZOS)
    dst = os.path.join(OSPR, dst_file)
    img.save(dst)
    print(f"  {dst_file}  {size}")


# ── pickups ──────────────────────────────────────────────────────────────────
copy_resized("spr_first_aid_01",   "health_pack.png",  (32, 32))
copy_resized("spr_crate_01_green", "ammo_box.png",     (32, 32))
copy_resized("spr_datapad_01",     "keycard.png",      (24, 32))

# ── enemies ──────────────────────────────────────────────────────────────────
copy_resized("spr_flying_saucer",  "drone.png",        (48, 32))
copy_resized("spr_blaster",        "turret.png",       (40, 32))

print("Done.")
