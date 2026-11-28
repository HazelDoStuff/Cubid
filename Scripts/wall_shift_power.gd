class_name WallShiftPower
extends Power

@export var require_ground: bool = true


func _init() -> void:
	display_name = "Floor Reversal"
	cooldown = 0.25
	color = Color(0.0, 0.78, 0.705, 1.0)


func can_activate(player: PlatformerController) -> bool:
	return player.is_on_floor() or not require_ground


func activate(player: PlatformerController) -> void:
	var side := player.move_input if player.move_input != 0.0 else player.facing
	player.shift_gravity(side)
