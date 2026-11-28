class_name GravitySwapPower
extends Power

@export var require_ground: bool = true


func _init() -> void:
	display_name = "Gravity Swap"
	cooldown = 0.2
	color = Color(1.0, 0.485, 0.431, 1.0)


func can_activate(player: PlatformerController) -> bool:
	return player.is_on_floor() or not require_ground


func activate(player: PlatformerController) -> void:
	player.flip_gravity()
