class_name LevelPortal
extends Area2D

@export_file("*.tscn") var target_level: String
@export var spawn_name: StringName = &"PlayerSpawn"
@export var keep_velocity: bool = false


func _ready() -> void:
	body_entered.connect(on_body_entered)


func on_body_entered(body: Node2D) -> void:
	if body is PlatformerController:
		LevelManager.change_level(target_level, spawn_name, keep_velocity)
