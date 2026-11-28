extends Node2D

@export_file("*.tscn") var first_level: String

@onready var level_container: Node2D = $LevelContainer
@onready var player: PlatformerController = $Player


func _ready() -> void:
	LevelManager.register(level_container, player)
	var path := first_level
	if not LevelManager.start_level_path.is_empty():
		path = LevelManager.start_level_path
	LevelManager.change_level(path)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		LevelManager.go_to_menu()
