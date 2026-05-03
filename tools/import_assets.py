#!/usr/bin/env python3
"""Import external assets: robot sprites + sci-fi tile."""
from PIL import Image
import os, zipfile, shutil, textwrap

ROOT       = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIP_ROBOT  = os.path.join(ROOT, "docs/sc/robotfree.zip")
ZIP_SCIFI  = os.path.join(ROOT, "docs/sc/freescifiplatform.zip")
OUT_SPR    = os.path.join(ROOT, "assets/sprites")
OUT_TILES  = os.path.join(ROOT, "assets/tilesets")
FRAME_SIZE = 64   # px per frame

# ─── extract zips ────────────────────────────────────────────────────────────
import tempfile
TMP = tempfile.mkdtemp()

with zipfile.ZipFile(ZIP_ROBOT) as z:
    z.extractall(os.path.join(TMP, "robot"))
with zipfile.ZipFile(ZIP_SCIFI) as z:
    z.extractall(os.path.join(TMP, "scifi"))

ROBOT_PNG = os.path.join(TMP, "robot", "png")
SCIFI_PNG = os.path.join(TMP, "scifi", "png")

# ─── build spritesheets ───────────────────────────────────────────────────────
ANIMS = {
    "player_idle": ("Idle", 10),
    "player_run":  ("Run",  8),
    "player_jump": ("Jump", 10),
}

sheets = {}
for sheet_name, (prefix, count) in ANIMS.items():
    sheet = Image.new("RGBA", (FRAME_SIZE * count, FRAME_SIZE), (0, 0, 0, 0))
    for i in range(1, count + 1):
        src = os.path.join(ROBOT_PNG, f"{prefix} ({i}).png")
        frame = Image.open(src).resize((FRAME_SIZE, FRAME_SIZE), Image.LANCZOS)
        sheet.paste(frame, ((i - 1) * FRAME_SIZE, 0))
    dst = os.path.join(OUT_SPR, f"{sheet_name}.png")
    sheet.save(dst)
    sheets[sheet_name] = count
    print(f"  {dst}  ({count} frames)")

# ─── tileset ─────────────────────────────────────────────────────────────────
tile_src = os.path.join(SCIFI_PNG, "Tiles", "Tile (1).png")
tile_dst = os.path.join(OUT_TILES, "sci_fi_tiles.png")
Image.open(tile_src).resize((32, 32), Image.LANCZOS).save(tile_dst)
print(f"  {tile_dst}")

# ─── generate player.tscn ─────────────────────────────────────────────────────
def gen_player_tscn():
    idle_count = sheets["player_idle"]
    run_count  = sheets["player_run"]
    jump_count = sheets["player_jump"]

    lines = []
    lines.append('[gd_scene format=3 uid="uid://player"]')
    lines.append("")
    lines.append('[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]')
    lines.append('[ext_resource type="PackedScene" uid="uid://bullet" path="res://scenes/game/bullet.tscn" id="2_bullet"]')
    lines.append('[ext_resource type="Texture2D" path="res://assets/sprites/player_idle.png" id="3_idle"]')
    lines.append('[ext_resource type="Texture2D" path="res://assets/sprites/player_run.png" id="4_run"]')
    lines.append('[ext_resource type="Texture2D" path="res://assets/sprites/player_jump.png" id="5_jump"]')
    lines.append("")

    # AtlasTexture sub-resources
    def atlas_id(anim, i):
        return f"AT_{anim}_{i}"

    def tex_ref(anim):
        return {"player_idle": "3_idle", "player_run": "4_run", "player_jump": "5_jump"}[anim]

    def atlas_frames(anim, count):
        ids = []
        ref = tex_ref(anim)
        for i in range(count):
            aid = atlas_id(anim, i)
            ids.append(aid)
            lines.append(f'[sub_resource type="AtlasTexture" id="{aid}"]')
            lines.append(f'atlas = ExtResource("{ref}")')
            lines.append(f'region = Rect2({i * FRAME_SIZE}, 0, {FRAME_SIZE}, {FRAME_SIZE})')
            lines.append('filter_clip = true')
            lines.append("")
        return ids

    idle_ids = atlas_frames("player_idle", idle_count)
    run_ids  = atlas_frames("player_run",  run_count)
    jump_ids = atlas_frames("player_jump", jump_count)

    # SpriteFrames
    def frames_list(ids):
        return "[" + ", ".join(
            '{"duration": 1.0, "texture": SubResource("' + aid + '")}' for aid in ids
        ) + "]"

    lines.append('[sub_resource type="SpriteFrames" id="SpriteFrames_1"]')
    lines.append("animations = [{")
    lines.append(f'"frames": {frames_list(idle_ids)},')
    lines.append('"loop": true,')
    lines.append('"name": &"idle",')
    lines.append('"speed": 10.0')
    lines.append("}, {")
    lines.append(f'"frames": {frames_list(run_ids)},')
    lines.append('"loop": true,')
    lines.append('"name": &"run",')
    lines.append('"speed": 12.0')
    lines.append("}, {")
    lines.append(f'"frames": {frames_list(jump_ids)},')
    lines.append('"loop": false,')
    lines.append('"name": &"jump",')
    lines.append('"speed": 10.0')
    lines.append("}]")
    lines.append("")

    # Collision shapes
    lines.append('[sub_resource type="CapsuleShape2D" id="CapsuleShape2D_1"]')
    lines.append("height = 40.0")
    lines.append("radius = 12.0")
    lines.append("")
    lines.append('[sub_resource type="RectangleShape2D" id="RectangleShape2D_stomp"]')
    lines.append("size = Vector2(24, 6)")
    lines.append("")

    # Nodes
    lines.append('[node name="Player" type="CharacterBody2D"]')
    lines.append('script = ExtResource("1_player")')
    lines.append("collision_layer = 1")
    lines.append("collision_mask = 2")
    lines.append('bullet_scene = ExtResource("2_bullet")')
    lines.append("")
    lines.append('[node name="AnimatedSprite2D" type="AnimatedSprite2D" parent="."]')
    lines.append('sprite_frames = SubResource("SpriteFrames_1")')
    lines.append('animation = &"idle"')
    lines.append("offset = Vector2(0, -8)")
    lines.append("scale = Vector2(0.9, 0.9)")
    lines.append("")
    lines.append('[node name="CollisionShape2D" type="CollisionShape2D" parent="."]')
    lines.append('shape = SubResource("CapsuleShape2D_1")')
    lines.append("")
    lines.append('[node name="Camera2D" type="Camera2D" parent="."]')
    lines.append("enabled = true")
    lines.append("")
    lines.append('[node name="StompArea" type="Area2D" parent="."]')
    lines.append("collision_layer = 4")
    lines.append("collision_mask = 4")
    lines.append("")
    lines.append('[node name="CollisionShape2D" type="CollisionShape2D" parent="StompArea"]')
    lines.append("position = Vector2(0, 24)")
    lines.append('shape = SubResource("RectangleShape2D_stomp")')
    lines.append("")
    lines.append('[node name="ShootPoint" type="Marker2D" parent="."]')
    lines.append("position = Vector2(32, -4)")

    return "\n".join(lines) + "\n"

tscn_path = os.path.join(ROOT, "scenes/game/player.tscn")
with open(tscn_path, "w") as f:
    f.write(gen_player_tscn())
print(f"  {tscn_path}")

shutil.rmtree(TMP)
print("Done.")
