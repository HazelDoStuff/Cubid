class_name Power
extends Resource

@export var display_name: String = "Power"
@export var cooldown: float = 0.0
@export_file("*.tscn") var unlock_level: String = ""
@export var color: Color = Color.WHITE
@export var activate_sound: AudioStream
@export var sound_volume_db: float = 0.0
@export_range(0.0, 0.5, 0.01) var pitch_variation: float = 0.04
@export_range(0.0, 12.0, 0.1) var volume_variation_db: float = 1.0


func can_activate(_player: PlatformerController) -> bool:
	return true


func activate(_player: PlatformerController) -> void:
	pass
