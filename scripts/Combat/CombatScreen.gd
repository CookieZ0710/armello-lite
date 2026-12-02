extends Control

signal return_requested
signal roll_requested

enum DiceFace {
	SWORD,
	SHIELD,
	SUN,
	MOON,
	ROT,
	WILD
}

@export_group("Dice Icons")
@export var sword_icon: Texture2D
@export var shield_icon: Texture2D
@export var sun_icon: Texture2D
@export var moon_icon: Texture2D
@export var rot_icon: Texture2D
@export var wild_icon: Texture2D


#TOP SECTION
@onready var attacker_name: Label = $Background/MainLayout/TopSection/AttackerInfo/AttackerName
@onready var defender_name : Label = $Background/MainLayout/TopSection/DefenderInfo/DefenderName

@onready var attacker_health: ProgressBar = $Background/MainLayout/TopSection/AttackerInfo/AttackerHealthbar
@onready var attacker_health_text: Label = $Background/MainLayout/TopSection/AttackerInfo/AttackerHealthbar/HealthText
@onready var defender_health: ProgressBar = $Background/MainLayout/TopSection/DefenderInfo/DefenderHealthbar
@onready var defender_health_text: Label = $Background/MainLayout/TopSection/DefenderInfo/DefenderHealthbar/HealthText

@export_group("Health Bar Colors")
@export var healthy_color: Color = Color(0.25, 0.8, 0,2)
@export var critical_color: Color = Color(0.85, 0.15, 0,15)
var attacker_health_style: StyleBoxFlat
var defender_health_style: StyleBoxFlat

@onready var phase_icon: TextureRect = $Background/MainLayout/TopSection/PhaseIndicator/PhaseIcon


#PORTRAITS
@onready var attacker_portrait : TextureRect = $Background/MainLayout/PortraitSection/AttackerPortrait
@onready var defender_portrait : TextureRect = $Background/MainLayout/PortraitSection/DefenderPortrait

#BOTTOM
#ATK STATS
@onready var attacker_stats_panel: PanelContainer = $Background/MainLayout/BottomSection/AttackerStatsPanel
@onready var attacker_body : Label = $Background/MainLayout/BottomSection/AttackerStatsPanel/AttackerStats/AttackerBody
@onready var attacker_fight : Label = $Background/MainLayout/BottomSection/AttackerStatsPanel/AttackerStats/AttackerFight
@onready var attacker_wits : Label = $Background/MainLayout/BottomSection/AttackerStatsPanel/AttackerStats/AttackerWits
@onready var attacker_spirit : Label = $Background/MainLayout/BottomSection/AttackerStatsPanel/AttackerStats/AttackerSpirit
@onready var attacker_rot : Label = $Background/MainLayout/BottomSection/AttackerStatsPanel/AttackerStats/AttackerRot
@onready var attacker_bonus_dice : Label = $Background/MainLayout/BottomSection/AttackerStatsPanel/AttackerStats/AttackerBonusDice
@onready var attacker_bonus_def : Label = $Background/MainLayout/BottomSection/AttackerStatsPanel/AttackerStats/AttackerBonusDef

#DFN STATS
@onready var defender_stats_panel: PanelContainer = $Background/MainLayout/BottomSection/DefenderStatsPanel
@onready var defender_body : Label = $Background/MainLayout/BottomSection/DefenderStatsPanel/DefenderStats/DefenderBody
@onready var defender_fight : Label = $Background/MainLayout/BottomSection/DefenderStatsPanel/DefenderStats/DefenderFight
@onready var defender_wits : Label = $Background/MainLayout/BottomSection/DefenderStatsPanel/DefenderStats/DefenderWits
@onready var defender_spirit : Label = $Background/MainLayout/BottomSection/DefenderStatsPanel/DefenderStats/DefenderSpirit
@onready var defender_rot : Label = $Background/MainLayout/BottomSection/DefenderStatsPanel/DefenderStats/DefenderRot
@onready var defender_bonus_dice : Label = $Background/MainLayout/BottomSection/DefenderStatsPanel/DefenderStats/DefenderBonusDice
@onready var defender_bonus_def : Label = $Background/MainLayout/BottomSection/DefenderStatsPanel/DefenderStats/DefenderBonusDef

#DICE
@onready var attacker_dice_grid: GridContainer = $Background/MainLayout/BottomSection/AttackerDice
@onready var defender_dice_grid: GridContainer = $Background/MainLayout/BottomSection/DefenderDice

@onready var roll_button: Button = $Background/MainLayout/BottomSection/RollButton
@onready var return_button: Button = $ReturnButton

var attacker_dice_slots: Array[TextureRect] = []
var defender_dice_slots: Array[TextureRect] = []


func _ready() -> void:
	style_roll_button()
	
	attacker_health_style = setup_health_bar(attacker_health)
	defender_health_style = setup_health_bar(defender_health)
	
	style_stats_panel(attacker_stats_panel)
	style_stats_panel(defender_stats_panel)
	
	roll_button.pressed.connect(_on_roll_pressed)
	return_button.pressed.connect(func(): return_requested.emit())
	

func show_encounter(context: CombatContext, is_night: bool) -> void:
	#NAME
	attacker_name.text = get_character_name(context.attacker)
	defender_name.text = get_character_name(context.defender)

	#HEALTH
	update_health_display(
		attacker_health,
		attacker_health_text,
		attacker_health_style,
		context.attacker_current_health,
		context.attacker_body
	)
	
	update_health_display(
		defender_health,
		defender_health_text,
		defender_health_style,
		context.defender_current_health,
		context.defender_body
	)
	
	#PHASE INDICATOR
	if is_night:
		phase_icon.texture = moon_icon
	else:
		phase_icon.texture = sun_icon
	
	#PORTRAITS
	attacker_portrait.texture = context.attacker.character_data.portrait
	defender_portrait.texture = context.defender.character_data.portrait
	
	#STATS
	attacker_body.text = "Body: %d" % context.attacker_body
	attacker_fight.text = "Fight: %d" % context.attacker_fight
	attacker_wits.text = "Wits: %d" % context.attacker.character_data.wits
	attacker_spirit.text = "Spirit: %d" % context.attacker.character_data.spirit
	attacker_rot.text = "Rot: %d" % context.attacker_rot
	attacker_bonus_dice.text = "Bonus Dice: +%d" % context.attacker_bonus_dice
	attacker_bonus_def.text = "Defence: +0"

	defender_body.text = "Body: %d" % context.defender_body
	defender_fight.text = "Fight: %d" % context.defender_fight
	defender_wits.text = "Wits: %d" % context.defender.character_data.wits
	defender_spirit.text = "Spirit: %d" % context.defender.character_data.spirit
	defender_rot.text = "Rot: %d" % context.defender_rot
	defender_bonus_dice.text = "Bonus Dice: +%d" % context.defender_bonus_dice
	defender_bonus_def.text = "Defence: +%d" % context.defender_terrain_bonus
	
	clear_dice_slots()
	
	create_dice_slots(attacker_dice_grid, context.attacker_total_dice, attacker_dice_slots)
	create_dice_slots(defender_dice_grid, context.defender_total_dice, defender_dice_slots)
	
	roll_button.disabled = false
	show()


func setup_health_bar(bar: ProgressBar) -> StyleBoxFlat:
	bar.show_percentage = false
	bar.custom_minimum_size.y = 26
	
	var fill := StyleBoxFlat.new()
	fill.bg_color = healthy_color
	fill.set_corner_radius_all(4)
	
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.16, 0.16, 0.18)
	background.set_corner_radius_all(4)
	
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", background)
	
	return fill


func update_health_display(
	bar: ProgressBar,
	label: Label,
	fill_style: StyleBoxFlat,
	current_health: int,
	max_health: int
) -> void:
	bar.max_value = max_health
	bar.value = current_health
	
	label.text = "%d / %d" % [current_health, max_health]
	var health_percentage := 0.0
	
	if max_health > 0:
		health_percentage = float(current_health) / max_health
	
	if health_percentage < 0.25:
		fill_style.bg_color = critical_color
	else:
		fill_style.bg_color = healthy_color


func get_character_name(character: Node) -> String:
	if character.character_data != null:
		return character.character_data.character_name
	
	return character.name


func style_stats_panel(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	
	style.bg_color = Color(0.16, 0.18, 0.22, 0.95)
	style.border_color = Color(0.38, 0.42, 0.48)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	
	panel.add_theme_stylebox_override("panel", style)
	

func clear_dice_slots() -> void:
	for child in attacker_dice_grid.get_children():
		child.queue_free()
	
	for child in defender_dice_grid.get_children():
		child.queue_free()
	
	attacker_dice_slots.clear()
	defender_dice_slots.clear()
	
func create_dice_slots(grid: GridContainer, amount: int, storage: Array[TextureRect]) -> void:
	for i in range(amount):
		var frame := PanelContainer.new()
		frame.custom_maximum_size = Vector2(64, 64)
		
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.422, 0.422, 0.48, 1.0)
		style.border_color = Color(0.65, 0.65, 0.7)
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		
		frame.add_theme_stylebox_override("panel", style)
		
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		frame.add_child(icon)
		grid.add_child(frame)
		storage.append(icon)
		
		
		#var slot = TextureRect.new()
		#
		#slot.custom_minimum_size = Vector2(48, 48)
		#slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		#slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		#
		#grid.add_child(slot)
		#storage.append(slot)


func get_face_texture(face: int) -> Texture2D:
	match face:
		DiceFace.SWORD:
			return sword_icon
		DiceFace.SHIELD:
			return shield_icon
		DiceFace.SUN:
			return sun_icon
		DiceFace.MOON:
			return moon_icon
		DiceFace.ROT:
			return rot_icon
		DiceFace.WILD:
			return wild_icon
	
	return null


func animate_roll(
	attacker_result: Array[int], 
	defender_result: Array[int]
) -> void:
	var batch_slots: Array[TextureRect] = []
	
	var attacker_start := attacker_dice_slots.size() - attacker_result.size()
	var defender_start := defender_dice_slots.size() - defender_result.size()

	for i in range(attacker_result.size()):
		batch_slots.append(attacker_dice_slots[attacker_start + i])
	
	for i in range(defender_result.size()):
		batch_slots.append(defender_dice_slots[defender_start + i])
		
	for i in range(15):
		for slot in batch_slots:
			slot.texture = get_face_texture(randi_range(0,5))
			
		await get_tree().create_timer(0.07).timeout
	
	for i in range(attacker_result.size()):
		attacker_dice_slots[attacker_start + i].texture = get_face_texture(attacker_result[i])
	
	for i in range(defender_result.size()):
		defender_dice_slots[defender_start + i].texture = get_face_texture(defender_result[i])
		

func style_roll_button() -> void:
	roll_button.text = "ROLL"
	roll_button.custom_minimum_size = Vector2(76, 76)
	
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.18, 0.18, 0.22)
	normal.border_color = Color(0.75, 0.75, 0.8)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(38)
	
	var hover := normal.duplicate()
	hover.bg_color = Color(0.30, 0.30, 0.38)
	
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.10, 0.10, 0.14)
	
	roll_button.add_theme_stylebox_override("normal", normal)
	roll_button.add_theme_stylebox_override("hover", hover)
	roll_button.add_theme_stylebox_override("pressed", pressed)


func _on_roll_pressed() -> void:
	if roll_button.disabled:
		return
	
	roll_button.disabled = true
	roll_requested.emit()


func append_roll_slots(attacker_amount: int, defender_amount: int) -> void:
	if attacker_amount > 0:
		create_dice_slots(attacker_dice_grid, attacker_amount, attacker_dice_slots)
	
	if defender_amount > 0:
		create_dice_slots(defender_dice_grid, defender_amount, defender_dice_slots)
		

func set_roll_button_enabled(enabled: bool) -> void:
	roll_button.disabled = not enabled
	
	if enabled: 
		roll_button.text = "ROLL BONUS"
	else: 
		roll_button.text = "ROLLED"
