extends Node

# Verifica collision matrix attesa:
# Layer 1 (val 1):  player
# Layer 2 (val 2):  world/tiles
# Layer 3 (val 4):  enemies
# Layer 5 (val 16): pickups
# Layer 6 (val 32): bullets

func _ready() -> void:
	var ok: bool = true

	# Player
	var player_scene: PackedScene = load("res://scenes/game/player.tscn")
	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)
	ok = _check("Player layer", player.collision_layer, 1) and ok
	ok = _check("Player mask", player.collision_mask, 2) and ok

	var stomp: Area2D = player.get_node("StompArea")
	ok = _check("StompArea mask", stomp.collision_mask, 4) and ok

	# Robot
	var robot_scene: PackedScene = load("res://scenes/game/enemies/robot.tscn")
	var robot: CharacterBody2D = robot_scene.instantiate()
	add_child(robot)
	ok = _check("Robot layer", robot.collision_layer, 4) and ok
	ok = _check("Robot mask",  robot.collision_mask,  2) and ok

	# Turret
	var turret_scene: PackedScene = load("res://scenes/game/enemies/turret.tscn")
	var turret: CharacterBody2D = turret_scene.instantiate()
	add_child(turret)
	ok = _check("Turret layer", turret.collision_layer, 4) and ok
	ok = _check("Turret mask",  turret.collision_mask,  2) and ok

	# Drone
	var drone_scene: PackedScene = load("res://scenes/game/enemies/drone.tscn")
	var drone: CharacterBody2D = drone_scene.instantiate()
	add_child(drone)
	ok = _check("Drone layer", drone.collision_layer, 4) and ok
	ok = _check("Drone mask",  drone.collision_mask,  0) and ok

	# Bullet
	var bullet_scene: PackedScene = load("res://scenes/game/bullet.tscn")
	var bullet: CharacterBody2D = bullet_scene.instantiate()
	add_child(bullet)
	ok = _check("Bullet layer", bullet.collision_layer, 32) and ok
	ok = _check("Bullet mask",  bullet.collision_mask,   7) and ok

	# HealthPack
	var hp_scene: PackedScene = load("res://scenes/game/pickups/health_pack.tscn")
	var hp_node: Area2D = hp_scene.instantiate()
	add_child(hp_node)
	ok = _check("HealthPack layer", hp_node.collision_layer, 16) and ok
	ok = _check("HealthPack mask",  hp_node.collision_mask,   1) and ok

	# TrapLaser
	var trap_scene: PackedScene = load("res://scenes/game/traps/trap_laser.tscn")
	var trap: Area2D = trap_scene.instantiate()
	add_child(trap)
	ok = _check("TrapLaser layer", trap.collision_layer, 0) and ok
	ok = _check("TrapLaser mask",  trap.collision_mask,  1) and ok

	# Bullet-can-hit checks via bitwise
	_bitcheck("Bullet hits player",  7, 1)
	_bitcheck("Bullet hits world",   7, 2)
	_bitcheck("Bullet hits enemies", 7, 4)
	_bitcheck("Stomp detects enemies", 4, 4)
	_bitcheck("Pickup detects player", 1, 1)
	_bitcheck("Trap detects player",   1, 1)

	var result: String = "[VERIFY] PASSED" if ok else "[VERIFY] FAILED"
	print(result)
	var f: FileAccess = FileAccess.open("res://tools/verify_result.txt", FileAccess.WRITE)
	if f:
		f.store_string(result + "\n")
		f.close()
	get_tree().quit()

func _check(label: String, got: int, expected: int) -> bool:
	if got == expected:
		print("[OK] %s = %d" % [label, got])
		return true
	else:
		push_error("[FAIL] %s: expected %d, got %d" % [label, expected, got])
		return false

func _bitcheck(label: String, mask: int, layer: int) -> void:
	if mask & layer != 0:
		print("[OK] %s (mask=%d & layer=%d = %d)" % [label, mask, layer, mask & layer])
	else:
		push_error("[FAIL] %s: mask=%d & layer=%d = 0" % [label, mask, layer])
