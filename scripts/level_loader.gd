# scripts/level_loader.gd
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

	tilemap.clear()
	for entry in data.get("tilemap", []):
		var source_id: int = entry[0]
		var tx: int = entry[1]
		var ty: int = entry[2]
		tilemap.set_cell(0, Vector2i(tx, ty), source_id, Vector2i(0, 0))

	for child in spawn_root.get_children():
		child.queue_free()

	for spawn in data.get("spawns", []):
		var type: String = spawn["type"]
		var world_pos: Vector2 = Vector2(spawn["x"], spawn["y"]) * TILE_SIZE + Vector2(TILE_SIZE / 2.0, 0)
		_spawn_entity(type, world_pos, spawn_root)

	var ps: Dictionary = data.get("player_start", {"x": 1, "y": 8})
	player.global_position = Vector2(ps["x"], ps["y"]) * TILE_SIZE + Vector2(TILE_SIZE / 2.0, 0)

	var ex: Dictionary = data.get("exit", {"x": 28, "y": 8})
	exit_node.global_position = Vector2(ex["x"], ex["y"]) * TILE_SIZE + Vector2(TILE_SIZE / 2.0, 0)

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
