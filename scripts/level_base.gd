extends Node2D

@export var level_json: String = "res://resources/levels/level_1.json"

@onready var tilemap: TileMap = $TileMap
@onready var spawns: Node2D = $Spawns
@onready var player: CharacterBody2D = $Player
@onready var exit_area: Area2D = $Exit
@onready var level_loader: Node = $LevelLoader

func _ready() -> void:
	var json_path: String = GameState.test_level_path if not GameState.test_level_path.is_empty() else level_json
	level_loader.load_from_json(json_path, tilemap, spawns, player, exit_area)
	exit_area.body_entered.connect(_on_exit_entered)
	var hud: Node = load("res://scenes/game/ui/hud.tscn").instantiate()
	add_child(hud)
	_clamp_camera()

func _clamp_camera() -> void:
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam == null:
		return
	var rect: Rect2i = tilemap.get_used_rect()
	const TS: int = 32
	cam.limit_left   = rect.position.x * TS
	cam.limit_top    = rect.position.y * TS - 64
	cam.limit_right  = (rect.position.x + rect.size.x) * TS
	cam.limit_bottom = (rect.position.y + rect.size.y) * TS + 64

func _on_exit_entered(body: Node) -> void:
	if body.is_in_group("player") and GameState.keycard:
		get_tree().change_scene_to_file.call_deferred("res://scenes/game/ui/level_complete.tscn")
