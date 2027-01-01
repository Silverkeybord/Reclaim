extends Node
# =============================================================================
# ENUMS
# =============================================================================

enum ShotType {
	HITSCAN,
	PROJECTILE
}

enum BuildType {
	TURRET,
	BASE,
	TRAP
}

enum ItemType {
	MODULE,
	TURRET,
	BASE,
	RESOURCES,
	TRAP
}

enum PlayerMode {
	WEAPON,
	BUILDING,
	INSTALLING
}

enum PinnedState {
	CLOSED,
	CRAFT_OPEN,
	AUTHORIZATION_OPEN
}

# =============================================================================
# CONSTANTS
# =============================================================================

# SECTORS ----------------------------------------------------------------
const SECTORS := {
	"remote_island" : preload("res://scenes/maps/remote_island.tscn")
}

# PATHS & DEFAULTS --------------------------------------------------------
const SAVE_PATH: String = "user://reclaim.save"
const TEMP_SAVE_PATH: String = "user://reclaim.save.tmp"
const DEFAULT_SECTOR_PATH: PackedScene = SECTORS["remote_island"]

# SAVE AND LOADING ---------------------------------------------------------
const SAVE_SHIP_STORAGE_KEY: String = "ship_storage"
const SAVE_CUBITS_KEY: String = "cubits"
const SAVE_CLEARED_SECTORS_KEY: String = "cleared_sectors"

# UPGRADES
const SAVE_COUNCIL_AUTHORIZATION_KEY: String = "council_authorization"

# SETTINGS
const SAVE_SETTINGS_KEY: String = "settings"
const SAVE_SENSIVITY_KEY: String = "sensitivity"
const SAVE_SHOW_FPS_TOGGLE: String = "show_fps"
const SAVE_SHOW_INPUT_TIP_TOGGLE: String = "show_action_bar"

# TUTORIAL
const SAVE_TUTORIAL: String = "tutorial"
const SAVE_TUTORIAL_STAGE: String = "tutorial_stage"
const SAVE_CLEARED_TUTORIAL: String = "tutorial_cleared"
const SAVE_FIRST_PLAY : String = "first_play"

const SAVE_AND_LOAD_BUFFER: float = 0.5

# TIER CONFIG KEYS --------------------------------------------------------
const KEY_COLOR: String = "color"
const KEY_STYLE: String = "style"
const KEY_CELLS: String = "cells"
const KEY_FONT: String = "font"
const KEY_RESOURCES: String = "resources"
const KEY_TURRETS: String = "turrets"
const KEY_MODULES: String = "modules"

# GROUPS -------------------------------------------------------------------
const GROUP_PLAYER := &"player"
const GROUP_CRAFT_QUEUE := &"craft_queue_items"

# ERROR MESSAGES ----------------------------------------------------------
const ERR_SAVE_WRITE: String = "Could not open save file for writing: %s"
const ERR_SAVE_REPLACE: String = "Could not replace the old save file: %s"
const ERR_SAVE_READ: String = "Could not open save file for reading: %s"
const ERR_SAVE_INVALID: String = "Save file did not contain valid save data."
const ERR_OUT_OF_BOUNDS_TIMESCALE: String = "Out of Bounds Time Scale %s"

# MISC --------------------------------------------------------------------
const TEST_STORAGE_MIN_AMOUNT: int = 100
const TEST_STORAGE_MAX_AMOUNT: int = 999
const TEST_STORAGE_EXPONENT: int = 0
const KEY_TEXT := "key"


const TIER_CONFIG: Dictionary = {
	1: {
		KEY_COLOR: Color(0.541, 0.561, 0.596),
		KEY_STYLE: preload("res://other_assets/styles/crafting_styles/t1_style.tres"),
		KEY_FONT: preload("res://other_assets/label_settings/tier_fonts/t1_font.tres"),
		KEY_CELLS: {
			KEY_RESOURCES: preload("res://2d_assets/storage/resource_cells/rough_cell.png"),
			KEY_TURRETS: preload("res://2d_assets/storage/turret_cells/rough_cell.png"),
			KEY_MODULES: preload("res://2d_assets/storage/module_cells/rough_cell.png")
		}
	},
	2: {
		KEY_COLOR: Color(0.29, 0.871, 0.502),
		KEY_STYLE: preload("res://other_assets/styles/crafting_styles/t2_style.tres"),
		KEY_FONT: preload("res://other_assets/label_settings/tier_fonts/t2_font.tres"),
		KEY_CELLS: {
			KEY_RESOURCES: preload("res://2d_assets/storage/resource_cells/plain_cell.png"),
			KEY_TURRETS: preload("res://2d_assets/storage/turret_cells/plain_cell.png"),
			KEY_MODULES: preload("res://2d_assets/storage/module_cells/plain_cell.png")
		}
	},
	3: {
		KEY_COLOR: Color(0.29, 0.557, 0.996),
		KEY_STYLE: preload("res://other_assets/styles/crafting_styles/t3_style.tres"),
		KEY_FONT: preload("res://other_assets/label_settings/tier_fonts/t3_font.tres"),
		KEY_CELLS: {
			KEY_RESOURCES: preload("res://2d_assets/storage/resource_cells/usefull_cell.png"),
			KEY_TURRETS: preload("res://2d_assets/storage/turret_cells/useful_cell.png"),
			KEY_MODULES: preload("res://2d_assets/storage/module_cells/usefull_cell.png")
		}
	},
	4: {
		KEY_COLOR: Color(1.0, 0.847, 0.243),
		KEY_STYLE: preload("res://other_assets/styles/crafting_styles/t4_style.tres"),
		KEY_FONT: preload("res://other_assets/label_settings/tier_fonts/t4_font.tres"),
		KEY_CELLS: {
			KEY_RESOURCES: preload("res://2d_assets/storage/resource_cells/valuable_cell.png"),
			KEY_TURRETS: preload("res://2d_assets/storage/turret_cells/valuable_cell.png"),
			KEY_MODULES: preload("res://2d_assets/storage/module_cells/valuable_cell.png")
		}
	},
	5: {
		KEY_COLOR: Color(0.937, 0.267, 0.267),
		KEY_STYLE: preload("res://other_assets/styles/crafting_styles/t5_style.tres"),
		KEY_FONT: preload("res://other_assets/label_settings/tier_fonts/t5_font.tres"),
		KEY_CELLS: {
			KEY_RESOURCES: preload("res://2d_assets/storage/resource_cells/extraordinary_cell.png"),
			KEY_TURRETS: preload("res://2d_assets/storage/turret_cells/extraordinary_cell.png"),
			KEY_MODULES: preload("res://2d_assets/storage/module_cells/extraordinary_cell.png")
		}
	}
}

# packed for the first ever run, enough to craft one plate and one single turret
const STARTER_RESOURCES := {
	"dirt" : 10,
	"clay" : 20,
	"rock" : 26,
	"sand" : 26,
	"flint" : 3,
	"scrap" : 5,
}

# CAPS --------------------------------------------------------------------
const MAX_DROPS: int = 250
const MAX_SPHERES: int = 300

# =============================================================================
# VARIABLES
# =============================================================================

# LOGIC --------------------------------------------------------------------
var player_mode := PlayerMode.WEAPON
var at_ship := true
var mouse_captured := true
var major_animation_playing := false
var top_down_build_view: bool = false
## true from pressing deploy until the sector has loaded
var deploying := false

# TUTORIAL RELATED ---------------------------------------------------------
## a stage from TutorialHandeler.Stage
var tutorial_stage := 0
var cleared_tutorial := false
var first_play := true

# USER INTERFACE -----------------------------------------------------------
var paused := false
var ui_open := false
var market_open := false
var storage_open := false
var crafting_open := false
var extraction_open := false
var crafting_pin_open := false
var authorization_open := false

var pinned_crafts : Dictionary = {}
var pinned_authorisations : Dictionary = {}
var pinned_state : PinnedState = PinnedState.CLOSED

# SECTOR RELATED ------------------------------------------------------------
var selected_sector : String
var selected_sector_path : PackedScene = DEFAULT_SECTOR_PATH
var shield_overdrive : bool = false 
var just_extracted : bool = false
## Keys of every sector the player has beaten
var cleared_sectors : Array = []

# ENEMIES
var enemies: int = 0

# META UPGRADES / COUNCIL AUTHORIZATION -------------------------------------
var council_authorisations : Dictionary = {}

# INVENTORY + CURRENCY -------------------------------------------------------
var cubits: int = 0
var sector_storage: Dictionary = HelperFunctions.get_clean_storage()
var ship_storage: Dictionary = HelperFunctions.get_clean_storage()
var extraction_storage: Dictionary = HelperFunctions.get_clean_storage()
var deploy_storage: Dictionary = HelperFunctions.get_clean_storage()

# SETTINGS -------------------------------------------------------------------
## Goes from 0.05 to 5 as a multiplyer of the base sensitivity
var sensitivity: float = 1.0
var show_action_bar: bool = true
var show_fps: bool = false


## Temp testing function to fill storage - THIS IS A TESTING FUNCTION IGNORE CONVENTIONS
func set_random_storage(set_sector_storage: bool = false) -> void:
	for key in DataRegistry.items:
		var resource = DataRegistry.items[key]
		if not HelperFunctions.is_valid_item(resource):
			continue
		
		if set_sector_storage:
			sector_storage[resource.tier][key] = (
				randi_range(TEST_STORAGE_MIN_AMOUNT, TEST_STORAGE_MAX_AMOUNT)
				* (10 ** TEST_STORAGE_EXPONENT)
				)
		else:
			ship_storage[resource.tier][key] = (
				randi_range(TEST_STORAGE_MIN_AMOUNT, TEST_STORAGE_MAX_AMOUNT)
				* (10 ** TEST_STORAGE_EXPONENT)
				)


# =============================================================================
# PAUSING CONTROL AND GAME SPEED
# =============================================================================
## sets get_tree().paused to pause
func set_paused(pause := false) -> void:
	get_tree().paused = pause
	Global.paused = pause


## sets the time scale of the engine to the passed float
func set_time_scale(time_scale := 1.0) -> void:
	if time_scale == 1.0:
		Engine.time_scale = time_scale
	
	if time_scale > 1.0 or time_scale < 0.0:
		push_error(ERR_OUT_OF_BOUNDS_TIMESCALE % str(time_scale))
	
	time_scale = clampf(time_scale, 0, 1)
	
	Engine.time_scale = time_scale


## Marks every menu as closed and sets normal speed, used when a new scene starts
func reset_menu_state() -> void:
	ui_open = false
	storage_open = false
	crafting_open = false
	extraction_open = false
	authorization_open = false
	set_time_scale()


# =============================================================================
# SECTOR PROGRESS
# =============================================================================
## Remembers that a sector has been beaten and saves it straight away
func mark_sector_cleared(sector_key: String) -> void:
	if sector_key in cleared_sectors:
		return
	
	cleared_sectors.append(sector_key)
	save_game()


# =============================================================================
# SAVING, LOADING, AND RESETING GAME DATA
# =============================================================================
## Saves the current game data to the path
func save_game() -> void:
	# Runs are not saved, so quitting in a sector gives back what was deployed
	var saved_ship_storage := ship_storage
	if not at_ship or deploying:
		saved_ship_storage = HelperFunctions.merge_storage(ship_storage, deploy_storage)
	
	# The craft queue is not saved, so the save keeps the ingredients instead
	if at_ship:
		saved_ship_storage = saved_ship_storage.duplicate(true)
		for queue_item in get_tree().get_nodes_in_group(GROUP_CRAFT_QUEUE):
			queue_item.add_refund_to(saved_ship_storage)
	
	var save_data := {
		SAVE_SHIP_STORAGE_KEY: saved_ship_storage,
		SAVE_CUBITS_KEY: cubits,
		SAVE_CLEARED_SECTORS_KEY: cleared_sectors,
		SAVE_COUNCIL_AUTHORIZATION_KEY: council_authorisations,
		SAVE_SETTINGS_KEY: {
			SAVE_SENSIVITY_KEY: sensitivity,
			SAVE_SHOW_FPS_TOGGLE: show_fps,
			SAVE_SHOW_INPUT_TIP_TOGGLE: show_action_bar
		},
		SAVE_TUTORIAL: {
			SAVE_TUTORIAL_STAGE : tutorial_stage,
			SAVE_CLEARED_TUTORIAL : cleared_tutorial,
			SAVE_FIRST_PLAY: first_play
		}
	}
	
	_write_save(save_data)
	
	await get_tree().create_timer(SAVE_AND_LOAD_BUFFER).timeout
	return


# Writes to a second file first so a crash can never leave the player without a save
func _write_save(save_data: Dictionary) -> void:
	var file := FileAccess.open(TEMP_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error(ERR_SAVE_WRITE % TEMP_SAVE_PATH)
		return
	
	var stored := file.store_var(save_data)
	file.close()
	if not stored:
		push_error(ERR_SAVE_WRITE % TEMP_SAVE_PATH)
		return
	
	if DirAccess.rename_absolute(TEMP_SAVE_PATH, SAVE_PATH) != OK:
		push_error(ERR_SAVE_REPLACE % SAVE_PATH)


# Returns the save data from a path, or an empty dictionary if there is no valid save there
func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error(ERR_SAVE_READ % path)
		return {}
	
	var data = file.get_var()
	if typeof(data) != TYPE_DICTIONARY:
		push_error(ERR_SAVE_INVALID)
		return {}
	
	return data


## Loads the data from the saved folder if there is one
func load_game() -> void:
	var data := _read_save(SAVE_PATH)
	# only happens if the game closed while the old save was being replaced
	if data.is_empty():
		data = _read_save(TEMP_SAVE_PATH)
	if data.is_empty():
		return
	
	# Ship storage -----------------------------------------------------------
	ship_storage = data.get(SAVE_SHIP_STORAGE_KEY, HelperFunctions.get_clean_storage())
	
	# Cubits -----------------------------------------------------------------
	cubits = int(data.get(SAVE_CUBITS_KEY, cubits))
	
	# Cleared sectors --------------------------------------------------------
	cleared_sectors = data.get(SAVE_CLEARED_SECTORS_KEY, [])
	
	# Council Authorisation -------------------------------------------------
	# only writes over the starting levels, so upgrades added after the save still exist
	council_authorisations.merge(data.get(SAVE_COUNCIL_AUTHORIZATION_KEY, {}), true)
	
	# Tutorial values --------------------------------------------------------
	var tutorial_values = data.get(SAVE_TUTORIAL, {})
	if typeof(tutorial_values) == TYPE_DICTIONARY:
		tutorial_stage = tutorial_values.get(SAVE_TUTORIAL_STAGE, tutorial_stage)
		cleared_tutorial = tutorial_values.get(SAVE_CLEARED_TUTORIAL, cleared_tutorial)
		# saves without this value are from players who have already played
		first_play = tutorial_values.get(SAVE_FIRST_PLAY, false)
	
	# Settings ---------------------------------------------------------------
	var settings = data.get(SAVE_SETTINGS_KEY, {})
	if typeof(settings) == TYPE_DICTIONARY:
		sensitivity = settings.get(SAVE_SENSIVITY_KEY, sensitivity)
		show_fps = settings.get(SAVE_SHOW_FPS_TOGGLE, show_fps)
		show_action_bar = settings.get(SAVE_SHOW_INPUT_TIP_TOGGLE, show_action_bar)
	
	await get_tree().create_timer(SAVE_AND_LOAD_BUFFER).timeout
	
	return


## Deletes the game data completely, removing the save file
func reset_game() -> void:
	for path in [SAVE_PATH, TEMP_SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	get_tree().quit()
	
	return
 
