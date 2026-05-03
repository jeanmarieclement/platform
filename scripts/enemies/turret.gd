extends CharacterBody2D

@export var max_hp: int = 80
@export var shoot_interval: float = 2.5
@export var detection_range: float = 300.0
@export var bullet_scene: PackedScene
@export var score_value: int = 200

var hp: int
var _shoot_timer: float = 0.0
var _player: Node2D = null
var _dead: bool = false

func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_shoot_timer = shoot_interval
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0]

func _physics_process(_delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()

func _process(delta: float) -> void:
	if _dead:
		return
	if not is_instance_valid(_player):
		_player = null
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player = players[0]
		return
	var dist: float = global_position.distance_to(_player.global_position)
	if dist > detection_range:
		return
	_shoot_timer -= delta
	if _shoot_timer <= 0:
		_shoot()
		_shoot_timer = shoot_interval

func _shoot() -> void:
	if bullet_scene == null:
		return
	var bullet: Node2D = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	var dir: Vector2 = (_player.global_position - global_position).normalized()
	bullet.global_position = global_position + dir * 20.0
	bullet.set_direction(dir)
	bullet.damage = 20

func take_damage(amount: int) -> void:
	if _dead:
		return
	hp -= amount
	if hp <= 0:
		SFXManager.play_hit()
		_die()

func _die() -> void:
	_dead = true
	GameState.add_score(score_value)
	set_physics_process(false)
	set_process(false)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)
