extends Node

signal level_changed(level: Node)

const MENU_SCENE := "res://Scenes/main_menu.tscn"
const GAME_SCENE := "res://Scenes/main.tscn"
const LEVELS_DIR := "res://Levels"

var level_paths: Array[String] = []
var start_level_path: String = ""

var container: Node2D
var player: PlatformerController
var current_level: Node
var current_path: String = ""
var current_spawn: StringName = &"PlayerSpawn"
var switching: bool = false
var portal_lockout: float = 0.4
var unlock_time_msec: int = 0


func _ready() -> void:
	refresh_levels()


func register(level_container: Node2D, player_node: PlatformerController) -> void:
	container = level_container
	player = player_node
	if not player.died.is_connected(reload_level):
		player.died.connect(reload_level)


func change_level(scene_path: String, spawn_name: StringName = &"PlayerSpawn", keep_velocity: bool = false) -> void:
	scene_path = normalize_path(scene_path)
	if scene_path == MENU_SCENE:
		go_to_menu()
		return
	if switching or scene_path.is_empty() or container == null:
		return
	if Time.get_ticks_msec() < unlock_time_msec:
		return
	switching = true
	swap_level.call_deferred(scene_path, spawn_name, keep_velocity)


func swap_level(scene_path: String, spawn_name: StringName, keep_velocity: bool) -> void:
	var scene := load(scene_path) as PackedScene
	if scene == null:
		switching = false
		return
	if current_level != null:
		container.remove_child(current_level)
		current_level.queue_free()
	current_path = scene_path
	current_spawn = spawn_name
	current_level = scene.instantiate()
	container.add_child(current_level)
	var spawn := current_level.find_child(spawn_name, true, false) as Node2D
	if spawn != null:
		player.global_position = spawn.global_position
	player.set_gravity(Vector2.DOWN, false)
	if not keep_velocity:
		player.local_velocity = Vector2.ZERO
		player.velocity = Vector2.ZERO
	var cameras := current_level.find_children("*", "Camera2D", true, false)
	if not cameras.is_empty():
		(cameras[0] as Camera2D).make_current()
	unlock_time_msec = Time.get_ticks_msec() + int(portal_lockout * 1000.0)
	switching = false
	level_changed.emit(current_level)


func reload_level() -> void:
	if switching or current_path.is_empty():
		return
	switching = true
	swap_level.call_deferred(current_path, current_spawn, false)


func refresh_levels() -> void:
	level_paths.clear()
	var dir := DirAccess.open(LEVELS_DIR)
	if dir == null:
		return
	var pattern := RegEx.new()
	pattern.compile("^L\\d+[A-Za-z]*\\.tscn$")
	for file_name in dir.get_files():
		var clean := file_name.trim_suffix(".remap")
		if pattern.search(clean) != null:
			level_paths.append(LEVELS_DIR + "/" + clean)
	level_paths.sort_custom(level_less)


func level_label(path: String) -> String:
	return path.get_file().trim_prefix("L").trim_suffix(".tscn")


func level_number(path: String) -> int:
	return level_label(path).to_int()


func level_suffix(path: String) -> String:
	var label := level_label(path)
	var i := 0
	while i < label.length() and label[i] >= "0" and label[i] <= "9":
		i += 1
	return label.substr(i)


func level_less(a: String, b: String) -> bool:
	var number_a := level_number(a)
	var number_b := level_number(b)
	if number_a != number_b:
		return number_a < number_b
	return level_suffix(a) < level_suffix(b)


func level_path(index: int) -> String:
	if index < 0 or index >= level_paths.size():
		return ""
	return level_paths[index]


func level_index(path: String) -> int:
	return level_paths.find(normalize_path(path))


func normalize_path(path: String) -> String:
	if path.begins_with("uid://"):
		var id := ResourceUID.text_to_id(path)
		if ResourceUID.has_id(id):
			return ResourceUID.get_id_path(id)
	return path


func start_game(index: int) -> void:
	if level_path(index).is_empty():
		return
	start_level_path = level_path(index)
	reset_state()
	get_tree().change_scene_to_file.call_deferred(GAME_SCENE)


func go_to_menu() -> void:
	start_level_path = ""
	reset_state()
	get_tree().change_scene_to_file.call_deferred(MENU_SCENE)


func reset_state() -> void:
	container = null
	player = null
	current_level = null
	current_path = ""
	switching = false
	unlock_time_msec = 0
