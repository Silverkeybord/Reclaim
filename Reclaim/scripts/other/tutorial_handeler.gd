class_name TutorialHandeler
extends Node

# the order matters, the number of the stage is what gets saved
enum Stage {
	AUTH_TABLE,
	DIRT,
	AUTH_SHIP_TIER,
	DEPLOY,
	CRAFTING,
	PLACEING,
	TUORIAL_LOOP,
	FINISH,
}

const GROUP_TUTORIAL: StringName = &"tutorial"

const FIRST_SHIP_TIER := 1
const END_SHIP_TIER := 2
const TUTORIAL_SECTOR: String = "remote_island"

# Items the player learns to craft
const KEY_DIRT: String = "dirt"
const KEY_MATERIAL: String = "basic_material"
const KEY_BASE: String = "plate"
const KEY_TURRET: String = "single"

# Timings
const MAX_WAVE_HOLD := 180.0
const DONE_MESSAGE_TIME := 12.0
const FLASH_TIME := 0.15
const FLASH_COUNT := 3

# Visuals
const PANEL_POSITION := Vector2(16, 44)
# beside the crafting menu, between the craft queue and the item notifications
const CRAFTING_PANEL_HEIGHT := 0.55
const ARROW_HEIGHT := Vector3(0, 4.5, 0)
const DIRT_ARROW_HEIGHT := Vector3(0, 2.2, 0)
const FLASH_MODULATE := Color(1.0, 0.75, 0.4)
const NORMAL_MODULATE := Color(1, 1, 1)
const PROP_MODULATE: String = "modulate"

# Objective text
const COUNT_FORMAT := "%s : %s / %s"
const TEXT_AUTH_TABLE := "Welcome aboard!\nWalk to the authorisation table (WASD) and press E"
const TEXT_DIRT := "Upgrades cost resources, and the first one costs 1 dirt.\nThere is some in the corner of the ship, walk into it"
const TEXT_AUTH_SHIP_TIER := "Got it! Go back to the authorisation table\nand authorise Ship Tier 1"
const TEXT_DEPLOY := "Remote Island is unlocked!\nGo to the deploy pod and press E to fly down"
const TEXT_CRAFTING := "Go to the crafting table, press E\nand craft the things below"
const TEXT_RESOURCES_TAB := "-- Resources tab --"
const TEXT_TURRETS_TAB := "-- Turrets tab --"
const TEXT_PLACE_BASE := "Press 2 to build, scroll to the plate\nand left click a slot to place it"
const TEXT_PLACE_TURRET := "Now scroll to the turret and place it on the plate.\nTurrets always need a plate under them"
const TEXT_BACK_TO_SECTOR := "Pack what you need in the deploy pod\nand fly back down to keep going"
const TEXT_LOOP_SECTOR := "Press 1 for your gun and hold out as long as you can.\nGrab drops outside the shield, craft more turrets"
const TEXT_OVERRUN := "You got overrun, that's normal!\nThe pod is flying home with the best loot that fits"
const TEXT_LOOP_SHIP := "You keep everything you bring home.\nPack it in the deploy pod and get further this time.\nGoal: beat every wave on Remote Island"
const TEXT_FINISH_COLLECT := "Remote Island beaten! Ship Tier 2 needs the loot below.\nCollect it and take it home in the pod"
const TEXT_FINISH_UPGRADE := "You have everything!\nAuthorise Ship Tier 2 at the authorisation table"
const TEXT_FINISH_GO_HOME := "You have everything for Ship Tier 2!\nFly home with it in the extraction pod"
const TEXT_DONE := "Tutorial done, the ship is Tier 2!\nNew recipes : %s"

@export_group("Scenes", "scene_")
@export var scene_indicator_arrow : PackedScene

@export_group("References")
@export var auth_ship_tier : AuthorisationData
@export var objective_panel : PanelContainer
@export var objective_label : Label

@export_group("Ship Only")
@export var tutorial_dirt : Node3D
@export var authorisation_table : Node3D
@export var deploy_pod : Node3D

@export_group("Sector Only")
@export var sector_elements : SectorElements
@export var crafting_table : Node3D
@export var extraction_pod : Node3D
@export var turret_grid : Node3D

# the scene this is in, Global.at_ship changes slightly before the scene does
var on_ship := true
var finished := false
var wave_hold_left := 0.0
var arrow : Node3D
var flash_tween : Tween


func _ready() -> void:
	add_to_group(GROUP_TUTORIAL)
	on_ship = Global.at_ship
	
	# saves from before the tutorial can already be past the end of it
	if Global.cleared_tutorial or _get_ship_tier() >= END_SHIP_TIER:
		Global.cleared_tutorial = true
		_remove_dirt()
		queue_free()
		return
	
	_update_stage()
	
	# once the dirt is picked up it never comes back
	if Global.tutorial_stage > Stage.DIRT:
		_remove_dirt()
	
	if scene_indicator_arrow:
		arrow = scene_indicator_arrow.instantiate()
		arrow.visible = false
		add_child(arrow)
	
	_start_wave_hold()
	_update_objective()


func _process(delta: float) -> void:
	if on_ship != Global.at_ship or Global.deploying or Global.major_animation_playing:
		objective_panel.visible = false
		return
	
	_update_panel_position()
	if finished:
		return
	
	# items are between two storages while the move menu is open
	if not Global.extraction_open:
		_update_stage()
	if finished:
		return
	
	_update_wave_hold(delta)
	_update_objective()


## Flashes the objective, used when the player tries something they can't do yet
func flash_objective() -> void:
	if flash_tween and flash_tween.is_valid():
		flash_tween.kill()
	
	flash_tween = create_tween().set_loops(FLASH_COUNT)
	flash_tween.tween_property(objective_panel, PROP_MODULATE, FLASH_MODULATE, FLASH_TIME)
	flash_tween.tween_property(objective_panel, PROP_MODULATE, NORMAL_MODULATE, FLASH_TIME)


# Stages ---------------------------------------------------------------------
func _update_stage() -> void:
	if _get_ship_tier() >= END_SHIP_TIER:
		_finish_tutorial()
		return
	
	var stage : int = Global.tutorial_stage
	
	match stage:
		Stage.AUTH_TABLE:
			if _get_amount(KEY_DIRT) > 0:
				stage = Stage.AUTH_SHIP_TIER
			elif Global.authorization_open:
				stage = Stage.DIRT
		
		Stage.DIRT:
			if _get_amount(KEY_DIRT) > 0:
				stage = Stage.AUTH_SHIP_TIER
		
		Stage.AUTH_SHIP_TIER:
			# without this, losing the dirt would leave the player stuck
			if _get_amount(KEY_DIRT) <= 0:
				stage = Stage.DIRT
		
		Stage.CRAFTING:
			if _has_base() and _get_amount(KEY_TURRET) > 0:
				stage = Stage.PLACEING
		
		Stage.PLACEING:
			if _is_build_placed(&"turret"):
				stage = Stage.TUORIAL_LOOP
			elif not _has_base() or _get_amount(KEY_TURRET) <= 0:
				stage = Stage.CRAFTING
	
	stage = maxi(stage, _get_earned_stage())
	
	if stage == Global.tutorial_stage:
		return
	
	Global.tutorial_stage = stage
	Global.save_game()


# The furthest stage the player has already done the work for
func _get_earned_stage() -> int:
	if _get_ship_tier() < FIRST_SHIP_TIER:
		return Stage.AUTH_TABLE
	if TUTORIAL_SECTOR in Global.cleared_sectors:
		return Stage.FINISH
	if not Global.first_play:
		return Stage.CRAFTING
	return Stage.DEPLOY


func _finish_tutorial() -> void:
	finished = true
	Global.cleared_tutorial = true
	Global.tutorial_stage = Stage.FINISH
	Global.save_game()
	
	_point_arrow_at(null)
	objective_label.text = TEXT_DONE % ", ".join(_get_new_recipe_names())
	
	await get_tree().create_timer(DONE_MESSAGE_TIME).timeout
	queue_free()


# Wave hold ------------------------------------------------------------------
# Enemies wait while the player learns to build, but only if they can afford a turret
func _start_wave_hold() -> void:
	if on_ship or sector_elements == null or sector_elements.enemy_spawner == null:
		return
	if Global.tutorial_stage != Stage.CRAFTING and Global.tutorial_stage != Stage.PLACEING:
		return
	
	for item_key : String in Global.STARTER_RESOURCES:
		if _get_amount(item_key) < Global.STARTER_RESOURCES[item_key]:
			return
	
	wave_hold_left = MAX_WAVE_HOLD
	sector_elements.enemy_spawner.waves_held = true


# The time limit means the player can't get stuck if they waste the starter items
func _update_wave_hold(delta: float) -> void:
	if wave_hold_left <= 0.0:
		return
	
	wave_hold_left -= delta
	if wave_hold_left <= 0.0 or Global.tutorial_stage >= Stage.TUORIAL_LOOP:
		wave_hold_left = 0.0
		sector_elements.enemy_spawner.waves_held = false


# Objective ------------------------------------------------------------------
func _update_objective() -> void:
	if on_ship:
		_update_ship_objective()
	else:
		_update_sector_objective()


func _update_ship_objective() -> void:
	match Global.tutorial_stage:
		Stage.AUTH_TABLE:
			_set_objective(TEXT_AUTH_TABLE, authorisation_table)
		Stage.DIRT:
			_set_objective(TEXT_DIRT, tutorial_dirt, DIRT_ARROW_HEIGHT)
		Stage.AUTH_SHIP_TIER:
			_set_objective(TEXT_AUTH_SHIP_TIER, authorisation_table)
		Stage.DEPLOY:
			_set_objective(TEXT_DEPLOY, deploy_pod)
		Stage.CRAFTING, Stage.PLACEING:
			_set_objective(TEXT_BACK_TO_SECTOR, deploy_pod)
		Stage.TUORIAL_LOOP:
			_set_objective(TEXT_LOOP_SHIP, deploy_pod)
		Stage.FINISH:
			if _has_upgrade_items():
				_set_objective(TEXT_FINISH_UPGRADE, authorisation_table)
			else:
				_set_objective(_add_lines(TEXT_FINISH_COLLECT, _get_upgrade_lines()), deploy_pod)


func _update_sector_objective() -> void:
	match Global.tutorial_stage:
		Stage.CRAFTING:
			if Global.crafting_open:
				_set_objective("\n".join(_get_craft_lines()), crafting_table)
			else:
				_set_objective(_add_lines(TEXT_CRAFTING, _get_craft_lines()), crafting_table)
		Stage.PLACEING:
			if _is_build_placed(&"base"):
				_set_objective(TEXT_PLACE_TURRET, null)
			else:
				_set_objective(TEXT_PLACE_BASE, null)
		Stage.TUORIAL_LOOP:
			if sector_elements.sector_shield.shield_overdrive:
				_set_objective(TEXT_OVERRUN, null)
			else:
				_set_objective(TEXT_LOOP_SECTOR, null)
		Stage.FINISH:
			if _has_upgrade_items():
				_set_objective(TEXT_FINISH_GO_HOME, extraction_pod)
			else:
				_set_objective(_add_lines(TEXT_FINISH_COLLECT, _get_upgrade_lines()), null)


# Menus need the space, so the objective only stays for the list of things to craft
func _update_panel_position() -> void:
	var crafting_list := Global.crafting_open and _is_craft_list_shown()
	
	objective_panel.visible = not Global.ui_open or crafting_list
	objective_panel.position = PANEL_POSITION
	
	if crafting_list:
		var screen_size := objective_panel.get_viewport_rect().size
		objective_panel.position = Vector2(
			screen_size.x - objective_panel.size.x - PANEL_POSITION.x,
			screen_size.y * CRAFTING_PANEL_HEIGHT
			)


func _is_craft_list_shown() -> bool:
	return not on_ship and Global.tutorial_stage == Stage.CRAFTING


func _set_objective(text: String, target: Node3D, height := ARROW_HEIGHT) -> void:
	if objective_label.text != text:
		objective_label.text = text
		objective_panel.reset_size()
	_point_arrow_at(target, height)


func _point_arrow_at(target: Node3D, height := ARROW_HEIGHT) -> void:
	if arrow == null:
		return
	
	arrow.visible = is_instance_valid(target)
	if arrow.visible:
		arrow.global_position = target.global_position + height


func _add_lines(text: String, lines: Array[String]) -> String:
	return text + "\n" + "\n".join(lines)


# The basic material is used up by the turret, so it only shows until there is a turret
func _get_craft_lines() -> Array[String]:
	var lines : Array[String] = []
	var turrets := _get_amount(KEY_TURRET)
	
	if turrets <= 0:
		lines.append(TEXT_RESOURCES_TAB)
		for requirement in DataRegistry.crafting[KEY_TURRET].requirements:
			if requirement.item.key == KEY_MATERIAL:
				lines.append(_get_count_line(
					KEY_MATERIAL, _get_amount(KEY_MATERIAL), requirement.amount
					))
	
	lines.append(TEXT_TURRETS_TAB)
	lines.append(_get_count_line(KEY_BASE, 1 if _has_base() else 0, 1))
	lines.append(_get_count_line(KEY_TURRET, turrets, 1))
	return lines


func _get_upgrade_lines() -> Array[String]:
	var lines : Array[String] = []
	for requirement in _get_upgrade_requirements():
		lines.append(_get_count_line(
			requirement.item.key, _get_total_amount(requirement.item), requirement.amount
			))
	return lines


func _get_count_line(item_key: String, amount: int, needed: int) -> String:
	return COUNT_FORMAT % [
		HelperFunctions.get_display_name(item_key), mini(amount, needed), needed
		]


# Checks ---------------------------------------------------------------------
func _get_ship_tier() -> int:
	return int(Global.council_authorisations.get(auth_ship_tier.key, 0))


func _get_amount(item_key: String) -> int:
	return HelperFunctions.get_item_amount(DataRegistry.items.get(item_key))


# Loot left on the ship counts too, so the player only collects what is missing
func _get_total_amount(item: ItemData) -> int:
	var amount := HelperFunctions.get_item_amount(item, Global.ship_storage)
	if not on_ship:
		amount += HelperFunctions.get_item_amount(item, Global.sector_storage)
	return amount


func _get_upgrade_requirements() -> Array[RequirementsTemplate]:
	return auth_ship_tier.levels[FIRST_SHIP_TIER].requirments


func _has_upgrade_items() -> bool:
	for requirement in _get_upgrade_requirements():
		if _get_total_amount(requirement.item) < requirement.amount:
			return false
	return true


func _has_base() -> bool:
	return _get_amount(KEY_BASE) > 0 or _is_build_placed(&"base")


# build is the name of the variable on the turret slot, so "base" or "turret"
func _is_build_placed(build: StringName) -> bool:
	if turret_grid == null:
		return false
	
	for slot_group in turret_grid.get_children():
		for slot in slot_group.get_children():
			if is_instance_valid(slot.get(build)):
				return true
	return false


func _get_new_recipe_names() -> Array[String]:
	var names : Array[String] = []
	for recipe_key : String in DataRegistry.crafting:
		if DataRegistry.crafting[recipe_key].required_ship_tier == END_SHIP_TIER:
			names.append(HelperFunctions.get_display_name(recipe_key))
	return names


func _remove_dirt() -> void:
	if is_instance_valid(tutorial_dirt):
		tutorial_dirt.queue_free()
