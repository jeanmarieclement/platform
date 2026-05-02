class_name EnemyBase
extends CharacterBody2D

enum State { PATROL, CHASE, ATTACK, DEAD }

@export var max_hp: int = 50
@export var patrol_speed: float = 80.0
@export var chase_speed: float = 150.0
@export var detection_range: float = 250.0
@export var attack_range: float = 200.0
@export var score_value: int = 100

var hp: int
var state: State = State.PATROL
var patrol_dir: float = 1.0
var _player: Node2D = null
var _sprite: AnimatedSprite2D = null

const GRAVITY: float = 900.0

func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_sprite = get_node_or_null("AnimatedSprite2D")
	_find_player()

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0]

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	_update_state()
	_process_state(delta)
	move_and_slide()

func _update_state() -> void:
	if _player == null:
		_find_player()
		return
	var dist: float = global_position.distance_to(_player.global_position)
	match state:
		State.PATROL:
			if dist <= detection_range:
				state = State.CHASE
		State.CHASE:
			if dist > detection_range * 1.2:
				state = State.PATROL
			elif dist <= attack_range:
				state = State.ATTACK
		State.ATTACK:
			if dist > attack_range * 1.2:
				state = State.CHASE

func _process_state(_delta: float) -> void:
	pass

func take_damage(amount: int) -> void:
	if state == State.DEAD:
		return
	hp -= amount
	if hp <= 0:
		_die()

func _die() -> void:
	state = State.DEAD
	GameState.add_score(score_value)
	set_physics_process(false)
	SFXManager.play_hit()
	var particles: CPUParticles2D = CPUParticles2D.new()
	get_parent().add_child(particles)
	particles.global_position = global_position
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 16
	particles.lifetime = 0.5
	particles.initial_velocity_min = 80.0
	particles.initial_velocity_max = 160.0
	particles.color = Color(1.0, 0.5, 0.1)
	get_tree().create_timer(0.6).timeout.connect(particles.queue_free)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)

func _flip_to_direction(dir: float) -> void:
	if _sprite:
		_sprite.flip_h = dir < 0
