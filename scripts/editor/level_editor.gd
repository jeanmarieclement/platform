# scripts/editor/level_editor.gd
extends Control

enum Tool { PAINT, SPAWN, ERASE }

@onready var tile_map: TileMap = $HBox/ViewportContainer/Viewport/EditorWorld/TileMap
@onready var spawn_markers: Node2D = $HBox/ViewportContainer/Viewport/EditorWorld/SpawnMarkers
@onready var spawn_type_option: OptionButton = $HBox/Palette/SpawnType
@onready var status_label: Label = $Toolbar/StatusLabel
@onready var viewport_container: SubViewportContainer = $HBox/ViewportContainer

const TILE_SIZE: int = 32
const SPAWN_TYPES: Array[String] = ["robot", "turret", "drone", "health_pack", "ammo_box", "keycard", "trap_laser", "trap_spike", "player_start", "exit"]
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

func _ready() -> void:
	for type in SPAWN_TYPES:
		spawn_type_option.add_item(type)
	_setup_tile_palette()

func _setup_tile_palette() -> void:
	var grid: GridContainer = $HBox/Palette/TileGrid
	for i in range(8):
		var btn: Button = Button.new()
		btn.text = str(i)
		btn.custom_minimum_size = Vector2(32, 32)
		btn.pressed.connect(func(): current_tile_id = i; current_tool = Tool.PAINT)
		grid.add_child(btn)

func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	var local_pos: Vector2 = viewport_container.get_local_mouse_position()
	var viewport_size: Vector2 = viewport_container.size
	if local_pos.x < 0 or local_pos.y < 0 or local_pos.x > viewport_size.x or local_pos.y > viewport_size.y:
		return
	var world_pos: Vector2 = (local_pos / viewport_size) * $HBox/ViewportContainer/Viewport.size
	var tile_coord: Vector2i = Vector2i(int(world_pos.x / TILE_SIZE), int(world_pos.y / TILE_SIZE))
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_apply_tool(tile_coord)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_apply_tool(tile_coord)

func _apply_tool(tile_coord: Vector2i) -> void:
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
	var ps_marker: ColorRect = ColorRect.new()
	ps_marker.color = Color.BLUE
	ps_marker.size = Vector2(TILE_SIZE - 2, TILE_SIZE - 2)
	ps_marker.position = Vector2(_player_start["x"] * TILE_SIZE + 1, _player_start["y"] * TILE_SIZE + 1)
	spawn_markers.add_child(ps_marker)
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
	if file == null:
		status_label.text = "Error: cannot write " + path
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func _on_load_pressed() -> void:
	var path: String = current_json_path if not current_json_path.is_empty() else "res://resources/levels/level_1.json"
	_load_json(path)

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
		tile_map.set_cell(0, Vector2i(entry[1], entry[2]), entry[0], Vector2i(0, 0))
	_spawn_data = data.get("spawns", [])
	_player_start = data.get("player_start", {"x": 1, "y": 8})
	_exit_pos = data.get("exit", {"x": 28, "y": 8})
	_refresh_spawn_markers()
	status_label.text = "Loaded: " + path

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
