extends Node

signal hp_changed(hp: int)
signal ammo_changed(ammo: int)
signal score_changed(score: int)
signal keycard_collected

const MAX_HP: int = 99
const MAX_AMMO: int = 99
const HP_SEGMENT: int = 33

var hp: int = MAX_HP
var ammo: int = 30
var score: int = 0
var keycard: bool = false
var current_level: int = 1
var test_level_path: String = ""

func reset() -> void:
	hp = MAX_HP
	ammo = 30
	score = 0
	keycard = false

func take_damage(amount: int) -> void:
	hp = max(0, hp - amount)
	hp_changed.emit(hp)

func heal(amount: int) -> void:
	hp = min(MAX_HP, hp + amount)
	hp_changed.emit(hp)

func add_ammo(amount: int) -> void:
	ammo = min(MAX_AMMO, ammo + amount)
	ammo_changed.emit(ammo)

func use_ammo() -> bool:
	if ammo <= 0:
		return false
	ammo -= 1
	ammo_changed.emit(ammo)
	return true

func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)

func collect_keycard() -> void:
	keycard = true
	keycard_collected.emit()

func is_dead() -> bool:
	return hp <= 0
