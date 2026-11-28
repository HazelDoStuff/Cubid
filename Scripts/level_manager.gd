extends Node

signal level_changed(level: Node)

var container: Node2D
var player: PlatformerController
var current_level: Node
var current_path: String = ""
var current_spawn: StringName = &"PlayerSpawn"
var switching: bool = false
var portal_lockout: float = 0.4
var unlock_time_msec: int = 0


func register(level_container: Node2D, player_node: PlatformerController) -> void:
	container = level_container
	player = player_node
	if not player.died.is_connected(reload_level):
		player.died.connect(reload_level)


func change_level(scene_path: String, spawn_name: StringName = &"PlayerSpawn", keep_velocity: bool = false) -> void:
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
