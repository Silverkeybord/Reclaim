class_name DeployPod
extends StaticBody3D

const SHIP_TIER_AUTHORISATION : AuthorisationData = preload(
	"res://data/authorisation/ship_tier.tres"
	)
const METHOD_FLASH_OBJECTIVE : StringName = &"flash_objective"

const FADE_TIME := 0.5
const NORMAL_MODULATE := Color(1, 1, 1, 1)
const HIDDEN_MODULATE := Color(1, 1, 1, 0)
const PROP_MODULATE : String = "modulate"

@export var color_rect : ColorRect
@export var deploy_ui : MoveUI

var deploying: bool = false


func interact() -> void:
	if deploying:
		return
	
	# ship tier 1 is what unlocks the first sector
	if int(Global.council_authorisations.get(SHIP_TIER_AUTHORISATION.key, 0)) <= 0:
		get_tree().call_group(TutorialHandeler.GROUP_TUTORIAL, METHOD_FLASH_OBJECTIVE)
		return
	
	if Global.first_play:
		Global.first_play = false
		_pack_starter_resources()
		deploy()
	else:
		Global.save_game()
		deploy_ui.open_ui()


# packed like a normal loadout, so quitting in the first run doesn't lose them
func _pack_starter_resources() -> void:
	for item_key : String in Global.STARTER_RESOURCES:
		HelperFunctions.add_item_to_storage(
			DataRegistry.items.get(item_key),
			Global.STARTER_RESOURCES[item_key],
			Global.deploy_storage
			)


func deploy() -> void:
	if deploying:
		return
	
	deploying = true
	Global.deploying = true
	# crafts left in the queue would be lost with the ship scene
	get_tree().call_group(Global.GROUP_CRAFT_QUEUE, &"refund_and_remove")
	
	color_rect.visible = true
	var fade_in_tween = create_tween()
	fade_in_tween.tween_property(color_rect, PROP_MODULATE, NORMAL_MODULATE, FADE_TIME)
	
	# deploy_storage stays as a record of what left the ship until the player is back
	Global.sector_storage = Global.deploy_storage.duplicate(true)
	
	await fade_in_tween.finished
	color_rect.visible = false
	color_rect.modulate = HIDDEN_MODULATE
	
	get_tree().change_scene_to_packed(Global.selected_sector_path)
	Global.at_ship = false
	Global.deploying = false
