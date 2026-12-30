class_name MoveUI
extends UserInterfaceMenu

const ERR_INVALID_ITEM := "Invalid Item : "

const KEY_EXTRACTION := "extraction"
const KEY_DEPLOYING := "deploy"
const KEY_TITLE := "header"
const KEY_BOX := "box"
const KEY_BUTTON := "button"
const KEY_ORIGIN := "origin_storage"

const DISPLAY_STRINGS := {
	KEY_EXTRACTION : {
		KEY_TITLE : "Extraction Menu",
		KEY_BOX : "Extraction",
		KEY_BUTTON : "Extract",
		KEY_ORIGIN : "Sector Storage",
	},
	KEY_DEPLOYING : {
		KEY_TITLE : "Deploy Menu",
		KEY_BOX : "Deployable",
		KEY_BUTTON : "Deploy",
		KEY_ORIGIN : "Ship Storage",
	}
}
const MOVE_LIMIT_STAT_INDEX := 0

const FIRST_COLOR := Color("dbffffff")
const SECOND_COLOR := Color("c8ebffff")
const THIRD_COLOR := Color("B9FFAF")
const FOURTH_COLOR := Color("FFFF88")
const FITH_COLOR := Color("FFBA7E")
const MAX_COLOR := Color("FF7E7E")

const FITHS_RATIO_DIVISOR := 0.2

const MAX_MOVE_AMOUNT_NUMBER := 0

const ITEM_KEY := "key"
const ITEM_TIER := "tier"
const ITEM_VALUE := "value"
const ITEM_WEIGHT := "weight"

const WEIGHT_FORMAT := "--- Weight %s/%s kg ---"
const DEFAULT_CAPACITY := 100

# Tween Pram
const TWEEN_DURATION := 0.8
const SHOW_POS := Vector2(0, 0)
const HIDE_POS := Vector2(0, -720)

# each number is multiplyed by 0.2 for the ratio. using intergets for better precision
# so 1 means under 0.2
const EXTRACTION_BAR_COLOR_RATIOS := {
	1 : FIRST_COLOR,
	2 : SECOND_COLOR,
	3 : THIRD_COLOR,
	4 : FOURTH_COLOR,
	5 : FITH_COLOR
}

@export var pod : StaticBody3D
@export var ui_root : MarginContainer

@export var move_cell_scene : PackedScene

@export_group("Authorisations")
@export var extraction_auth : AuthorisationData
@export var deployment_auth : AuthorisationData

@export_group("UI Type")
@export var title : Label
@export var box_title : Label
@export var origin_title : Label
@export var button_label : Label

@export_group("Move UI")
@export var total_weight : TextureRect
@export var item_tip : CanvasLayer
@export var extraction_bar : ProgressBar
@export var weight_label : Label
@export var help_display : PanelContainer
@export var sector_hflow : HFlowContainer
@export var extraction_hflow : HFlowContainer

var to_storage_lookup := {
	false : Global.extraction_storage,
	true : Global.deploy_storage
}

var storage_cells := {}
var extraction_cells := {}


func _ready() -> void:
	var authorisation : AuthorisationData
	if Global.at_ship:
		authorisation = deployment_auth
	else:
		authorisation = extraction_auth
	
	var move_capacity_level = Global.council_authorisations[authorisation.key] as int
	if move_capacity_level <= 0:
		extraction_bar.max_value = DEFAULT_CAPACITY
	else:
		var auth_level := authorisation.levels[move_capacity_level - 1]
		var move_capacity := auth_level.unlocks[MOVE_LIMIT_STAT_INDEX].stat_value
		extraction_bar.max_value = move_capacity
	
	extraction_bar.value = 0
	
	set_process(false)
	storage_cells = Storage.load_all_cells(
		sector_hflow, move_cell_scene, item_tip, self)
	extraction_cells = Storage.load_all_cells(
		extraction_hflow, move_cell_scene, item_tip, self)
	
	for key : String in extraction_cells:
		var cell : ExtractionCell = extraction_cells[key]
		cell.in_storage = false
	
	var ui_text = DISPLAY_STRINGS[KEY_EXTRACTION]
	
	if Global.at_ship:
		ui_text = DISPLAY_STRINGS[KEY_DEPLOYING]
	
	title.text = ui_text[KEY_TITLE]
	box_title.text = ui_text[KEY_BOX]
	origin_title.text = ui_text[KEY_ORIGIN]
	button_label.text = ui_text[KEY_BUTTON]


func _process(_delta: float) -> void:
	if extraction_bar.value > 0 and extraction_bar.value < extraction_bar.max_value:
		var extraction_weight_ratio = extraction_bar.value / extraction_bar.max_value
		var color_key = int(ceil(extraction_weight_ratio / FITHS_RATIO_DIVISOR))
		
		extraction_bar.modulate = EXTRACTION_BAR_COLOR_RATIOS[color_key]
	
	elif extraction_bar.value == extraction_bar.max_value:
		extraction_bar.modulate = MAX_COLOR
	
	if Input.is_action_just_pressed(CLOSE_UI_INPUT):
		close_ui()


# General loading and functoins -----------------------------------------------
func close_ui(forced = false) -> void:
	if move_tween_playing and not forced:
		return
	
	if Global.at_ship:
		Global.ship_storage = HelperFunctions.merge_storage(
			_get_from_storage(),
			_get_to_storage()
			)
	else:
		Global.sector_storage = HelperFunctions.merge_storage(
			_get_from_storage(),
			_get_to_storage()
			)
	
	_set_open_or_close(false)


func open_ui() -> void:
	if move_tween_playing:
		return
	
	_take_back_selection()
	_update_weight_bar()
	
	_set_open_or_close(true)
	load_extraction_cells()


# takes the remembered selection out of the storage again, limited to what is still there
func _take_back_selection() -> void:
	var to_storage: Dictionary = _get_to_storage()
	var from_storage: Dictionary = _get_from_storage()
	
	for tier in to_storage:
		for item_name in to_storage[tier].keys():
			# items that were renamed or removed can still be in old saves
			if not DataRegistry.items.has(item_name):
				to_storage[tier].erase(item_name)
				continue
			
			var item_data : ItemData = DataRegistry.items[item_name]
			var amount := mini(
				to_storage[tier][item_name],
				HelperFunctions.get_item_amount(item_data, from_storage)
				)
			
			if amount <= 0:
				to_storage[tier].erase(item_name)
				continue
			
			to_storage[tier][item_name] = amount
			HelperFunctions.remove_item_from_storage(item_data, amount, from_storage)


# sets the bar to the real weight of everything selected
func _update_weight_bar() -> void:
	var selected_weight := 0
	var selected_items := HelperFunctions.get_item_from_storage(_get_to_storage())
	
	for item_name in selected_items:
		if DataRegistry.items.has(item_name):
			selected_weight += selected_items[item_name] * DataRegistry.items[item_name].weight
	
	extraction_bar.value = selected_weight


## called when the shield breaks to pack the best items without the player
func pack_for_forced_extraction() -> void:
	# a closed menu already gave its selection back, so keeping it would copy the items
	if not Global.extraction_open:
		for tier in _get_to_storage():
			_get_to_storage()[tier].clear()
		_update_weight_bar()
	
	_on_best_value_pressed()


func _set_open_or_close(toggle : bool) -> void:
	hide_or_show_tween(
		ui_root,
		SHOW_POS if toggle else HIDE_POS,
		toggle
		)
	
	Global.ui_open = toggle
	Global.extraction_open = toggle
	set_open_timescale(toggle)
	set_process(toggle)
	HelperFunctions.set_mouse_captured(true, not toggle)


func load_extraction_cells() -> void:
	var storage_items = HelperFunctions.get_item_from_storage(
		_get_from_storage()
		)
	
	for item in storage_items:
		if item not in DataRegistry.items:
			push_error(ERR_INVALID_ITEM, item)
	
	# every cell updates so items that ran out are hidden
	for item in storage_cells:
		storage_cells[item].update_amount()
		extraction_cells[item].update_amount()
	
	total_weight.update_weight_label()
	
	weight_label.text = WEIGHT_FORMAT % [
		HelperFunctions.return_amount_shorthand(extraction_bar.value), 
		HelperFunctions.return_amount_shorthand(extraction_bar.max_value)
		]


# Extract and Cancel Buttons --------------------------------------------------
func _on_extract_button_pressed() -> void:
	if Global.at_ship:
		# close_ui() would put the deploying items back on the ship and copy them
		_set_open_or_close(false)
		pod.deploy()
	else:
		close_ui(true)
		pod.extract()


func _on_cancel_button_pressed() -> void:
	close_ui()


# Moving items and checking ---------------------------------------------------
func move_item(in_storage : bool, move_amount : int, item : ItemData) -> void:
	if not item:
		return
	
	var storage_dict: Dictionary = _get_from_storage() if in_storage else _get_to_storage()
	var tier_dict: Dictionary = storage_dict.get(item.tier, {})
	var item_amount = tier_dict.get(item.key, 0)
	
	if item_amount <= 0:
		return
	
	if move_amount > item_amount:
		move_amount = item_amount
	
	if move_amount == MAX_MOVE_AMOUNT_NUMBER:
		move_amount = item_amount
	
	var move_weight : int = move_amount * item.weight
	
	if in_storage:
		if move_weight > extraction_bar.max_value - extraction_bar.value:
			var remaining_weight = extraction_bar.max_value - extraction_bar.value
			move_amount = floori(remaining_weight / item.weight)
			move_weight = move_amount * item.weight
		
		if move_amount != 0:
			HelperFunctions.add_item_to_storage(
				item, 
				move_amount, 
				_get_to_storage()
				)
			HelperFunctions.remove_item_from_storage(
				item,
				move_amount, 
				_get_from_storage()
				)
			storage_cells[item.key].update_amount()
			extraction_cells[item.key].update_amount()
			extraction_bar.value += move_weight
		
	else:
		HelperFunctions.add_item_to_storage(
			item, 
			move_amount, 
			_get_from_storage()
			)
		HelperFunctions.remove_item_from_storage(
			item, 
			move_amount, 
			_get_to_storage()
			)
		storage_cells[item.key].update_amount()
		extraction_cells[item.key].update_amount()
		extraction_bar.value -= move_weight
	
	total_weight.update_weight_label()
	weight_label.text = WEIGHT_FORMAT % [int(extraction_bar.value), int(extraction_bar.max_value)]


# Preset buttons --------------------------------------------------------------
func _on_most_valuable_preset_pressed() -> void:
	var remaining_storage = extraction_bar.max_value - extraction_bar.value
	if not remaining_storage:
		return
	var item_array = get_item_array()
	item_array.sort_custom(sort_value_then_tier)
	move_over_items(item_array)


func _on_highest_tier_preset_pressed() -> void:
	var remaining_storage = extraction_bar.max_value - extraction_bar.value
	if not remaining_storage:
		return
	
	var item_array = get_item_array()
	item_array.sort_custom(sort_tier_then_value)
	move_over_items(item_array)


func _on_most_items_preset_pressed() -> void:
	var remaining_storage = extraction_bar.max_value - extraction_bar.value
	if not remaining_storage:
		return
	
	var item_array = get_item_array()
	item_array.sort_custom(sort_least_weight_then_value)
	move_over_items(item_array)


func _on_best_value_pressed() -> void:
	var remaining_storage = extraction_bar.max_value - extraction_bar.value
	if not remaining_storage:
		return
	
	var item_array = get_item_array()
	item_array.sort_custom(sort_ratio_then_tier)
	move_over_items(item_array)


func _on_clear_selection_pressed() -> void:
	var items = HelperFunctions.get_item_from_storage(_get_to_storage())
	for item in items:
		if not DataRegistry.items.has(item):
			continue
		move_item(false, MAX_MOVE_AMOUNT_NUMBER, DataRegistry.items[item])


func get_item_array() -> Array[Dictionary]:
	var sector_items = HelperFunctions.get_item_from_storage(_get_from_storage())
	var item_list : Array[Dictionary]
	for item in sector_items:
		if not DataRegistry.items.has(item):
			continue
		var item_data : ItemData = DataRegistry.items[item]
		item_list.append({
			ITEM_KEY : item,
			ITEM_TIER : item_data.tier,
			ITEM_VALUE : item_data.value,
			ITEM_WEIGHT : item_data.weight
		})
	return item_list


# Sorting functions ----------------------------------------------------------
func sort_value_then_tier(item_1, item_2) -> bool:
	# Highest value first, then highest tier
	if item_1[ITEM_VALUE] != item_2[ITEM_VALUE]:
		return item_1[ITEM_VALUE] > item_2[ITEM_VALUE]
	return item_1[ITEM_TIER] > item_2[ITEM_TIER]


# Highest tier first, then highest value
func sort_tier_then_value(item_1, item_2) -> bool:
	if item_1[ITEM_TIER] != item_2[ITEM_TIER]:
		return item_1[ITEM_TIER] > item_2[ITEM_TIER]
	return item_1[ITEM_VALUE] > item_2[ITEM_VALUE]


# lightest items first then highest value
func sort_least_weight_then_value(item_1, item_2) -> bool:
	if item_1[ITEM_WEIGHT] != item_2[ITEM_WEIGHT]:
		return item_1[ITEM_WEIGHT] < item_2[ITEM_WEIGHT]
	return item_1[ITEM_VALUE] > item_2[ITEM_VALUE]


# best value per weight first, then highest tier
func sort_ratio_then_tier(item_1, item_2) -> bool:
	var ratio_one = item_1[ITEM_VALUE] / item_1[ITEM_WEIGHT]
	var ratio_two = item_2[ITEM_VALUE] / item_2[ITEM_WEIGHT]
	
	if not is_equal_approx(ratio_one, ratio_two):
		return ratio_one > ratio_two
	return item_1[ITEM_TIER] > item_2[ITEM_TIER]


# Moves over all items in an array generated by the preset functions
func move_over_items(item_array : Array[Dictionary]) -> void:
	var remaining_weight : int = int(extraction_bar.max_value - extraction_bar.value)
	for item_values in item_array:
		if remaining_weight == 0:
			break
		var item_data : ItemData = DataRegistry.items[item_values[ITEM_KEY]]
		var storage_items : int = HelperFunctions.get_item_amount(item_data)
		var fit_items : int = floori(float(remaining_weight) / float(item_data.weight))
		
		if fit_items <= storage_items:
			remaining_weight -= fit_items * item_data.weight
			extraction_bar.value += fit_items * item_data.weight
		else:
			remaining_weight -= storage_items * item_data.weight
			extraction_bar.value += storage_items * item_data.weight
			fit_items = storage_items
		
		HelperFunctions.remove_item_from_storage(item_data, fit_items)
		HelperFunctions.add_item_to_storage(
			item_data, 
			fit_items, 
			_get_to_storage()
			)
		storage_cells[item_data.key].update_amount()
		extraction_cells[item_data.key].update_amount()
	
	total_weight.update_weight_label()
	weight_label.text = WEIGHT_FORMAT % [int(extraction_bar.value), int(extraction_bar.max_value)]


# Storage Aquistion ---------------------------------------------------------
# Returns the correct and accurate storage bassed on where the game is
func _get_from_storage() -> Dictionary:
	return Global.ship_storage if Global.at_ship else Global.sector_storage


func _get_to_storage() -> Dictionary:
	return Global.deploy_storage if Global.at_ship else Global.extraction_storage
