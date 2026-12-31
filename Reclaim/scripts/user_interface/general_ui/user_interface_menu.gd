class_name UserInterfaceMenu
extends Node

const CLOSE_UI_INPUT: StringName = &"close_ui"
const UI_MENU_OPEN_TIMESCALE := 0.3
const PROP_POSITION := "position"
const TWEEN_IN_TIME := 0.5

@export var is_storage := false

var move_tween_playing := false
var move_tween : Tween


func _enter_tree() -> void:
	if not is_storage:
		process_mode = Node.PROCESS_MODE_ALWAYS


func set_open_timescale(toggle : bool) -> void:
	if Global.at_ship:
		return
	
	if not toggle:
		Global.set_time_scale()
	else:
		Global.set_time_scale(UI_MENU_OPEN_TIMESCALE)


## Base tween settings for all UI menus
func hide_or_show_tween(
	target : Node, 
	target_pos : Vector2, 
	is_show : bool
) -> void:
	
	move_tween_playing = true
	
	if is_show:
		target.visible = true
	
	# a forced close can happen while the menu is still sliding open
	if move_tween and move_tween.is_valid():
		move_tween.kill()
	
	move_tween = create_tween()
	move_tween.set_ignore_time_scale(true)
	move_tween.set_ease(Tween.EASE_OUT)
	move_tween.set_trans(Tween.TRANS_CUBIC)
	move_tween.tween_property(target, PROP_POSITION, target_pos, TWEEN_IN_TIME)
	
	await move_tween.finished
	
	if not is_show:
		target.visible = false
	
	move_tween_playing = false
