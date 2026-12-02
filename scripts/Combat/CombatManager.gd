extends Node

const CORRUPTION_THRESHOLD: int = 5

var combat_active: bool = false
var is_resolving_dice: bool = false

var attacker: Node = null
var defender: Node = null

var combat_context: CombatContext

@onready var combat_screen = $"../CanvasLayer/CombatScreen"
@onready var map_manager = $"../MapManager"
@onready var turn_manager = $"../TurnManager"

func _ready() -> void:
	combat_screen.return_requested.connect(end_combat)
	combat_screen.roll_requested.connect(roll_dice)
	
func begin_combat(new_attacker: Node, new_defender: Node) -> void:
	if combat_active:
		return
		
	if not is_instance_valid(new_attacker):
		return
	
	if not is_instance_valid(new_defender):
		return

	attacker = new_attacker
	defender = new_defender
	
	combat_active = true
	
	combat_context = CombatContext.new()
	combat_context.attacker = attacker
	combat_context.defender = defender
	combat_context.attacker_state.character = attacker
	combat_context.defender_state.character = defender
	combat_context.is_night = turn_manager.is_night
	
	calculate_combat()
	
	combat_screen.show_encounter(
		combat_context,
		turn_manager.is_night
	)


func calculate_combat() -> void:
	var context = combat_context
	
	#context.attacker = attacker
	#context.defender = defender

	context.attacker_fight = attacker.character_data.fight
	context.defender_fight = defender.character_data.fight

	context.attacker_body = attacker.character_data.body
	context.defender_body = defender.character_data.body

	context.attacker_current_health = attacker.current_health
	context.defender_current_health = defender.current_health

	context.attacker_rot = get_character_rot(attacker)
	context.defender_rot = get_character_rot(defender)

	# Compare Rot and allocate bonus dice.
	if context.attacker_rot > context.defender_rot:
		context.attacker_bonus_dice = context.defender_rot

	elif context.defender_rot > context.attacker_rot:
		context.defender_bonus_dice = context.attacker_rot

	# Calculate final dice counts.
	context.attacker_total_dice = (
		context.attacker_fight + context.attacker_bonus_dice
	)

	context.defender_total_dice = (
		context.defender_fight + context.defender_bonus_dice
	)
	
	if map_manager.hex_tiles.has(defender.coordinates):
		var defender_tile = map_manager.hex_tiles[defender.coordinates]
		context.defender_terrain_bonus = defender_tile.tile_data.defence_bonus

	print("=== Combat Calculation ===")
	print("Attacker Fight: ", context.attacker_fight)
	print("Attacker Rot: ", context.attacker_rot)
	print("Attacker Bonus Dice: ", context.attacker_bonus_dice)
	print("Attacker Total Dice: ", context.attacker_total_dice)

	print("Defender Fight: ", context.defender_fight)
	print("Defender Rot: ", context.defender_rot)
	print("Defender Bonus Dice: ", context.defender_bonus_dice)
	print("Defender Total Dice: ", context.defender_total_dice)
	print("Defender Terrain Bonus: ", context.defender_terrain_bonus)


func get_character_rot(character: Node) -> int:
	return character.rot
	

func roll_dice() -> void:
	if not combat_active or combat_context == null:
		return
	
	if is_resolving_dice:
		return
	
	is_resolving_dice = true
	
	var attacker_faces: Array[int] = []
	var defender_faces: Array[int] = []
	
	var attacker_amount: int
	var defender_amount: int
	
	var attacker_state = combat_context.attacker_state
	var defender_state = combat_context.defender_state
	
	if not combat_context.initial_roll_completed:
		attacker_amount = combat_context.attacker_total_dice
		defender_amount = combat_context.defender_total_dice
	
		combat_context.initial_roll_completed = true
	else: 
		attacker_amount = attacker_state.pending_bonus_rolls
		defender_amount = defender_state.pending_bonus_rolls
		
		attacker_state.pending_bonus_rolls = 0
		defender_state.pending_bonus_rolls = 0
	
	if attacker_amount > 0: 
		attacker_state.roll_number += 1
		
		attacker_faces = generate_and_resolve_dice(
			attacker_state,
			attacker_amount,
			combat_context.attacker_rot,
			combat_context.is_night
		)
	
	if defender_amount > 0: 
		defender_state.roll_number += 1
		
		defender_faces = generate_and_resolve_dice(
			defender_state,
			defender_amount,
			combat_context.defender_rot,
			combat_context.is_night
		)
	
	if combat_context.initial_roll_completed:
		combat_screen.append_roll_slots(
			attacker_amount if attacker_state.roll_number > 1 else 0,
			defender_amount if defender_state.roll_number > 1 else 0,
		)
	
	await combat_screen.animate_roll(
		attacker_faces,
		defender_faces
	)
	
	if not combat_active or combat_context == null:
		is_resolving_dice = false
		return
	
	print_dice_state("Attacker", attacker_state)
	print_dice_state("Defender", defender_state)
	
	var has_pending_rolls = (
		attacker_state.pending_bonus_rolls > 0
		or
		defender_state.pending_bonus_rolls > 0
	)
	
	combat_screen.set_roll_button_enabled(has_pending_rolls)
	
	is_resolving_dice = false


func generate_and_resolve_dice(state: CombatantCombatState, amount: int, character_rot: int, is_night: bool) -> Array[int]:
	var generated_faces: Array[int] = []
	
	for i in range (amount):
		var face: int = randi_range(
			CombatDice.Face.SWORD,
			CombatDice.Face.WILD,
		)
		
		var dice := CombatDice.new(face, state.roll_number)
		
		classify_dice(dice, character_rot, is_night)
		
		state.rolled_dice.append(dice)
		
		match dice.result:
			CombatDice.Result.DAMAGE:
				state.damage_dice.append(dice)
				
			CombatDice.Result.BLOCK:
				state.block_dice.append(dice)
			
			CombatDice.Result.MISS:
				pass
			
			CombatDice.Result.CRIT:
				state.damage_dice.append(dice)
				state.pending_bonus_rolls += 1
			
		generated_faces.append(dice.face)
	
	return generated_faces


func classify_dice(dice: CombatDice, character_rot: int, is_night: bool) -> void:
	match dice.face:
		CombatDice.Face.SWORD:
			dice.result = CombatDice.Result.DAMAGE
		
		CombatDice.Face.SHIELD:
			dice.result = CombatDice.Result.BLOCK
		
		CombatDice.Face.SUN:
			if not is_night:
				dice.result = CombatDice.Result.DAMAGE
			else: 
				dice.result = CombatDice.Result.MISS
		
		CombatDice.Face.MOON:
			if is_night:
				dice.result = CombatDice.Result.DAMAGE
			else: 
				dice.result = CombatDice.Result.MISS
		
		CombatDice.Face.WILD:
			if character_rot < CORRUPTION_THRESHOLD:
				dice.result = CombatDice.Result.CRIT
			else: 
				dice.result = CombatDice.Result.MISS
		
		CombatDice.Face.ROT:
			if character_rot >= CORRUPTION_THRESHOLD:
				dice.result = CombatDice.Result.CRIT
			else: 
				dice.result = CombatDice.Result.MISS


func print_dice_state(label: String, state: CombatantCombatState) -> void:
	print("=== ", label, " Dice Results === ")
	
	for dice in state.rolled_dice:
		var face_name = CombatDice.Face.keys()[dice.face]
		var result_name = CombatDice.Result.keys()[dice.result]
		
		print("Roll", dice.roll_number, ": ", face_name, " -> ", result_name)
		
	
	print("Total Damage Dice: ", state.damage_dice.size())
	print("Total Block Dice: ", state.block_dice.size())
	print("Pending Bonus Dice: ", state.pending_bonus_rolls)


func end_combat() -> void:
		if not combat_active:
			return
			
		print("=== Combat Ended ===")
		
		combat_screen.hide()
		
		attacker = null
		defender = null
		combat_context = null
		
		is_resolving_dice = false
		combat_active = false
