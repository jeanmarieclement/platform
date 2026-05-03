# Platform — Sci-Fi 2D Platformer

A sci-fi 2D platformer built with Godot 4.6, inspired by classic DOS-era games.

## Gameplay

- Run, jump, and shoot through 3 sci-fi levels
- Collect the **keycard** to unlock the exit
- Stomp enemies by jumping on them
- Pick up health packs and ammo boxes
- Survive turrets and drones

## Controls

| Action | Key |
|--------|-----|
| Move | ← → Arrow keys |
| Jump | Space |
| Shoot | Shift or Ctrl |
| Pause | Escape |

## Enemies

| Enemy | Behaviour |
|-------|-----------|
| Robot | Patrols, chases and shoots in range |
| Turret | Static, shoots at fixed intervals |
| Drone | Flies, chases horizontally (level 3) |

## Levels

| Level | Theme | Enemies |
|-------|-------|---------|
| 1 | Laboratory | Robots + Turrets |
| 2 | Industrial plant | Robots + Turrets + traps |
| 3 | Space exterior | Robots + Turrets + Drones |

## Running the game

```bash
godot --scene scenes/game/main.tscn
```

## Level editor

Standalone editor to create and test custom levels:

```bash
godot --scene scenes/editor/level_editor.tscn
```

Supports tile painting, enemy/pickup placement, save/load JSON, and in-editor test launch.

## Project structure

```
scenes/
  game/
    levels/         # level_1, level_2, level_3
    enemies/        # robot, turret, drone
    pickups/        # health_pack, ammo_box, keycard
    ui/             # hud, main_menu, pause_menu, game_over, level_complete
  editor/
    level_editor.tscn
scripts/
  player.gd
  enemy_base.gd
  game_state.gd    # Autoload — HP, ammo, score, keycard
  level_manager.gd # Autoload — scene transitions
assets/
  sprites/         # Player (robot), enemies, pickups
  tilesets/        # Sci-fi panel tile
resources/
  levels/          # level_1.json, level_2.json, level_3.json
tools/             # Asset generation scripts (Python/PIL)
```

## Credits

- Player character: [Robot Free](https://craftpix.net) — robot animation frames
- Tiles: [Free Sci-Fi Platformer](https://freegameassets.com) — sci-fi panel tile
- Pickups / objects: Sci-Fi Incidentals Complete pack
