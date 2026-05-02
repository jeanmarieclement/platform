# Platformer 2D Sci-Fi — Piano di implementazione

## Context

Costruire un platformer 2D in stile DOS ispirato a classici anni '90, tema sci-fi,
in Godot 4.6. Il progetto (`/home/jm/Progetti/platform`) è già inizializzato come
progetto Godot vuoto (Mobile renderer). Meccaniche: salto su nemici + sparo + raccolta oggetti.
3 livelli iniziali + editor livelli separato per espansioni future.

---

## Design approvato

### Struttura progetto

```
platform/
├── scenes/
│   ├── game/
│   │   ├── main.tscn
│   │   ├── player.tscn
│   │   ├── enemies/           # drone.tscn, robot.tscn, turret.tscn
│   │   ├── levels/            # level_1.tscn, level_2.tscn, level_3.tscn
│   │   ├── pickups/           # health_pack.tscn, ammo_box.tscn, keycard.tscn
│   │   └── ui/                # hud.tscn, main_menu.tscn, pause_menu.tscn,
│   │                          #  level_complete.tscn, game_over.tscn
│   └── editor/
│       └── level_editor.tscn
├── scripts/
│   ├── player.gd
│   ├── enemy_base.gd
│   ├── enemies/               # drone.gd, robot.gd, turret.gd
│   ├── pickups/               # health_pack.gd, ammo_box.gd, keycard.gd
│   ├── game_state.gd          # Autoload
│   ├── level_manager.gd       # Autoload
│   └── editor/
│       └── level_editor.gd
├── assets/
│   ├── sprites/               # da Kenney.nl "Sci-Fi Platformer" (CC0)
│   ├── sounds/                # da freesound.org
│   └── tilesets/
└── resources/
    ├── tilesets/sci_fi.tres
    └── levels/                # level_1.json, level_2.json, level_3.json
```

### Player

- `CharacterBody2D` con movimento run + singolo salto
- Sparo orizzontale, munizioni limitate (ricarica da AmmoBox)
- Stomp: `Area2D` sotto piedi → danno nemico + rimbalzo se player cade su nemico
- HP: 3 segmenti da 33hp, nessun sistema vite
- Morte → respawn a `player_start` del livello (no mid-level checkpoint in v1)

### Nemici

Classe base `EnemyBase.gd` con state machine: `IDLE → PATROL → CHASE → ATTACK → DEAD`

| Tipo | Livelli | Comportamento |
|------|---------|---------------|
| `RobotEnemy` | 1, 2, 3 | a terra, pattuglia, spara in range |
| `TurretEnemy` | 1, 2, 3 | statica, spara a intervalli fissi |
| `DroneEnemy` | 3 only | vola, pattuglia orizzontale, si abbassa verso player |

### Pickup

- `HealthPack` — +33hp (1 segmento)
- `AmmoBox` — +15 colpi
- `KeyCard` — obbligatorio, sblocca uscita livello

### Livelli

- **Livello 1**: laboratorio, Robot + Torrete, orizzontale semplice
- **Livello 2**: impianto industriale, Robot + Torrette, più verticale + trappole (laser/spine)
- **Livello 3**: spazio esterno, Robot + Torrette + Drone, design a piattaforme sospese

Formato JSON livello:
```json
{
  "tilemap": [[tile_id, x, y], ...],
  "spawns": [
    {"type": "robot", "x": 5, "y": 3},
    {"type": "keycard", "x": 12, "y": 2},
    {"type": "trap_laser", "x": 8, "y": 6},
    {"type": "trap_spike", "x": 10, "y": 9}
  ],
  "player_start": {"x": 1, "y": 8},
  "exit": {"x": 28, "y": 2}
}
```

### Editor livelli (standalone)

- Scena separata `level_editor.tscn`, lanciabile indipendentemente
- Griglia TileMap cliccabile
- Palette tile a sinistra
- Toolbar: tile / spawn / cancella
- Panel spawn: tipo (enemy / pickup / trap / start / exit) poi click su cella
- Bottoni: Salva JSON, Carica JSON, Test (scrive livello in `resources/levels/test.json`, lancia main.tscn che legge `GameState.test_level_path`)

### UI & Game Flow

```
MainMenu → Livello 1 → LevelComplete → Livello 2 → LevelComplete → Livello 3 → Credits
                ↓
           GameOver → MainMenu
```

HUD: barra HP (3 segmenti), contatore munizioni, score, icona KeyCard

**Autoloads:**
- `GameState` — HP, score, munizioni, livello attivo, keycard raccolta
- `LevelManager` — carica scena livello, fade transition, respawn

---

## Passi di implementazione

### Step 1 — Setup asset e progetto
- Scaricare Kenney "Sci-Fi Platformer" pack (kenney.nl/assets/sci-fi-platformer)
- Importare sprite e tileset in `assets/`
- Configurare TileSet `resources/tilesets/sci_fi.tres` con collision shapes
- Aggiungere autoloads `GameState` e `LevelManager` in project.godot

### Step 2 — Player
- Creare `scenes/game/player.tscn` con `CharacterBody2D`
- Scrivere `scripts/player.gd`: movimento, salto, sparo, stomp
- Aggiungere `Area2D` stomp detector sotto player
- HUD provisorio per testare HP e munizioni

### Step 3 — Nemici
- Scrivere `scripts/enemy_base.gd` con state machine
- Creare `robot.tscn` + `scripts/enemies/robot.gd`
- Creare `turret.tscn` + `scripts/enemies/turret.gd`
- Creare `drone.tscn` + `scripts/enemies/drone.gd`
- Testare stomp su robot, sparo su tutti

### Step 4 — Pickup
- Creare `health_pack.tscn`, `ammo_box.tscn`, `keycard.tscn`
- Script raccolta con `Area2D` e segnale a `GameState`

### Step 5 — Livello 1
- Creare `scenes/game/levels/level_1.tscn` con TileMap
- Posizionare manualmente player start, nemici, pickup, exit
- Collegare `LevelManager` per load/transition
- Testare loop completo: start → keycard → exit → LevelComplete

### Step 6 — UI completa
- `hud.tscn`: HP bar, ammo counter, score, keycard icon
- `main_menu.tscn`: Play, Credits, Quit
- `pause_menu.tscn`: Resume, Menu
- `level_complete.tscn`: score + prossimo livello
- `game_over.tscn`: score + Riprova / Menu

### Step 7 — Livelli 2 e 3
- Creare level_2.tscn (verticale + trappole laser/spine)
- Creare level_3.tscn (piattaforme sospese + drone)
- Testare progressione completa 1→2→3→Credits

### Step 8 — Editor livelli standalone
- Creare `scenes/editor/level_editor.tscn`
- Implementare `scripts/editor/level_editor.gd`
- Palette tile, toolbar, panel spawn
- Save/Load JSON, bottone Test

### Step 9 — Audio & polish
- Aggiungere SFX: sparo, stomp, danno, raccolta pickup, morte
- Musica loop per ogni livello (freesound.org o royalty-free)
- Particelle: esplosione nemico, muzzle flash, raccolta item

### Step 10 — Spec design doc
- Scrivere `docs/superpowers/specs/2026-05-02-platformer-scifi-design.md`
- Commit

---

## Asset da scaricare

| Asset | Fonte | Licenza |
|-------|-------|---------|
| Sci-Fi Platformer sprites + tiles | kenney.nl/assets/sci-fi-platformer | CC0 |
| SFX (sparo, salto, danno) | freesound.org | CC0/CC-BY |
| Musica loops | freesound.org / opengameart.org | CC0 |

---

## Verifica end-to-end

1. `godot --scene scenes/game/main.tscn` — avvia gioco dal menu
2. Gioca livello 1: raccogli keycard, raggiungi exit → schermata LevelComplete
3. Stomp su robot → rimbalzo + danno nemico
4. Spara su torretta → nemico muore
5. Subisci danno → HP bar si riduce; raggiungi 0 → GameOver
6. Livello 3: drone appare, robot e torrette presenti
7. `godot --scene scenes/editor/level_editor.tscn` — editor si apre standalone
8. Dipingi tile, piazza spawn, salva JSON, premi Test → gioco carica livello
9. Progressione 1→2→3→Credits funziona senza crash
