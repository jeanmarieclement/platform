extends Node

@export var shoot_sound: AudioStream
@export var jump_sound: AudioStream
@export var hit_sound: AudioStream
@export var pickup_sound: AudioStream
@export var death_sound: AudioStream
@export var keycard_sound: AudioStream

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
