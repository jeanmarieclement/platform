# Platformer 2D Sci-Fi Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a 2D sci-fi platformer in Godot 4.6 with jump/shoot/stomp mechanics, 3 levels, HP bar, and a standalone level editor.

**Architecture:** TileMap-based levels loaded from JSON. CharacterBody2D player with physics. Enemy state machines extend a shared base. Two autoload singletons (`GameState`, `LevelManager`) hold global state. Level JSON defines tiles + spawn positions; `LevelLoader` translates JSON to live nodes.

**Tech Stack:** Godot 4.6, GDScript 4, TileMap/TileSet API, CharacterBody2D, Area2D, JSON (built-in), AnimatedSprite2D, CanvasLayer (HUD)

---

## File Map

| File | Role |
|------|------|
| `project.godot` | Autoloads, input map, main scene |
| `scripts/game_state.gd` | Autoload: HP, ammo, score, keycard, level |
| `scripts/level_manager.gd` | Autoload: scene transitions |
| `scripts/player.gd` | Movement, jump, shoot, stomp, death |
| `scripts/bullet.gd` | Projectile: moves, damages enemies |
| `scripts/enemy_base.gd` | State machine: PATROL/CHASE/ATTACK/DEAD |
| `scripts/enemies/robot.gd` | Ground patrol, shoots at player |
| `scripts/enemies/turret.gd` | Static, timed shots |
| `scripts/enemies/drone.gd` | Flying, descends toward player |
| `scripts/pickups/health_pack.gd` | +33 HP on pickup |
| `scripts/pickups/ammo_box.gd` | +15 ammo on pickup |
| `scripts/pickups/keycard.gd` | Unlocks exit |
| `scripts/traps/trap_damage.gd` | Shared: continuous damage on overlap |
| `scripts/level_loader.gd` | JSON → TileMap + node spawning |
| `scripts/ui/hud.gd` | HP segments, ammo, score, keycard icon |
| `scripts/ui/main_menu.gd` | Play, Credits, Quit |
| `scripts/ui/pause_menu.gd` | Resume, Menu |
| `scripts/ui/level_complete.gd` | Score + next level |
| `scripts/ui/game_over.gd` | Score + Retry + Menu |
| `scripts/editor/level_editor.gd` | Tile painter, spawn placer, save/load/test |
| `scenes/game/player.tscn` | CharacterBody2D + sprite + stomp area |
| `scenes/game/bullet.tscn` | CharacterBody2D projectile |
| `scenes/game/enemies/robot.tscn` | Robot enemy |
| `scenes/game/enemies/turret.tscn` | Turret enemy |
| `scenes/game/enemies/drone.tscn` | Drone enemy |
| `scenes/game/pickups/health_pack.tscn` | HP pickup |
| `scenes/game/pickups/ammo_box.tscn` | Ammo pickup |
| `scenes/game/pickups/keycard.tscn` | KeyCard pickup |
| `scenes/game/traps/trap_laser.tscn` | Laser trap |
| `scenes/game/traps/trap_spike.tscn` | Spike trap |
| `scenes/game/levels/level_1.tscn` | TileMap level scene |
| `scenes/game/levels/level_2.tscn` | |
| `scenes/game/levels/level_3.tscn` | |
| `scenes/game/ui/hud.tscn` | |
| `scenes/game/ui/main_menu.tscn` | |
| `scenes/game/ui/pause_menu.tscn` | |
| `scenes/game/ui/level_complete.tscn` | |
| `scenes/game/ui/game_over.tscn` | |
| `scenes/game/ui/credits.tscn` | |
| `scenes/editor/level_editor.tscn` | |
| `scripts/level_base.gd` | Attached to each level scene root: init + exit logic |
| `scripts/sfx_manager.gd` | Autoload: one-shot audio player helpers |
| `resources/levels/level_1.json` | Tile + spawn data |
| `resources/levels/level_2.json` | |
| `resources/levels/level_3.json` | |

---

## Task 1: Project Setup — Directories, Input Map, Autoloads

**Files:**
- Modify: `project.godot`
- Create: `scripts/game_state.gd`
- Create: `scripts/level_manager.gd`

- [ ] **Step 1: Create directory structure**

```bash
cd /home/jm/Progetti/platform
mkdir -p scripts/enemies scripts/pickups scripts/traps scripts/ui scripts/editor
mkdir -p scenes/game/enemies scenes/game/pickups scenes/game/traps
mkdir -p scenes/game/levels scenes/game/ui
mkdir -p scenes/editor
mkdir -p assets/sprites assets/sounds assets/tilesets
mkdir -p resources/levels
```

- [ ] **Step 2: Download Kenney Sci-Fi Platformer assets**

Go to `https://kenney.nl/assets/sci-fi-platformer` and download the pack.
Extract into `assets/sprites/`. The pack contains:
- `spritesheet_tiles.png` + `spritesheet_tiles.xml` — 16×16 tiles
- `spritesheet_characters.png` — character sprites
- `spritesheet_enemies.png` — enemy sprites
- `spritesheet_items.png` — pickups

Also download SFX from opengameart.org (search "sci-fi platformer sfx CC0").
Place `.wav`/`.ogg` files in `assets/sounds/`.

- [ ] **Step 3: Write `scripts/game_state.gd`**

```gdscript
extends Node

signal hp_changed(hp: int)
signal ammo_changed(ammo: int)
signal score_changed(score: int)
signal keycard_collected

const MAX_HP: int = 99
const MAX_AMMO: int = 99
const HP_SEGMENT: int = 33

var hp: int = MAX_HP
var ammo: int = 30
var score: int = 0
var keycard: bool = false
var current_level: int = 1
var test_level_path: String = ""

func reset() -> void:
    hp = MAX_HP
    ammo = 30
    score = 0
    keycard = false
    # test_level_path intentionally not reset

func take_damage(amount: int) -> void:
    hp = max(0, hp - amount)
    hp_changed.emit(hp)

func heal(amount: int) -> void:
    hp = min(MAX_HP, hp + amount)
    hp_changed.emit(hp)

func add_ammo(amount: int) -> void:
    ammo = min(MAX_AMMO, ammo + amount)
    ammo_changed.emit(ammo)

func use_ammo() -> bool:
    if ammo <= 0:
        return false
    ammo -= 1
    ammo_changed.emit(ammo)
    return true

func add_score(amount: int) -> void:
    score += amount
    score_changed.emit(score)

func collect_keycard() -> void:
    keycard = true
    keycard_collected.emit()

func is_dead() -> bool:
    return hp <= 0
```

- [ ] **Step 4: Write `scripts/level_manager.gd`**

```gdscript
extends Node

const LEVEL_PATHS: Dictionary = {
    1: "res://scenes/game/levels/level_1.tscn",
    2: "res://scenes/game/levels/level_2.tscn",
    3: "res://scenes/game/levels/level_3.tscn",
}

func load_level(level_num: int) -> void:
    GameState.current_level = level_num
    GameState.reset()
    var path: String = LEVEL_PATHS.get(level_num, "")
    if path.is_empty():
        push_error("No scene for level %d" % level_num)
        return
    get_tree().change_scene_to_file(path)

func next_level() -> void:
    var next: int = GameState.current_level + 1
    if next > LEVEL_PATHS.size():
        get_tree().change_scene_to_file("res://scenes/game/ui/credits.tscn")
    else:
        load_level(next)

func restart_level() -> void:
    load_level(GameState.current_level)

func goto_main_menu() -> void:
    get_tree().change_scene_to_file("res://scenes/game/ui/main_menu.tscn")
```

- [ ] **Step 5: Register autoloads and input map in `project.godot`**

Add under `[autoload]` section:
```ini
[autoload]

GameState="*res://scripts/game_state.gd"
LevelManager="*res://scripts/level_manager.gd"
```

Add under `[input]` section (or set via Project Settings → Input Map):
```ini
[input]

move_left={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":65,"key_label":0,"unicode":97,"location":0,"echo":false,"script":null)]
}
move_right={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":68,"key_label":0,"unicode":100,"location":0,"echo":false,"script":null)]
}
jump={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":32,"key_label":0,"unicode":32,"location":0,"echo":false,"script":null)]
}
shoot={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":90,"key_label":0,"unicode":122,"location":0,"echo":false,"script":null)]
}
```

Controls: A/D = move, Space = jump, Z = shoot, Escape = pause.

- [ ] **Step 6: Verify autoloads load without error**

Open Godot editor. Project should open without errors in the Output panel.
Check Project → Project Settings → Autoload: GameState and LevelManager appear.

- [ ] **Step 7: Commit**

```bash
git init
git add project.godot scripts/game_state.gd scripts/level_manager.gd
git commit -m "feat: project setup with GameState and LevelManager autoloads"
```

---

## Task 2: Player Movement & Jump

**Files:**
- Create: `scripts/player.gd`
- Create: `scenes/game/player.tscn`

- [ ] **Step 1: Write `scripts/player.gd`**

```gdscript
extends CharacterBody2D

@export var speed: float = 200.0
@export var jump_velocity: float = -420.0
@export var bullet_scene: PackedScene

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var stomp_area: Area2D = $StompArea
@onready var shoot_point: Marker2D = $ShootPoint

const GRAVITY: float = 900.0
const STOMP_BOUNCE: float = -280.0

var facing_right: bool = true
var _shoot_cooldown: float = 0.0
const SHOOT_COOLDOWN: float = 0.3

func _ready() -> void:
    add_to_group("player")
    stomp_area.body_entered.connect(_on_stomp_body_entered)

func _physics_process(delta: float) -> void:
    _shoot_cooldown -= delta

    if not is_on_floor():
        velocity.y += GRAVITY * delta

    var direction: float = Input.get_axis("move_left", "move_right")

    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = jump_velocity

    velocity.x = direction * speed if direction != 0 else move_toward(velocity.x, 0, speed * 2)

    if direction != 0:
        facing_right = direction > 0
        sprite.flip_h = not facing_right

    if Input.is_action_just_pressed("shoot") and _shoot_cooldown <= 0:
        _shoot()

    if Input.is_action_just_pressed("ui_cancel"):
        get_tree().change_scene_to_file("res://scenes/game/ui/pause_menu.tscn")

    _update_animation(direction)
    move_and_slide()

    if GameState.is_dead():
        _die()

func _update_animation(direction: float) -> void:
    if not is_on_floor():
        sprite.play("jump")
    elif direction != 0:
        sprite.play("run")
    else:
        sprite.play("idle")

func _shoot() -> void:
    if not GameState.use_ammo():
        return
    _shoot_cooldown = SHOOT_COOLDOWN
    var bullet: Node2D = bullet_scene.instantiate()
    get_parent().add_child(bullet)
    bullet.global_position = shoot_point.global_position
    bullet.set_direction(Vector2.RIGHT if facing_right else Vector2.LEFT)

func _die() -> void:
    set_physics_process(false)
    get_tree().change_scene_to_file("res://scenes/game/ui/game_over.tscn")

func _on_stomp_body_entered(body: Node) -> void:
    if body.is_in_group("enemies") and velocity.y > 0:
        if body.has_method("take_damage"):
            body.take_damage(50)
        velocity.y = STOMP_BOUNCE
        GameState.add_score(100)
```

- [ ] **Step 2: Create `scenes/game/player.tscn`**

Create via Godot editor: New Scene → CharacterBody2D root named "Player".
Add children:
- `AnimatedSprite2D` (name: `AnimatedSprite2D`) — assign character spritesheet
- `CollisionShape2D` — CapsuleShape2D, height 32, radius 8 (adjust to sprite)
- `Area2D` (name: `StompArea`) with `CollisionShape2D` child — RectangleShape2D 20×6 at position (0, 18) — detects enemies below player feet
- `Marker2D` (name: `ShootPoint`) at position (20, 0)

Assign `scripts/player.gd` to root node.
In Inspector, set `Bullet Scene` to `res://scenes/game/bullet.tscn` (after Task 3).

Set collision layers:
- Player: Layer 1, Mask 2 (world), Mask 3 (enemies)
- StompArea: Layer 4, Mask 3

- [ ] **Step 3: Verify movement in test scene**

Create a temporary test scene with a floor (StaticBody2D + CollisionShape2D + plane) and the player.
Run scene. Player should fall, land on floor, move left/right with A/D, jump with Space.

- [ ] **Step 4: Commit**

```bash
git add scripts/player.gd scenes/game/player.tscn
git commit -m "feat: player movement and jump"
```

---

## Task 3: Bullet & Shooting

**Files:**
- Create: `scripts/bullet.gd`
- Create: `scenes/game/bullet.tscn`

- [ ] **Step 1: Write `scripts/bullet.gd`**

```gdscript
extends CharacterBody2D

@export var speed: float = 500.0
@export var damage: int = 25
@export var lifetime: float = 2.0

var direction: Vector2 = Vector2.RIGHT
var _elapsed: float = 0.0

func _ready() -> void:
    add_to_group("bullets")

func set_direction(dir: Vector2) -> void:
    direction = dir.normalized()
    # Flip sprite if going left
    if has_node("Sprite2D"):
        $Sprite2D.flip_h = direction.x < 0

func _physics_process(delta: float) -> void:
    _elapsed += delta
    if _elapsed >= lifetime:
        queue_free()
        return

    velocity = direction * speed
    var collision: KinematicCollision2D = move_and_collide(velocity * delta)
    if collision:
        var collider: Node = collision.get_collider()
        if collider != null and collider.is_in_group("enemies"):
            if collider.has_method("take_damage"):
                collider.take_damage(damage)
        queue_free()
```

- [ ] **Step 2: Create `scenes/game/bullet.tscn`**

New Scene → CharacterBody2D root named "Bullet".
Add children:
- `Sprite2D` — assign a small bullet sprite from Kenney pack (or 8×4 white rectangle placeholder)
- `CollisionShape2D` — RectangleShape2D 8×4

Set collision Layer 5, Mask 2 (world) + Mask 3 (enemies).
Assign `scripts/bullet.gd`.

- [ ] **Step 3: Test shooting**

In test scene: spawn player, run, press Z. Bullet should appear, travel horizontally, disappear on hitting wall or timeout.

- [ ] **Step 4: Commit**

```bash
git add scripts/bullet.gd scenes/game/bullet.tscn
git commit -m "feat: bullet projectile"
```

---

## Task 4: Enemy Base State Machine + Robot

**Files:**
- Create: `scripts/enemy_base.gd`
- Create: `scripts/enemies/robot.gd`
- Create: `scenes/game/enemies/robot.tscn`

- [ ] **Step 1: Write `scripts/enemy_base.gd`**

```gdscript
extends CharacterBody2D

enum State { PATROL, CHASE, ATTACK, DEAD }

@export var max_hp: int = 50
@export var patrol_speed: float = 80.0
@export var chase_speed: float = 150.0
@export var detection_range: float = 250.0
@export var attack_range: float = 200.0
@export var score_value: int = 100

var hp: int
var state: State = State.PATROL
var patrol_dir: float = 1.0
var _player: Node2D = null

const GRAVITY: float = 900.0

func _ready() -> void:
    add_to_group("enemies")
    hp = max_hp
    _find_player()

func _find_player() -> void:
    var players: Array = get_tree().get_nodes_in_group("player")
    if players.size() > 0:
        _player = players[0]

func _physics_process(delta: float) -> void:
    if state == State.DEAD:
        return

    if not is_on_floor():
        velocity.y += GRAVITY * delta

    _update_state()
    _process_state(delta)
    move_and_slide()

func _update_state() -> void:
    if _player == null:
        return
    var dist: float = global_position.distance_to(_player.global_position)
    match state:
        State.PATROL:
            if dist <= detection_range:
                state = State.CHASE
        State.CHASE:
            if dist > detection_range * 1.2:
                state = State.PATROL
            elif dist <= attack_range:
                state = State.ATTACK
        State.ATTACK:
            if dist > attack_range * 1.2:
                state = State.CHASE

func _process_state(_delta: float) -> void:
    pass  # Override in subclass

func take_damage(amount: int) -> void:
    if state == State.DEAD:
        return
    hp -= amount
    if hp <= 0:
        _die()

func _die() -> void:
    state = State.DEAD
    GameState.add_score(score_value)
    set_physics_process(false)
    # Play death animation then free
    var tween: Tween = create_tween()
    tween.tween_property(self, "modulate:a", 0.0, 0.4)
    tween.tween_callback(queue_free)

func _flip_to_direction(dir: float) -> void:
    if has_node("AnimatedSprite2D"):
        $AnimatedSprite2D.flip_h = dir < 0
```

- [ ] **Step 2: Write `scripts/enemies/robot.gd`**

```gdscript
extends "res://scripts/enemy_base.gd"

@export var bullet_scene: PackedScene
@export var shoot_cooldown: float = 2.0

var _shoot_timer: float = 0.0

func _ready() -> void:
    super._ready()
    max_hp = 50
    patrol_speed = 80.0
    chase_speed = 140.0
    detection_range = 250.0
    attack_range = 220.0
    score_value = 150

func _process_state(delta: float) -> void:
    _shoot_timer -= delta
    match state:
        State.PATROL:
            _patrol()
        State.CHASE:
            _chase()
        State.ATTACK:
            _chase()
            if _shoot_timer <= 0:
                _shoot()
                _shoot_timer = shoot_cooldown

func _patrol() -> void:
    velocity.x = patrol_speed * patrol_dir
    _flip_to_direction(patrol_dir)
    # Reverse at wall or ledge
    if is_on_wall():
        patrol_dir *= -1
    # Ledge detection: cast ray downward ahead
    # Simple: reverse on wall only for now

func _chase() -> void:
    if _player == null:
        return
    var dir: float = sign(_player.global_position.x - global_position.x)
    velocity.x = chase_speed * dir
    _flip_to_direction(dir)

func _shoot() -> void:
    if bullet_scene == null or _player == null:
        return
    var bullet: Node2D = bullet_scene.instantiate()
    get_parent().add_child(bullet)
    bullet.global_position = global_position
    var dir: Vector2 = (_player.global_position - global_position).normalized()
    bullet.set_direction(dir)
    bullet.damage = 15
```

- [ ] **Step 3: Create `scenes/game/enemies/robot.tscn`**

New Scene → CharacterBody2D root "Robot".
Children:
- `AnimatedSprite2D` — assign robot sprite from Kenney pack
- `CollisionShape2D` — CapsuleShape2D fitting sprite
Assign `scripts/enemies/robot.gd`.
Set `Bullet Scene` export to `res://scenes/game/bullet.tscn`.
Collision Layer 3, Mask 2 (world) + Mask 4 (stomp area).

- [ ] **Step 4: Test robot in scene**

Place robot in test scene. It should patrol back and forth. When player approaches (<250px), robot chases. In attack range, robot shoots.

- [ ] **Step 5: Commit**

```bash
git add scripts/enemy_base.gd scripts/enemies/robot.gd scenes/game/enemies/robot.tscn
git commit -m "feat: enemy base state machine and robot enemy"
```

---

## Task 5: Turret & Drone Enemies

**Files:**
- Create: `scripts/enemies/turret.gd`
- Create: `scenes/game/enemies/turret.tscn`
- Create: `scripts/enemies/drone.gd`
- Create: `scenes/game/enemies/drone.tscn`

- [ ] **Step 1: Write `scripts/enemies/turret.gd`**

Note: Turret extends `CharacterBody2D` (not Node2D) so bullet's `move_and_collide` detects it. It never moves — velocity stays zero.

```gdscript
extends CharacterBody2D

@export var max_hp: int = 80
@export var shoot_interval: float = 2.5
@export var detection_range: float = 300.0
@export var bullet_scene: PackedScene
@export var score_value: int = 200

var hp: int
var _shoot_timer: float = 0.0
var _player: Node2D = null
var _dead: bool = false

func _physics_process(_delta: float) -> void:
    velocity = Vector2.ZERO
    move_and_slide()

func _ready() -> void:
    add_to_group("enemies")
    hp = max_hp
    var players: Array = get_tree().get_nodes_in_group("player")
    if players.size() > 0:
        _player = players[0]

func _process(delta: float) -> void:
    if _dead or _player == null:
        return
    _shoot_timer -= delta
    var dist: float = global_position.distance_to(_player.global_position)
    if dist <= detection_range and _shoot_timer <= 0:
        _shoot()
        _shoot_timer = shoot_interval

func _shoot() -> void:
    if bullet_scene == null:
        return
    var bullet: Node2D = bullet_scene.instantiate()
    get_parent().add_child(bullet)
    bullet.global_position = global_position
    var dir: Vector2 = (_player.global_position - global_position).normalized()
    bullet.set_direction(dir)
    bullet.damage = 20

func take_damage(amount: int) -> void:
    if _dead:
        return
    hp -= amount
    if hp <= 0:
        _die()

func _die() -> void:
    _dead = true
    GameState.add_score(score_value)
    var tween: Tween = create_tween()
    tween.tween_property(self, "modulate:a", 0.0, 0.4)
    tween.tween_callback(queue_free)
```

- [ ] **Step 2: Create `scenes/game/enemies/turret.tscn`**

New Scene → Node2D root "Turret".
Children:
- `Sprite2D` — turret sprite from Kenney pack
- `CollisionShape2D` wrapped in `StaticBody2D` child — for stomp detection
- `Area2D` (name: `HitArea`) with `CollisionShape2D` — receives stomp/bullet hits
Assign `scripts/enemies/turret.gd`.
Connect `HitArea.body_entered` to a `_on_hit_area_body_entered` func that calls `take_damage()`.

Note: Turret needs hit detection via its Area2D since it's a Node2D, not CharacterBody2D.
Add to `turret.gd`:
```gdscript
func _on_hit_area_body_entered(body: Node) -> void:
    # Bullets handled via bullet's move_and_collide — this is stomp
    if body.is_in_group("player"):
        pass  # stomp handled by player's StompArea
```

Connect bullet collision: In `bullet.gd`, the `move_and_collide` hits `StaticBody2D` which is fine, but for `Node2D` turrets, add an `Area2D` to turret and check in `bullet.gd`:

Update `bullet._physics_process` to also check for `Area2D` overlap:
```gdscript
# In bullet.gd _physics_process, after move_and_collide:
var overlaps: Array = $Area2D.get_overlapping_areas() if has_node("Area2D") else []
for area in overlaps:
    var parent: Node = area.get_parent()
    if parent.is_in_group("enemies") and parent.has_method("take_damage"):
        parent.take_damage(damage)
        queue_free()
        return
```

Add `Area2D` child to `bullet.tscn` with same shape as CollisionShape2D.

- [ ] **Step 3: Write `scripts/enemies/drone.gd`**

```gdscript
extends "res://scripts/enemy_base.gd"

@export var fly_speed: float = 120.0
@export var descend_speed: float = 80.0
@export var hover_height: float = 80.0

func _ready() -> void:
    super._ready()
    max_hp = 30
    detection_range = 300.0
    attack_range = 60.0
    score_value = 200
    # Drone ignores gravity
    set_physics_process(false)
    set_process(true)

func _process(delta: float) -> void:
    if state == State.DEAD:
        return
    if _player == null:
        _find_player()
        return
    _update_state()
    _process_state(delta)

func _process_state(delta: float) -> void:
    match state:
        State.PATROL:
            _patrol_fly(delta)
        State.CHASE, State.ATTACK:
            _chase_fly(delta)

func _patrol_fly(delta: float) -> void:
    var target: Vector2 = global_position + Vector2(patrol_dir * fly_speed * delta, 0)
    global_position = global_position.move_toward(target, fly_speed * delta)
    if randf() < 0.005:  # random direction flip
        patrol_dir *= -1
    _flip_to_direction(patrol_dir)

func _chase_fly(delta: float) -> void:
    if _player == null:
        return
    var target: Vector2 = _player.global_position + Vector2(0, -hover_height)
    if state == State.ATTACK:
        target = _player.global_position  # descend
    global_position = global_position.move_toward(target, chase_speed * delta)
    _flip_to_direction(sign(_player.global_position.x - global_position.x))

func take_damage(amount: int) -> void:
    if state == State.DEAD:
        return
    hp -= amount
    if hp <= 0:
        _die()

func _die() -> void:
    state = State.DEAD
    GameState.add_score(score_value)
    set_process(false)
    var tween: Tween = create_tween()
    tween.tween_property(self, "modulate:a", 0.0, 0.4)
    tween.tween_callback(queue_free)
```

- [ ] **Step 4: Create `scenes/game/enemies/drone.tscn`**

New Scene → **CharacterBody2D** root "Drone" (script extends enemy_base which extends CharacterBody2D — root type must match).
`_physics_process` is disabled in `_ready()`; drone moves via `_process` instead.
Children:
- `AnimatedSprite2D` — drone sprite
- `Area2D` (name: `HitArea`) with `CollisionShape2D` — for bullet hits + stomp
Assign `scripts/enemies/drone.gd`.

- [ ] **Step 5: Test enemies**

Place robot, turret, drone in test scene with player. Verify each behaves correctly.

- [ ] **Step 6: Commit**

```bash
git add scripts/enemies/ scenes/game/enemies/
git commit -m "feat: turret and drone enemies"
```

---

## Task 6: Pickup System

**Files:**
- Create: `scripts/pickups/health_pack.gd`
- Create: `scripts/pickups/ammo_box.gd`
- Create: `scripts/pickups/keycard.gd`
- Create: 3 corresponding `.tscn` files

- [ ] **Step 1: Write `scripts/pickups/health_pack.gd`**

```gdscript
extends Area2D

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
    if body.is_in_group("player"):
        GameState.heal(GameState.HP_SEGMENT)
        queue_free()
```

- [ ] **Step 2: Write `scripts/pickups/ammo_box.gd`**

```gdscript
extends Area2D

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
    if body.is_in_group("player"):
        GameState.add_ammo(15)
        queue_free()
```

- [ ] **Step 3: Write `scripts/pickups/keycard.gd`**

```gdscript
extends Area2D

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
    if body.is_in_group("player"):
        GameState.collect_keycard()
        queue_free()
```

- [ ] **Step 4: Create pickup scenes**

For each pickup, create scene: Area2D root with `Sprite2D` child + `CollisionShape2D` child.
- `scenes/game/pickups/health_pack.tscn` — green cross sprite, assign `health_pack.gd`
- `scenes/game/pickups/ammo_box.tscn` — ammo crate sprite, assign `ammo_box.gd`
- `scenes/game/pickups/keycard.tscn` — keycard sprite, assign `keycard.gd`

Set collision Layer 6, Mask 1 (player).

- [ ] **Step 5: Test pickups**

Place all 3 in test scene. Player walks over each:
- HealthPack: GameState.hp increases by 33
- AmmoBox: GameState.ammo increases by 15
- KeyCard: GameState.keycard becomes true

- [ ] **Step 6: Commit**

```bash
git add scripts/pickups/ scenes/game/pickups/
git commit -m "feat: pickup system (health, ammo, keycard)"
```

---

## Task 7: Traps

**Files:**
- Create: `scripts/traps/trap_damage.gd`
- Create: `scenes/game/traps/trap_laser.tscn`
- Create: `scenes/game/traps/trap_spike.tscn`

- [ ] **Step 1: Write `scripts/traps/trap_damage.gd`**

```gdscript
extends Area2D

@export var damage_per_second: float = 40.0
@export var damage_interval: float = 0.5

var _timer: float = 0.0
var _bodies_inside: Array = []

func _ready() -> void:
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
    if _bodies_inside.is_empty():
        return
    _timer -= delta
    if _timer <= 0:
        _timer = damage_interval
        for body in _bodies_inside:
            if is_instance_valid(body) and body.is_in_group("player"):
                GameState.take_damage(int(damage_per_second * damage_interval))

func _on_body_entered(body: Node) -> void:
    if body.is_in_group("player"):
        _bodies_inside.append(body)

func _on_body_exited(body: Node) -> void:
    _bodies_inside.erase(body)
```

- [ ] **Step 2: Create trap scenes**

`scenes/game/traps/trap_laser.tscn`:
- Area2D root + `Sprite2D` (horizontal laser beam) + `CollisionShape2D` (RectangleShape2D thin horizontal)
- Assign `trap_damage.gd`, `damage_per_second = 60`

`scenes/game/traps/trap_spike.tscn`:
- Area2D root + `Sprite2D` (spike strip) + `CollisionShape2D`
- Assign `trap_damage.gd`, `damage_per_second = 40`

- [ ] **Step 3: Test traps**

Place traps in test scene. Walk player into each — HP decreases continuously.

- [ ] **Step 4: Commit**

```bash
git add scripts/traps/ scenes/game/traps/
git commit -m "feat: damage traps (laser, spike)"
```

---

## Task 8: Level Loader (JSON → TileMap + Nodes)

**Files:**
- Create: `scripts/level_loader.gd`

- [ ] **Step 1: Design the JSON format**

Levels are stored in `resources/levels/level_N.json`:
```json
{
  "tilemap": [
    [0, 0, 10], [0, 1, 10], [0, 2, 10]
  ],
  "spawns": [
    {"type": "robot", "x": 5, "y": 8},
    {"type": "turret", "x": 12, "y": 8},
    {"type": "health_pack", "x": 8, "y": 7},
    {"type": "ammo_box", "x": 15, "y": 7},
    {"type": "keycard", "x": 20, "y": 7},
    {"type": "trap_laser", "x": 10, "y": 9},
    {"type": "trap_spike", "x": 14, "y": 9}
  ],
  "player_start": {"x": 1, "y": 8},
  "exit": {"x": 28, "y": 8}
}
```
`tilemap` entries: `[source_id, tile_x, tile_y]` in tile coordinates (multiply by 32 for pixel).
`spawns` types: `robot`, `turret`, `drone`, `health_pack`, `ammo_box`, `keycard`, `trap_laser`, `trap_spike`.

- [ ] **Step 2: Write `scripts/level_loader.gd`**

```gdscript
extends Node

const TILE_SIZE: int = 32

const SCENE_PATHS: Dictionary = {
    "robot": "res://scenes/game/enemies/robot.tscn",
    "turret": "res://scenes/game/enemies/turret.tscn",
    "drone": "res://scenes/game/enemies/drone.tscn",
    "health_pack": "res://scenes/game/pickups/health_pack.tscn",
    "ammo_box": "res://scenes/game/pickups/ammo_box.tscn",
    "keycard": "res://scenes/game/pickups/keycard.tscn",
    "trap_laser": "res://scenes/game/traps/trap_laser.tscn",
    "trap_spike": "res://scenes/game/traps/trap_spike.tscn",
}

func load_from_json(json_path: String, tilemap: TileMap, spawn_root: Node, player: Node2D, exit_node: Node2D) -> void:
    var file: FileAccess = FileAccess.open(json_path, FileAccess.READ)
    if file == null:
        push_error("Cannot open level JSON: " + json_path)
        return
    var text: String = file.get_as_text()
    file.close()

    var json: JSON = JSON.new()
    var err: Error = json.parse(text)
    if err != OK:
        push_error("JSON parse error in " + json_path)
        return
    var data: Dictionary = json.get_data()

    # Clear existing tilemap
    tilemap.clear()

    # Populate tilemap layer 0
    for entry in data.get("tilemap", []):
        var source_id: int = entry[0]
        var tx: int = entry[1]
        var ty: int = entry[2]
        tilemap.set_cell(0, Vector2i(tx, ty), source_id, Vector2i(0, 0))

    # Clear existing spawns
    for child in spawn_root.get_children():
        child.queue_free()

    # Spawn entities
    for spawn in data.get("spawns", []):
        var type: String = spawn["type"]
        var world_pos: Vector2 = Vector2(spawn["x"], spawn["y"]) * TILE_SIZE + Vector2(TILE_SIZE / 2, 0)
        _spawn_entity(type, world_pos, spawn_root)

    # Position player
    var ps: Dictionary = data.get("player_start", {"x": 1, "y": 8})
    player.global_position = Vector2(ps["x"], ps["y"]) * TILE_SIZE + Vector2(TILE_SIZE / 2, 0)

    # Position exit
    var ex: Dictionary = data.get("exit", {"x": 28, "y": 8})
    exit_node.global_position = Vector2(ex["x"], ex["y"]) * TILE_SIZE + Vector2(TILE_SIZE / 2, 0)

func _spawn_entity(type: String, world_pos: Vector2, parent: Node) -> void:
    var path: String = SCENE_PATHS.get(type, "")
    if path.is_empty():
        push_warning("Unknown spawn type: " + type)
        return
    var packed: PackedScene = load(path)
    if packed == null:
        return
    var node: Node2D = packed.instantiate()
    parent.add_child(node)
    node.global_position = world_pos
```

- [ ] **Step 3: Commit**

```bash
git add scripts/level_loader.gd
git commit -m "feat: JSON level loader"
```

---

## Task 9: Level Scenes + JSON Data

**Files:**
- Create: `scenes/game/levels/level_1.tscn`
- Create: `resources/levels/level_1.json`
- Create: `scenes/game/levels/level_2.tscn`
- Create: `resources/levels/level_2.json`
- Create: `scenes/game/levels/level_3.tscn`
- Create: `resources/levels/level_3.json`

- [ ] **Step 1: Create base level scene structure in Godot editor**

For each level scene, the structure is:
```
Node2D "Level1"
├── TileMap (name: "TileMap") — Layer 0: ground/walls collision
├── Node2D (name: "Spawns") — dynamic entities populated by LevelLoader
├── Player (instance of player.tscn)
├── Area2D (name: "Exit") — triggers level complete
│   └── CollisionShape2D — RectangleShape2D 32×64
├── HUD (instance of ui/hud.tscn)
└── LevelLoader (instance or just Node with script)
```

Assign `TileSet` (configured with Kenney tileset + collision shapes) to TileMap.

- [ ] **Step 2: Write level scene init script (attach to root Node2D)**

Create `scripts/level_base.gd` and attach to each level scene root:

```gdscript
extends Node2D

@export var level_json: String = "res://resources/levels/level_1.json"

@onready var tilemap: TileMap = $TileMap
@onready var spawns: Node2D = $Spawns
@onready var player: CharacterBody2D = $Player
@onready var exit_area: Area2D = $Exit
@onready var level_loader: Node = $LevelLoader

func _ready() -> void:
    level_loader.load_from_json(level_json, tilemap, spawns, player, exit_area)
    exit_area.body_entered.connect(_on_exit_entered)

    # Handle test mode from editor
    if not GameState.test_level_path.is_empty():
        level_loader.load_from_json(GameState.test_level_path, tilemap, spawns, player, exit_area)

func _on_exit_entered(body: Node) -> void:
    if body.is_in_group("player") and GameState.keycard:
        get_tree().change_scene_to_file("res://scenes/game/ui/level_complete.tscn")
```

- [ ] **Step 3: Write `resources/levels/level_1.json`**

Level 1: Laboratory. Simple horizontal layout, Robot + Turret only.
32 tiles wide × 12 tiles tall. Tile IDs match TileSet source_id 0.

```json
{
  "tilemap": [
    [0,0,11],[0,1,11],[0,2,11],[0,3,11],[0,4,11],[0,5,11],[0,6,11],[0,7,11],
    [0,8,11],[0,9,11],[0,10,11],[0,11,11],[0,12,11],[0,13,11],[0,14,11],
    [0,15,11],[0,16,11],[0,17,11],[0,18,11],[0,19,11],[0,20,11],[0,21,11],
    [0,22,11],[0,23,11],[0,24,11],[0,25,11],[0,26,11],[0,27,11],[0,28,11],[0,29,11],
    [0,0,0],[0,0,1],[0,0,2],[0,0,3],[0,0,4],[0,0,5],[0,0,6],[0,0,7],[0,0,8],[0,0,9],[0,0,10],
    [0,29,0],[0,29,1],[0,29,2],[0,29,3],[0,29,4],[0,29,5],[0,29,6],[0,29,7],[0,29,8],[0,29,9],[0,29,10],
    [0,8,8],[0,9,8],[0,10,8],[0,11,8],
    [0,16,7],[0,17,7],[0,18,7],[0,19,7],[0,20,7],[0,21,7]
  ],
  "spawns": [
    {"type": "robot", "x": 7, "y": 10},
    {"type": "robot", "x": 14, "y": 10},
    {"type": "turret", "x": 20, "y": 10},
    {"type": "turret", "x": 25, "y": 10},
    {"type": "ammo_box", "x": 5, "y": 10},
    {"type": "health_pack", "x": 12, "y": 10},
    {"type": "ammo_box", "x": 18, "y": 6},
    {"type": "keycard", "x": 27, "y": 10}
  ],
  "player_start": {"x": 1, "y": 10},
  "exit": {"x": 28, "y": 10}
}
```

- [ ] **Step 4: Write `resources/levels/level_2.json`**

Level 2: Industrial Plant. More vertical, adds traps.

```json
{
  "tilemap": [
    [0,0,15],[0,1,15],[0,2,15],[0,3,15],[0,4,15],[0,5,15],[0,6,15],[0,7,15],
    [0,8,15],[0,9,15],[0,10,15],[0,11,15],[0,12,15],[0,13,15],[0,14,15],
    [0,15,15],[0,16,15],[0,17,15],[0,18,15],[0,19,15],[0,20,15],[0,21,15],
    [0,22,15],[0,23,15],[0,24,15],[0,25,15],[0,26,15],[0,27,15],[0,28,15],[0,29,15],
    [0,0,0],[0,0,1],[0,0,2],[0,0,3],[0,0,4],[0,0,5],[0,0,6],[0,0,7],[0,0,8],[0,0,9],[0,0,10],[0,0,11],[0,0,12],[0,0,13],[0,0,14],
    [0,29,0],[0,29,1],[0,29,2],[0,29,3],[0,29,4],[0,29,5],[0,29,6],[0,29,7],[0,29,8],[0,29,9],[0,29,10],[0,29,11],[0,29,12],[0,29,13],[0,29,14],
    [0,4,12],[0,5,12],[0,6,12],
    [0,10,10],[0,11,10],[0,12,10],[0,13,10],
    [0,16,8],[0,17,8],[0,18,8],
    [0,22,10],[0,23,10],[0,24,10],[0,25,10],
    [0,6,6],[0,7,6],[0,8,6],[0,9,6]
  ],
  "spawns": [
    {"type": "robot", "x": 4, "y": 11},
    {"type": "turret", "x": 10, "y": 9},
    {"type": "robot", "x": 16, "y": 7},
    {"type": "turret", "x": 22, "y": 9},
    {"type": "robot", "x": 26, "y": 14},
    {"type": "trap_laser", "x": 8, "y": 14},
    {"type": "trap_laser", "x": 15, "y": 14},
    {"type": "trap_spike", "x": 20, "y": 14},
    {"type": "trap_spike", "x": 21, "y": 14},
    {"type": "ammo_box", "x": 6, "y": 11},
    {"type": "health_pack", "x": 17, "y": 7},
    {"type": "ammo_box", "x": 24, "y": 9},
    {"type": "keycard", "x": 27, "y": 14}
  ],
  "player_start": {"x": 1, "y": 14},
  "exit": {"x": 28, "y": 14}
}
```

- [ ] **Step 5: Write `resources/levels/level_3.json`**

Level 3: Space Exterior. Suspended platforms, introduces drone.

```json
{
  "tilemap": [
    [0,0,15],[0,1,15],[0,2,15],[0,3,15],[0,4,15],
    [0,6,12],[0,7,12],[0,8,12],[0,9,12],
    [0,11,10],[0,12,10],[0,13,10],
    [0,15,8],[0,16,8],[0,17,8],[0,18,8],
    [0,20,10],[0,21,10],[0,22,10],
    [0,24,12],[0,25,12],[0,26,12],[0,27,12],
    [0,25,0],[0,26,0],[0,27,0],[0,28,0],[0,29,0],
    [0,25,1],[0,25,2],[0,25,3],[0,25,4],[0,25,5],[0,25,6],[0,25,7],[0,25,8],[0,25,9],[0,25,10],[0,25,11],[0,25,12],[0,25,13],[0,25,14],[0,25,15],
    [0,0,0],[0,0,1],[0,0,2],[0,0,3],[0,0,4],[0,0,5],[0,0,6],[0,0,7],[0,0,8],[0,0,9],[0,0,10],[0,0,11],[0,0,12],[0,0,13],[0,0,14],[0,0,15]
  ],
  "spawns": [
    {"type": "turret", "x": 3, "y": 14},
    {"type": "drone", "x": 7, "y": 8},
    {"type": "robot", "x": 12, "y": 9},
    {"type": "drone", "x": 17, "y": 4},
    {"type": "turret", "x": 21, "y": 9},
    {"type": "drone", "x": 24, "y": 6},
    {"type": "robot", "x": 27, "y": 11},
    {"type": "ammo_box", "x": 2, "y": 14},
    {"type": "health_pack", "x": 11, "y": 9},
    {"type": "ammo_box", "x": 16, "y": 7},
    {"type": "health_pack", "x": 22, "y": 9},
    {"type": "keycard", "x": 28, "y": 11}
  ],
  "player_start": {"x": 1, "y": 14},
  "exit": {"x": 29, "y": 11}
}
```

- [ ] **Step 6: Configure TileSet in Godot editor**

Open each level scene. Select TileMap → New TileSet.
Add `assets/sprites/spritesheet_tiles.png` as an Atlas source, tile size 16×16 (or 32×32).
Set physics layer on TileSet → Add Physics Layer → Layer 2.
Paint collision shapes on all solid tiles.

- [ ] **Step 7: Test Level 1 end-to-end**

Run level_1.tscn. Player spawns, enemies patrol, player can collect keycard, reach exit → should transition to LevelComplete (once UI is ready). Place placeholder LevelComplete scene if needed.

- [ ] **Step 8: Commit**

```bash
git add scenes/game/levels/ resources/levels/ scripts/level_base.gd
git commit -m "feat: level scenes and JSON data for levels 1-3"
```

---

## Task 10: HUD

**Files:**
- Create: `scripts/ui/hud.gd`
- Create: `scenes/game/ui/hud.tscn`

- [ ] **Step 1: Write `scripts/ui/hud.gd`**

```gdscript
extends CanvasLayer

@onready var hp_bar: HBoxContainer = $HPBar
@onready var ammo_label: Label = $AmmoLabel
@onready var score_label: Label = $ScoreLabel
@onready var keycard_icon: TextureRect = $KeycardIcon

@export var segment_full_color: Color = Color(0.2, 0.8, 0.4)
@export var segment_empty_color: Color = Color(0.3, 0.3, 0.3)

func _ready() -> void:
    GameState.hp_changed.connect(_on_hp_changed)
    GameState.ammo_changed.connect(_on_ammo_changed)
    GameState.score_changed.connect(_on_score_changed)
    GameState.keycard_collected.connect(_on_keycard_collected)
    _update_all()

func _update_all() -> void:
    _on_hp_changed(GameState.hp)
    _on_ammo_changed(GameState.ammo)
    _on_score_changed(GameState.score)
    keycard_icon.modulate = Color.GREEN if GameState.keycard else Color(1, 1, 1, 0.3)

func _on_hp_changed(hp: int) -> void:
    # 3 segments: 0-33, 34-66, 67-99
    var segments: Array = hp_bar.get_children()
    for i in range(segments.size()):
        var threshold: int = (i + 1) * GameState.HP_SEGMENT
        segments[i].modulate = segment_full_color if hp >= threshold else segment_empty_color

func _on_ammo_changed(ammo: int) -> void:
    ammo_label.text = "⬡ %d" % ammo

func _on_score_changed(score: int) -> void:
    score_label.text = "%07d" % score

func _on_keycard_collected() -> void:
    keycard_icon.modulate = Color.GREEN
```

- [ ] **Step 2: Create `scenes/game/ui/hud.tscn`**

New Scene → CanvasLayer root "HUD".
Children (Control nodes anchored to top-left):
```
CanvasLayer "HUD"
├── MarginContainer (anchor: TopLeft, offset 8,8)
│   └── VBoxContainer
│       ├── HBoxContainer "HPBar"
│       │   ├── ColorRect "Seg1" (size 40×12, green)
│       │   ├── ColorRect "Seg2"
│       │   └── ColorRect "Seg3"
│       └── HBoxContainer
│           ├── TextureRect "KeycardIcon" (32×32)
│           └── Label "AmmoLabel" (text "⬡ 30")
└── Label "ScoreLabel" (anchor: TopRight, text "0000000")
```

Assign `scripts/ui/hud.gd`.

- [ ] **Step 3: Test HUD**

Place HUD in level_1.tscn. Run scene. Take damage from robot — HP segments disappear. Collect ammo box — counter increases. Collect keycard — icon turns green.

- [ ] **Step 4: Commit**

```bash
git add scripts/ui/hud.gd scenes/game/ui/hud.tscn
git commit -m "feat: HUD (HP segments, ammo, score, keycard)"
```

---

## Task 11: UI Screens

**Files:**
- Create: `scripts/ui/main_menu.gd`
- Create: `scripts/ui/pause_menu.gd`
- Create: `scripts/ui/level_complete.gd`
- Create: `scripts/ui/game_over.gd`
- Create: corresponding `.tscn` files
- Create: `scenes/game/ui/credits.tscn`

- [ ] **Step 1: Write menu scripts**

`scripts/ui/main_menu.gd`:
```gdscript
extends Control

func _on_play_pressed() -> void:
    LevelManager.load_level(1)

func _on_credits_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/game/ui/credits.tscn")

func _on_quit_pressed() -> void:
    get_tree().quit()
```

`scripts/ui/pause_menu.gd`:
```gdscript
extends Control

func _ready() -> void:
    get_tree().paused = true

func _on_resume_pressed() -> void:
    get_tree().paused = false
    queue_free()

func _on_menu_pressed() -> void:
    get_tree().paused = false
    LevelManager.goto_main_menu()
```

`scripts/ui/level_complete.gd`:
```gdscript
extends Control

@onready var score_label: Label = $VBox/ScoreLabel

func _ready() -> void:
    score_label.text = "Score: %d" % GameState.score

func _on_next_pressed() -> void:
    LevelManager.next_level()

func _on_menu_pressed() -> void:
    LevelManager.goto_main_menu()
```

`scripts/ui/game_over.gd`:
```gdscript
extends Control

@onready var score_label: Label = $VBox/ScoreLabel

func _ready() -> void:
    score_label.text = "Score: %d" % GameState.score

func _on_retry_pressed() -> void:
    LevelManager.restart_level()

func _on_menu_pressed() -> void:
    LevelManager.goto_main_menu()
```

- [ ] **Step 2: Create menu scenes**

For each, create Control root scene with VBoxContainer centered on screen.

`main_menu.tscn`: Logo Label "SCI-FI RUNNER" + Play Button + Credits Button + Quit Button.
`pause_menu.tscn`: Semi-transparent background + "PAUSED" label + Resume + Menu buttons.
`level_complete.tscn`: "LEVEL COMPLETE" label + ScoreLabel + Next Level + Menu buttons.
`game_over.tscn`: "GAME OVER" label + ScoreLabel + Retry + Menu buttons.
`credits.tscn`: Credits text + Back button that calls `LevelManager.goto_main_menu()`.

Connect each Button's `pressed` signal to the corresponding function.

- [ ] **Step 3: Set main scene in project.godot**

```ini
[application]
config/name="platform"
run/main_scene="res://scenes/game/ui/main_menu.tscn"
```

- [ ] **Step 4: Test full flow**

Run project. Main menu appears. Play → Level 1 loads. Die → Game Over screen. Retry → Level 1 reloads. Escape → Pause menu. Resume → game continues.

- [ ] **Step 5: Commit**

```bash
git add scripts/ui/ scenes/game/ui/ project.godot
git commit -m "feat: menu screens and full game flow"
```

---

## Task 12: Level Editor (Standalone)

**Files:**
- Create: `scripts/editor/level_editor.gd`
- Create: `scenes/editor/level_editor.tscn`

- [ ] **Step 1: Design editor scene structure**

```
Control "LevelEditor" (full screen)
├── HBoxContainer (full width)
│   ├── VBoxContainer "Palette" (width 160)
│   │   ├── Label "TILES"
│   │   ├── GridContainer "TileGrid" — clickable tile buttons
│   │   ├── Label "SPAWNS"
│   │   ├── OptionButton "SpawnType"
│   │   └── Label "TOOL"
│   │       └── HBoxContainer
│   │           ├── Button "PaintBtn" (text "Paint")
│   │           ├── Button "SpawnBtn" (text "Spawn")
│   │           └── Button "EraseBtn" (text "Erase")
│   └── SubViewportContainer "ViewportContainer" (expand)
│       └── SubViewport
│           └── Node2D "EditorWorld"
│               ├── TileMap "TileMap"
│               └── Node2D "SpawnMarkers"
├── HBoxContainer "Toolbar" (bottom, height 40)
│   ├── Button "SaveBtn" (text "Save JSON")
│   ├── Button "LoadBtn" (text "Load JSON")
│   ├── Button "TestBtn" (text "Test Level")
│   ├── Button "NewBtn" (text "New")
│   └── Label "StatusLabel"
```

- [ ] **Step 2: Write `scripts/editor/level_editor.gd`**

```gdscript
extends Control

enum Tool { PAINT, SPAWN, ERASE }

@onready var tile_map: TileMap = $HBox/ViewportContainer/Viewport/EditorWorld/TileMap
@onready var spawn_markers: Node2D = $HBox/ViewportContainer/Viewport/EditorWorld/SpawnMarkers
@onready var spawn_type_option: OptionButton = $HBox/Palette/SpawnType
@onready var status_label: Label = $Toolbar/StatusLabel
@onready var viewport_container: SubViewportContainer = $HBox/ViewportContainer

const TILE_SIZE: int = 32
const SPAWN_TYPES: Array = ["robot", "turret", "drone", "health_pack", "ammo_box", "keycard", "trap_laser", "trap_spike", "player_start", "exit"]
const SPAWN_COLORS: Dictionary = {
    "robot": Color.RED, "turret": Color.ORANGE_RED, "drone": Color.ORANGE,
    "health_pack": Color.GREEN, "ammo_box": Color.CYAN, "keycard": Color.YELLOW,
    "trap_laser": Color.PURPLE, "trap_spike": Color.DARK_ORANGE,
    "player_start": Color.BLUE, "exit": Color.WHITE
}

var current_tool: Tool = Tool.PAINT
var current_tile_id: int = 0
var current_json_path: String = ""
var _spawn_data: Array = []
var _player_start: Dictionary = {"x": 1, "y": 8}
var _exit_pos: Dictionary = {"x": 28, "y": 8}
var _camera: Camera2D

func _ready() -> void:
    for type in SPAWN_TYPES:
        spawn_type_option.add_item(type)
    _setup_camera()
    _setup_tile_palette()

func _setup_camera() -> void:
    _camera = Camera2D.new()
    $HBox/ViewportContainer/Viewport/EditorWorld.add_child(_camera)
    _camera.make_current()

func _setup_tile_palette() -> void:
    var grid: GridContainer = $HBox/Palette/TileGrid
    for i in range(8):
        var btn: Button = Button.new()
        btn.text = str(i)
        btn.custom_minimum_size = Vector2(32, 32)
        btn.pressed.connect(func(): current_tile_id = i; current_tool = Tool.PAINT)
        grid.add_child(btn)

func _input(event: InputEvent) -> void:
    if not event is InputEventMouseButton and not event is InputEventMouseMotion:
        return
    var local_pos: Vector2 = viewport_container.get_local_mouse_position()
    var viewport_size: Vector2 = viewport_container.size
    if local_pos.x < 0 or local_pos.y < 0 or local_pos.x > viewport_size.x or local_pos.y > viewport_size.y:
        return

    var world_pos: Vector2 = (local_pos / viewport_size) * $HBox/ViewportContainer/Viewport.size
    var tile_coord: Vector2i = Vector2i(int(world_pos.x / TILE_SIZE), int(world_pos.y / TILE_SIZE))

    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _apply_tool(tile_coord, world_pos)
    elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
        _apply_tool(tile_coord, world_pos)

func _apply_tool(tile_coord: Vector2i, world_pos: Vector2) -> void:
    match current_tool:
        Tool.PAINT:
            tile_map.set_cell(0, tile_coord, current_tile_id, Vector2i(0, 0))
        Tool.ERASE:
            tile_map.erase_cell(0, tile_coord)
            _remove_spawn_at(tile_coord)
        Tool.SPAWN:
            _place_spawn(tile_coord)

func _place_spawn(tile_coord: Vector2i) -> void:
    var type: String = SPAWN_TYPES[spawn_type_option.selected]
    if type == "player_start":
        _player_start = {"x": tile_coord.x, "y": tile_coord.y}
    elif type == "exit":
        _exit_pos = {"x": tile_coord.x, "y": tile_coord.y}
    else:
        _remove_spawn_at(tile_coord)
        _spawn_data.append({"type": type, "x": tile_coord.x, "y": tile_coord.y})
    _refresh_spawn_markers()

func _remove_spawn_at(tile_coord: Vector2i) -> void:
    _spawn_data = _spawn_data.filter(func(s): return not (s["x"] == tile_coord.x and s["y"] == tile_coord.y))

func _refresh_spawn_markers() -> void:
    for child in spawn_markers.get_children():
        child.queue_free()
    for spawn in _spawn_data:
        var marker: ColorRect = ColorRect.new()
        marker.color = SPAWN_COLORS.get(spawn["type"], Color.WHITE)
        marker.size = Vector2(TILE_SIZE - 2, TILE_SIZE - 2)
        marker.position = Vector2(spawn["x"] * TILE_SIZE + 1, spawn["y"] * TILE_SIZE + 1)
        spawn_markers.add_child(marker)
    # Player start
    var ps_marker: ColorRect = ColorRect.new()
    ps_marker.color = Color.BLUE
    ps_marker.size = Vector2(TILE_SIZE - 2, TILE_SIZE - 2)
    ps_marker.position = Vector2(_player_start["x"] * TILE_SIZE + 1, _player_start["y"] * TILE_SIZE + 1)
    spawn_markers.add_child(ps_marker)
    # Exit
    var ex_marker: ColorRect = ColorRect.new()
    ex_marker.color = Color.WHITE
    ex_marker.size = Vector2(TILE_SIZE - 2, TILE_SIZE - 2)
    ex_marker.position = Vector2(_exit_pos["x"] * TILE_SIZE + 1, _exit_pos["y"] * TILE_SIZE + 1)
    spawn_markers.add_child(ex_marker)

func _on_save_pressed() -> void:
    if current_json_path.is_empty():
        current_json_path = "res://resources/levels/level_new.json"
    _save_json(current_json_path)
    status_label.text = "Saved: " + current_json_path

func _save_json(path: String) -> void:
    var cells: Array = []
    for cell in tile_map.get_used_cells(0):
        var src: int = tile_map.get_cell_source_id(0, cell)
        cells.append([src, cell.x, cell.y])
    var data: Dictionary = {
        "tilemap": cells,
        "spawns": _spawn_data,
        "player_start": _player_start,
        "exit": _exit_pos
    }
    var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    file.store_string(JSON.stringify(data, "\t"))
    file.close()

func _on_load_pressed() -> void:
    # Simple: load last saved or default
    var path: String = current_json_path if not current_json_path.is_empty() else "res://resources/levels/level_1.json"
    _load_json(path)
    status_label.text = "Loaded: " + path

func _load_json(path: String) -> void:
    var file: FileAccess = FileAccess.open(path, FileAccess.READ)
    if file == null:
        status_label.text = "File not found: " + path
        return
    var json: JSON = JSON.new()
    json.parse(file.get_as_text())
    file.close()
    var data: Dictionary = json.get_data()
    current_json_path = path
    tile_map.clear()
    for entry in data.get("tilemap", []):
        tile_map.set_cell(0, Vector2i(entry[1], entry[2]), entry[0], Vector2i(0,0))
    _spawn_data = data.get("spawns", [])
    _player_start = data.get("player_start", {"x": 1, "y": 8})
    _exit_pos = data.get("exit", {"x": 28, "y": 8})
    _refresh_spawn_markers()

func _on_test_pressed() -> void:
    _save_json("res://resources/levels/test_level.json")
    GameState.test_level_path = "res://resources/levels/test_level.json"
    get_tree().change_scene_to_file("res://scenes/game/levels/level_1.tscn")

func _on_new_pressed() -> void:
    tile_map.clear()
    _spawn_data.clear()
    _player_start = {"x": 1, "y": 8}
    _exit_pos = {"x": 28, "y": 8}
    current_json_path = ""
    _refresh_spawn_markers()
    status_label.text = "New level"

func _on_paint_btn_pressed() -> void:
    current_tool = Tool.PAINT

func _on_spawn_btn_pressed() -> void:
    current_tool = Tool.SPAWN

func _on_erase_btn_pressed() -> void:
    current_tool = Tool.ERASE
```

- [ ] **Step 3: Create `scenes/editor/level_editor.tscn`**

Build the scene tree described in Step 1 in the Godot editor.
Assign `scripts/editor/level_editor.gd` to root.
Connect buttons:
- SaveBtn.pressed → `_on_save_pressed`
- LoadBtn.pressed → `_on_load_pressed`
- TestBtn.pressed → `_on_test_pressed`
- NewBtn.pressed → `_on_new_pressed`
- PaintBtn.pressed → `_on_paint_btn_pressed`
- SpawnBtn.pressed → `_on_spawn_btn_pressed`
- EraseBtn.pressed → `_on_erase_btn_pressed`

Assign same TileSet as game levels to editor's TileMap.

- [ ] **Step 4: Test editor**

Open Godot, run `scenes/editor/level_editor.tscn` directly (Scene → Run Current Scene or F6).
- Click tiles in palette → paint on grid
- Switch to Spawn tool → place robot
- Save JSON → check `resources/levels/level_new.json` exists
- Test button → loads level_1.tscn with test level

- [ ] **Step 5: Commit**

```bash
git add scripts/editor/ scenes/editor/
git commit -m "feat: standalone level editor with save/load/test"
```

---

## Task 13: Audio & Particle Effects

**Files:**
- Create: `scripts/sfx_manager.gd`
- Modify: `scripts/player.gd`, `scripts/enemy_base.gd`, `scripts/enemies/turret.gd`

- [ ] **Step 1: Write `scripts/sfx_manager.gd`**

```gdscript
extends Node

@export var shoot_sound: AudioStream
@export var jump_sound: AudioStream
@export var hit_sound: AudioStream
@export var pickup_sound: AudioStream
@export var death_sound: AudioStream
@export var keycard_sound: AudioStream

var _bus: int = AudioServer.get_bus_index("Master")

func play(sound: AudioStream, volume_db: float = 0.0) -> void:
    if sound == null:
        return
    var player: AudioStreamPlayer = AudioStreamPlayer.new()
    add_child(player)
    player.stream = sound
    player.volume_db = volume_db
    player.bus = "Master"
    player.play()
    player.finished.connect(player.queue_free)

func play_shoot() -> void: play(shoot_sound)
func play_jump() -> void: play(jump_sound)
func play_hit() -> void: play(hit_sound, -4.0)
func play_pickup() -> void: play(pickup_sound)
func play_death() -> void: play(death_sound)
func play_keycard() -> void: play(keycard_sound)
```

Add `SFXManager` as autoload in project.godot.

- [ ] **Step 2: Wire SFX calls**

In `player.gd`:
- `_shoot()`: add `SFXManager.play_shoot()`
- `jump`: add `SFXManager.play_jump()` when `jump_velocity` applied
- `_die()`: add `SFXManager.play_death()`

In `enemy_base.gd`:
- `take_damage()`: add `SFXManager.play_hit()`

In each pickup script `_on_body_entered`:
- `SFXManager.play_pickup()`

In `keycard.gd`:
- `SFXManager.play_keycard()`

- [ ] **Step 3: Add enemy death particles**

In `enemy_base.gd`, replace the tween in `_die()` with:
```gdscript
func _die() -> void:
    state = State.DEAD
    GameState.add_score(score_value)
    set_physics_process(false)
    # Spawn particle burst
    var particles: CPUParticles2D = CPUParticles2D.new()
    get_parent().add_child(particles)
    particles.global_position = global_position
    particles.emitting = true
    particles.one_shot = true
    particles.explosiveness = 1.0
    particles.amount = 16
    particles.lifetime = 0.5
    particles.initial_velocity_min = 80.0
    particles.initial_velocity_max = 160.0
    particles.color = Color(1.0, 0.5, 0.1)
    get_tree().create_timer(0.6).timeout.connect(particles.queue_free)
    SFXManager.play_hit()
    var tween: Tween = create_tween()
    tween.tween_property(self, "modulate:a", 0.0, 0.3)
    tween.tween_callback(queue_free)
```

- [ ] **Step 4: Assign SFX assets**

Open Godot, select SFXManager autoload node in the scene, assign `.ogg` or `.wav` files from `assets/sounds/` to each export slot.

- [ ] **Step 5: Commit**

```bash
git add scripts/sfx_manager.gd scripts/player.gd scripts/enemy_base.gd scripts/enemies/turret.gd scripts/pickups/
git commit -m "feat: audio SFX and enemy death particles"
```

---

## Task 14: Design Doc + Final Commit

**Files:**
- Create: `docs/superpowers/specs/2026-05-02-platformer-scifi-design.md`

- [ ] **Step 1: Write design doc**

Copy the content from `/home/jm/.claude/plans/vorrei-creare-un-gioco-tingly-mountain.md` (approved design) into `docs/superpowers/specs/2026-05-02-platformer-scifi-design.md`.

- [ ] **Step 2: Final commit**

```bash
git add docs/
git commit -m "docs: design spec for sci-fi platformer"
```

---

## Verification Checklist

Run all checks before considering implementation complete:

1. `godot --scene scenes/game/ui/main_menu.tscn` — main menu appears
2. Click Play → Level 1 loads, player spawns
3. A/D moves player, Space jumps, Z shoots bullet
4. Bullet hits robot → robot takes damage, dies at 0 HP, score increases
5. Walk into robot → take damage → HP bar segments decrease
6. Stomp robot (fall on top) → bounce up, robot takes 50 damage
7. Collect AmmoBox → ammo count increases
8. Collect HealthPack → HP segment restored
9. Collect KeyCard → icon turns green
10. Walk to exit WITHOUT keycard → nothing happens
11. Walk to exit WITH keycard → LevelComplete screen
12. Level 2: traps deal damage, more vertical layout works
13. Level 3: drones appear, platform hopping works
14. Die (HP → 0) → GameOver screen
15. Retry → level restarts with full HP/ammo
16. Complete level 3 → Credits screen
17. `godot --scene scenes/editor/level_editor.tscn` → editor opens standalone
18. Paint tiles, place spawns, Save JSON, Load JSON round-trips correctly
19. Test button → loads level with custom data
20. Escape in gameplay → pause menu → Resume resumes, Menu goes to MainMenu
