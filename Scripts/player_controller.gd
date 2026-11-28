class_name PlatformerController
extends CharacterBody2D

signal jumped
signal air_jumped
signal landed(impact_speed: float)
signal left_ground
signal gravity_changed(direction: Vector2, animate: bool)
signal died

@export_group("Input")
@export var action_left: StringName = &"left"
@export var action_right: StringName = &"right"
@export var action_jump: StringName = &"jump"
@export_range(0.0, 0.9, 0.01) var input_deadzone: float = 0.2
@export var mirror_controls_upside_down: bool = true

@export_group("Hazards")
@export var hazard_data_name: StringName = &"hazard"

@export_group("Run")
@export var max_speed: float = 280.0
@export var ground_acceleration: float = 2200.0
@export var ground_friction: float = 2600.0
@export var ground_turn_multiplier: float = 1.8

@export_group("Air Control")
@export var air_acceleration: float = 1600.0
@export var air_friction: float = 700.0
@export var air_turn_multiplier: float = 1.2

@export_group("Jump")
@export var jump_height: float = 90.0
@export var time_to_apex: float = 0.38
@export var fall_gravity_multiplier: float = 1.6
@export var jump_cut_multiplier: float = 3.0
@export var max_fall_speed: float = 700.0

@export_group("Apex Modifiers")
@export var apex_threshold: float = 40.0
@export var apex_gravity_multiplier: float = 0.5
@export var apex_acceleration_bonus: float = 1.4

@export_group("Forgiveness")
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.12

@export_group("Air Jumps")
@export var max_air_jumps: int = 0
@export var air_jump_height_multiplier: float = 0.85

var gravity: float:
	get:
		return 2.0 * jump_height / (time_to_apex * time_to_apex)

var jump_velocity: float:
	get:
		return -2.0 * jump_height / time_to_apex

var local_velocity: Vector2 = Vector2.ZERO
var gravity_vector: Vector2 = Vector2.DOWN
var facing: float = 1.0
var move_input: float = 0.0
var coyote_timer: float = 0.0
var buffer_timer: float = 0.0
var air_jumps_left: int = 0
var was_on_floor: bool = false
var last_fall_speed: float = 0.0


func _physics_process(delta: float) -> void:
	read_input()
	update_timers(delta)
	apply_gravity(delta)
	apply_horizontal(delta)
	handle_jump()
	last_fall_speed = local_velocity.y
	velocity = local_velocity.rotated(rotation)
	move_and_slide()
	local_velocity = velocity.rotated(-rotation)
	check_hazards()
	update_ground_state()


func read_input() -> void:
	var raw := Input.get_axis(action_left, action_right)
	move_input = 0.0 if absf(raw) < input_deadzone else raw
	if mirror_controls_upside_down and gravity_vector == Vector2.UP:
		move_input = -move_input
	if move_input != 0.0:
		facing = signf(move_input)
	if Input.is_action_just_pressed(action_jump):
		buffer_timer = jump_buffer_time


func update_timers(delta: float) -> void:
	buffer_timer = maxf(buffer_timer - delta, 0.0)
	if is_on_floor():
		coyote_timer = coyote_time
		air_jumps_left = max_air_jumps
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)


func apply_gravity(delta: float) -> void:
	var fall_velocity := local_velocity.y
	if is_on_floor() and fall_velocity >= 0.0:
		return
	var g := gravity
	if fall_velocity > 0.0:
		g *= fall_gravity_multiplier
	elif not Input.is_action_pressed(action_jump):
		g *= jump_cut_multiplier
	if absf(fall_velocity) < apex_threshold and Input.is_action_pressed(action_jump):
		g *= apex_gravity_multiplier
	local_velocity.y = minf(fall_velocity + g * delta, max_fall_speed)


func apply_horizontal(delta: float) -> void:
	var grounded := is_on_floor()
	var accel := ground_acceleration if grounded else air_acceleration
	var fric := ground_friction if grounded else air_friction
	var turn := ground_turn_multiplier if grounded else air_turn_multiplier
	if not grounded and absf(local_velocity.y) < apex_threshold:
		accel *= apex_acceleration_bonus
	if move_input != 0.0:
		var rate := accel
		if local_velocity.x != 0.0 and signf(local_velocity.x) != signf(move_input):
			rate *= turn
		local_velocity.x = move_toward(local_velocity.x, move_input * max_speed, rate * delta)
	else:
		local_velocity.x = move_toward(local_velocity.x, 0.0, fric * delta)


func handle_jump() -> void:
	if buffer_timer <= 0.0:
		return
	if coyote_timer > 0.0:
		perform_jump(jump_velocity)
		jumped.emit()
	elif air_jumps_left > 0:
		air_jumps_left -= 1
		perform_jump(-sqrt(2.0 * gravity * jump_height * air_jump_height_multiplier))
		air_jumped.emit()


func perform_jump(speed: float) -> void:
	local_velocity.y = speed
	buffer_timer = 0.0
	coyote_timer = 0.0


func update_ground_state() -> void:
	var grounded := is_on_floor()
	if grounded and not was_on_floor:
		landed.emit(last_fall_speed)
	elif not grounded and was_on_floor:
		left_ground.emit()
	was_on_floor = grounded


func check_hazards() -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var layer := collision.get_collider() as TileMapLayer
		if layer == null or layer.tile_set == null:
			continue
		if layer.tile_set.get_custom_data_layer_by_name(hazard_data_name) == -1:
			continue
		var inside_point := collision.get_position() - collision.get_normal()
		var cell := layer.local_to_map(layer.to_local(inside_point))
		var data := layer.get_cell_tile_data(cell)
		if data != null and data.get_custom_data(hazard_data_name):
			died.emit()
			return


func set_gravity(direction: Vector2, animate: bool = true) -> void:
	var snapped_direction := Vector2(roundf(direction.x), roundf(direction.y))
	if snapped_direction == Vector2.ZERO or snapped_direction == gravity_vector:
		return
	var global_velocity := local_velocity.rotated(rotation)
	gravity_vector = snapped_direction
	rotation = gravity_vector.angle() - PI * 0.5
	up_direction = -gravity_vector
	local_velocity = global_velocity.rotated(-rotation)
	gravity_changed.emit(gravity_vector, animate)


func flip_gravity() -> void:
	set_gravity(-gravity_vector)
	local_velocity.y = 0.0
	coyote_timer = 0.0


func shift_gravity(side: float) -> void:
	set_gravity(gravity_vector.rotated(-signf(side) * PI * 0.5))
	local_velocity = Vector2.ZERO
	coyote_timer = 0.0
