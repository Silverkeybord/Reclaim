extends Node

enum Stage {
	DIRT,
	AUTH_SHIP_TIER,
	DEPLOY,
	CRAFTING,
	PLACEING,
	TUORIAL_LOOP,
	FINISH,
}

@export_group("Scenes", "scene_")
@export var scene_tutorial_dirt : PackedScene
@export var scene_indicator_arrow : PackedScene

@export_group("References")
@export var tutorial_dirt : Node


func _ready() -> void:
	pass
