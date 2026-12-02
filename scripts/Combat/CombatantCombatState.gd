class_name CombatantCombatState
extends RefCounted

var character: Node

var rolled_dice: Array[CombatDice] = []
var damage_dice: Array[CombatDice] = []
var block_dice: Array[CombatDice] = []

var pending_bonus_rolls: int = 0
var roll_number: int = 0

func reset() -> void:
	rolled_dice.clear()
	damage_dice.clear()
	block_dice.clear()
	
	pending_bonus_rolls = 0
	roll_number = 0
