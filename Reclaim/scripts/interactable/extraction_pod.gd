class_name ExtractionPod
extends StaticBody3D

@export var extraction_ui : MoveUI
@export var sector_elements : Node3D
@export var crafting_table : StaticBody3D
@export var storage_container : StaticBody3D


func interact() -> void:
	extraction_ui.open_ui()


func extract() -> void:
	if Global.just_extracted:
		return
	
	HelperFunctions.set_mouse_captured(true, true)
	Global.just_extracted = true
	Global.major_animation_playing = true
	Global.sector_storage = HelperFunctions.get_clean_storage()
	 
	# forced, because a menu that is still sliding open would refuse to close
	if Global.ui_open:
		if Global.storage_open:
			storage_container.storage_ui.close_ui(true)
		if Global.crafting_open:
			crafting_table.crafting_ui.close_ui(true)
		if Global.extraction_open:
			extraction_ui.close_ui(true)
	
	sector_elements.extract_animation()
