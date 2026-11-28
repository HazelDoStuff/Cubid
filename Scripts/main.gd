extends Node2D

@export_file("*.tscn") var first_level: String

@onready var level_container: Node2D = $LevelContainer
@onready var player: PlatformerController = $Player


func _ready() -> void:
	LevelManager.register(level_container, player)
	LevelManager.change_level(first_level)
