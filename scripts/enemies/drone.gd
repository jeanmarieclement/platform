extends EnemyBase

@export var fly_speed: float = 120.0
@export var hover_height: float = 80.0

func _ready() -> void:
	super._ready()
	max_hp = 30
	hp = max_hp
	detection_range = 300.0
	attack_range = 60.0
	chase_speed = 120.0
	score_value = 200
	set_physics_process(false)
	set_process(true)

func _process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_instance_valid(_player):
		_player = null
		_find_player()
		return
	_update_state()
	_process_state(delta)

func _process_state(delta: float) -> void:
	match state:
		State.PATROL:
			_patrol_fly(delta)
		State.CHASE, State.ATTACK:
			_chase_fly(delta)

func _patrol_fly(delta: float) -> void:
	global_position.x += patrol_dir * fly_speed * delta
	if randf() < 0.005:
		patrol_dir *= -1
	_flip_to_direction(patrol_dir)

func _chase_fly(delta: float) -> void:
	var target: Vector2 = _player.global_position + Vector2(0, -hover_height)
	if state == State.ATTACK:
		target = _player.global_position
	global_position = global_position.move_toward(target, chase_speed * delta)
	_flip_to_direction(sign(_player.global_position.x - global_position.x))

func take_damage(amount: int) -> void:
	if state == State.DEAD:
		return
	hp -= amount
	if hp <= 0:
		_die()

func _die() -> void:
	state = State.DEAD
	GameState.add_score(score_value)
	set_process(false)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)
