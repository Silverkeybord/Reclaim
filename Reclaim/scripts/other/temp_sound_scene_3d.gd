extends AudioStreamPlayer3D


# also runs when a scene change cuts the sound off, so it never stays counted
func _exit_tree() -> void:
	HelperFunctions.sounds = maxi(HelperFunctions.sounds - 1, 0)


func _on_finished() -> void:
	queue_free()
