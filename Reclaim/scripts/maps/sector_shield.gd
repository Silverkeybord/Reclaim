class_name SectorShield
extends Node3D

const PLAYER_GROUP_NAME := "player"
const ENEMY_METADATA_KEY := "enemy"

const BASE_HEAL_AMOUNT := 5.0
const BASE_HEAL_INTERVAL := 2.5
const SHIELD_HEALTH_STAT_INDEX := 0

@export var sector_elements : Node3D
@export var extraction_pod : StaticBody3D
@export var run_ui : Control
@export var overdrive_timer : Timer
@export var shield_authorisation : AuthorisationData

@export_group("Shield Health")
@export var shield_health : float = 100
@export var max_shield_health : float = 100

@export_group("Heal Varibles")
@export var heal_interval : float = BASE_HEAL_INTERVAL
@export var heal_amount : float = BASE_HEAL_AMOUNT
@export var heal_timer : Timer

@export_group("Top View Build Cutoff")
@export var outter_cutoff : CSGMesh3D
@export var inner_cutoff : CSGMesh3D

var shield_overdrive := false
var last_top_view := false


func _ready() -> void:
	var shield_strength_level = Global.council_authorisations[shield_authorisation.key] as int
	# level 0 has no upgrade yet, so it keeps the starting max_shield_health
	if shield_strength_level > 0:
		var auth_level := shield_authorisation.levels[shield_strength_level - 1]
		max_shield_health = auth_level.unlocks[SHIELD_HEALTH_STAT_INDEX].stat_value
	
	shield_health = max_shield_health
	heal_timer.wait_time = heal_interval


func _process(_delta: float) -> void:
	if last_top_view != Global.top_down_build_view:
		toggle_cutoff()
	
	last_top_view = Global.top_down_build_view


func hit_shield(damage : float) -> void:
	# the player is already leaving so the shield can't break anymore
	if Global.just_extracted:
		return
	
	if shield_health - damage < 0:
		shield_health = 0
		if not shield_overdrive:
			_start_overdrive()
	else:
		shield_health -= damage
	
	if not shield_overdrive:
		heal_timer.start()
	
	if run_ui:
		run_ui.update_visuals(damage)


func heal_shield(heal : float) -> void:
	if shield_health == max_shield_health or shield_overdrive:
		return
	
	if shield_health + heal > max_shield_health:
		shield_health = max_shield_health
	else:
		heal_timer.start()
		shield_health += heal
	
	run_ui.update_visuals(heal, false)


func _on_shield_area_body_entered(body: Node3D) -> void:
	if body in get_tree().get_nodes_in_group(PLAYER_GROUP_NAME):
		body.pick_up_area.monitoring = false
		body.in_shield = true
	
	elif body.has_meta(ENEMY_METADATA_KEY):
		body.can_attack = true
		body.start_attacking()


func _on_shield_area_body_exited(body: Node3D) -> void:
	if body in get_tree().get_nodes_in_group(PLAYER_GROUP_NAME):
		body.pick_up_area.monitoring = true
		body.in_shield = false
		
	elif body.has_meta(ENEMY_METADATA_KEY):
		body.can_attack = false
		body.stop_attacking()


func _on_heal_timer_timeout() -> void:	
	heal_timer.wait_time = heal_interval
	heal_shield(heal_amount)


func _start_overdrive() -> void:
	Global.shield_overdrive = true
	shield_overdrive = true
	overdrive_timer.start()
	
	sector_elements.start_overdrive()
	run_ui.start_overdrive()


func _on_overdrive_timer_timeout() -> void:
	Global.shield_overdrive = false
	if not extraction_pod or Global.just_extracted:
		return
	
	# unfinished crafts give their ingredients back so they can be packed too
	get_tree().call_group(Global.GROUP_CRAFT_QUEUE, &"refund_and_remove")
	extraction_pod.extraction_ui.pack_for_forced_extraction()
	extraction_pod.extract()


# called from player
func toggle_cutoff() -> void:
	if Global.top_down_build_view:
		inner_cutoff.visible = true
		outter_cutoff.visible = true
	else:
		inner_cutoff.visible = false
		outter_cutoff.visible = false
