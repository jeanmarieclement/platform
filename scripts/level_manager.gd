extends Node

const LEVEL_PATHS: Dictionary = {
	1: "res://scenes/game/levels/level_1.tscn",
	2: "res://scenes/game/levels/level_2.tscn",
	3: "res://scenes/game/levels/level_3.tscn",
}

func load_level(level_num: int) -> void:
	GameState.current_level = level_num
	GameState.reset()
	GameState.test_level_path = ""
	var path: String = LEVEL_PATHS.get(level_num, "")
	if path.is_empty():
		push_error("No scene for level %d" % level_num)
		return
	get_tree().change_scene_to_file(path)

func next_level() -> void:
	var next: int = GameState.current_level + 1
	if not LEVEL_PATHS.has(next):
		get_tree().change_scene_to_file("res://scenes/game/ui/credits.tscn")
	else:
		load_level(next)

func restart_level() -> void:
	load_level(GameState.current_level)

func goto_main_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/game/ui/main_menu.tscn")
