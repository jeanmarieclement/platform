extends CharacterBody2D

@export var speed: float = 200.0
@export var jump_velocity: float = -420.0
@export var bullet_scene: PackedScene

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var stomp_area: Area2D = $StompArea
@onready var shoot_point: Marker2D = $ShootPoint

const GRAVITY: float = 900.0
const STOMP_BOUNCE: float = -280.0

var facing_right: bool = true
var _shoot_cooldown: float = 0.0
const SHOOT_COOLDOWN: float = 0.3
var _dying: bool = false

func _ready() -> void:
	add_to_group("player")
	assert(stomp_area != null, "Player: StompArea node missing")
	assert(shoot_point != null, "Player: ShootPoint node missing")
	stomp_area.body_entered.connect(_on_stomp_body_entered)

func _physics_process(delta: float) -> void:
	_shoot_cooldown -= delta

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var direction: float = Input.get_axis("move_left", "move_right")

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		SFXManager.play_jump()

	velocity.x = direction * speed if direction != 0 else move_toward(velocity.x, 0, speed * 2)

	if direction != 0:
		facing_right = direction > 0
		sprite.flip_h = not facing_right

	if Input.is_action_just_pressed("shoot") and _shoot_cooldown <= 0:
		_shoot()

	if Input.is_action_just_pressed("ui_cancel"):
		_pause()

	_update_animation(direction)
	move_and_slide()

	if not _dying and GameState.is_dead():
		_dying = true
		_die()

func _update_animation(direction: float) -> void:
	if not is_on_floor():
		sprite.play("jump")
	elif direction != 0:
		sprite.play("run")
	else:
		sprite.play("idle")

func _shoot() -> void:
	if bullet_scene == null or shoot_point == null:
		return
	if not GameState.use_ammo():
		return
	_shoot_cooldown = SHOOT_COOLDOWN
	SFXManager.play_shoot()
	var bullet: Node2D = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = shoot_point.global_position
	bullet.set_direction(Vector2.RIGHT if facing_right else Vector2.LEFT)

func _pause() -> void:
	var pause_scene: PackedScene = load("res://scenes/game/ui/pause_menu.tscn")
	if pause_scene == null:
		return
	var pause_menu: Node = pause_scene.instantiate()
	get_tree().root.add_child(pause_menu)

func _die() -> void:
	SFXManager.play_death()
	set_physics_process(false)
	get_tree().change_scene_to_file.call_deferred("res://scenes/game/ui/game_over.tscn")

func _on_stomp_body_entered(body: Node) -> void:
	if body.is_in_group("enemies") and velocity.y > 0:
		if body.has_method("take_damage"):
			body.take_damage(50)
		velocity.y = STOMP_BOUNCE
		GameState.add_score(100)
