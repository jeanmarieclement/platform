extends Control

@onready var score_label: Label = $VBox/ScoreLabel

func _ready() -> void:
	score_label.text = "Score: %d" % GameState.score

func _on_retry_pressed() -> void:
	LevelManager.restart_level()

func _on_menu_pressed() -> void:
	LevelManager.goto_main_menu()
