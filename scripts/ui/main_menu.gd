extends Control

func _on_play_pressed() -> void:
	LevelManager.load_level(1)

func _on_credits_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game/ui/credits.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
