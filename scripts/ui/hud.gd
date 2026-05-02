extends CanvasLayer

@onready var hp_bar: HBoxContainer = $MarginContainer/VBox/HPBar
@onready var ammo_label: Label = $MarginContainer/VBox/BottomRow/AmmoLabel
@onready var score_label: Label = $ScoreLabel
@onready var keycard_icon: ColorRect = $MarginContainer/VBox/BottomRow/KeycardIcon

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
	keycard_icon.color = Color.GREEN if GameState.keycard else Color(0.5, 0.5, 0.5)

func _on_hp_changed(hp: int) -> void:
	var segments: Array = hp_bar.get_children()
	for i in range(segments.size()):
		var threshold: int = (i + 1) * GameState.HP_SEGMENT
		segments[i].modulate = segment_full_color if hp >= threshold else segment_empty_color

func _on_ammo_changed(ammo: int) -> void:
	ammo_label.text = "AMMO: %d" % ammo

func _on_score_changed(score: int) -> void:
	score_label.text = "%07d" % score

func _on_keycard_collected() -> void:
	keycard_icon.color = Color.GREEN
