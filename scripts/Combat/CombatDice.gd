class_name CombatDice
extends RefCounted

enum Face {
	SWORD,
	SHIELD,
	SUN,
	MOON,
	ROT,
	WILD
}

enum Result {
	DAMAGE,
	BLOCK,
	MISS,
	CRIT
}

var face: Face
var result: Result = Result.MISS

var roll_number: int = 1

func _init(new_face: Face, new_roll_number: int = 1) -> void:
	face = new_face
	roll_number = new_roll_number
