class_name ShiftIndicator
extends Node2D

@export var player: PlatformerController
@export var radius: float = 3.5
@export var outline_width: float = 1.0
@export var max_distance: float = 1200.0
@export var fade_speed: float = 10.0
@export var pulse_speed: float = 7.0
@export var pulse_amount: float = 0.18

var power_manager: PowerManager
var draw_color: Color = Color.WHITE
var target_alpha: float = 0.0
var time: float = 0.0


func _ready() -> void:
	z_index = 15
	modulate.a = 0.0
	if player == null:
		player = get_parent().get_node_or_null("Player") as PlatformerController
	if player == null:
		return
	for child in player.get_children():
		if child is PowerManager:
			power_manager = child
			break
	queue_redraw()


func _physics_process(delta: float) -> void:
	time += delta
	target_alpha = 0.0
	update_target()
	modulate.a = move_toward(modulate.a, target_alpha, fade_speed * delta)
	scale = Vector2.ONE * (1.0 + sin(time * pulse_speed) * pulse_amount)


func update_target() -> void:
	if player == null or power_manager == null:
		return
	var power := power_manager.current_power as WallShiftPower
	if power == null or power_manager.cooldown_timer > 0.0 or not power.can_activate(player):
		return
	var side := player.move_input if player.move_input != 0.0 else player.facing
	var direction := player.gravity_vector.rotated(-signf(side) * PI * 0.5)
	var origin := player.global_position
	var query := PhysicsRayQueryParameters2D.create(origin, origin + direction * max_distance, player.collision_mask, [player.get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	global_position = hit.position + hit.normal * radius
	if power.color != draw_color:
		draw_color = power.color
		queue_redraw()
	target_alpha = 1.0


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(draw_color, 0.35))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, draw_color, outline_width)
