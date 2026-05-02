extends Area2D

@export var damage_per_second: float = 40.0
@export var damage_interval: float = 0.5

var _timer: float = 0.0
var _bodies_inside: Array[Node] = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	if _bodies_inside.is_empty():
		return
	_timer -= delta
	if _timer <= 0:
		_timer = damage_interval
		for body in _bodies_inside:
			if is_instance_valid(body) and body.is_in_group("player"):
				GameState.take_damage(int(damage_per_second * damage_interval))

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_bodies_inside.append(body)

func _on_body_exited(body: Node) -> void:
	_bodies_inside.erase(body)
