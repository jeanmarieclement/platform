extends CharacterBody2D

@export var speed: float = 500.0
@export var damage: int = 25
@export var lifetime: float = 2.0

var direction: Vector2 = Vector2.RIGHT
var _elapsed: float = 0.0

func _ready() -> void:
	add_to_group("bullets")

func set_direction(dir: Vector2) -> void:
	direction = dir.normalized()
	if has_node("Sprite2D"):
		$Sprite2D.flip_h = direction.x < 0

func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return

	var collision: KinematicCollision2D = move_and_collide(direction * speed * delta)
	if collision:
		var collider: Node = collision.get_collider()
		if collider != null:
			if collider.is_in_group("enemies") and collider.has_method("take_damage"):
				collider.take_damage(damage)
			elif collider.is_in_group("player"):
				GameState.take_damage(damage)
		queue_free()
