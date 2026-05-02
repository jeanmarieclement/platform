extends "res://scripts/enemy_base.gd"

@export var bullet_scene: PackedScene
@export var shoot_cooldown: float = 2.0

var _shoot_timer: float = 0.0

func _ready() -> void:
	super._ready()
	max_hp = 50
	hp = max_hp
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
	if is_on_wall():
		patrol_dir *= -1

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
