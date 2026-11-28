class_name Power
extends Resource

@export var display_name: String = "Power"
@export var cooldown: float = 0.0
@export_file("*.tscn") var unlock_level: String = ""
@export var color: Color = Color.WHITE


func can_activate(_player: PlatformerController) -> bool:
	return true


func activate(_player: PlatformerController) -> void:
	pass
