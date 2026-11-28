class_name JuiceManager
extends Node

@export var player: PlatformerController
@export var default_color: Color = Color(0.2, 0.9, 1.0)
@export var dust_color: Color = Color(0.85, 0.85, 0.95, 0.8)
@export var feet_offset: float = 8.0

@export_group("Screen Shake")
@export var max_shake: float = 6.0
@export var shake_decay: float = 2.4
@export var death_shake: float = 0.7
@export var land_shake: float = 0.2
@export var flip_shake: float = 0.25
@export var unlock_shake: float = 0.5

@export_group("Squash And Stretch")
@export var jump_stretch: Vector2 = Vector2(0.65, 1.45)
@export var land_squash: Vector2 = Vector2(1.55, 0.55)
@export var flip_punch: Vector2 = Vector2(1.3, 0.7)
@export var squash_recovery: float = 0.28
@export var squash_hold_time: float = 0.04
@export var spin_time: float = 0.18
@export var min_land_amount: float = 0.35
@export var anchor_to_feet: bool = true
@export var min_land_speed: float = 140.0
@export var max_land_speed: float = 700.0

@export_group("Flashes")
@export var death_flash_alpha: float = 0.35
@export var death_flash_time: float = 0.2
@export var flip_flash_alpha: float = 0.15
@export var flip_flash_time: float = 0.15
@export var unlock_flash_alpha: float = 0.5
@export var unlock_flash_time: float = 0.35
@export var arrival_fade_alpha: float = 0.5
@export var arrival_fade_time: float = 0.15

@export_group("Particles")
@export var death_particles: int = 30
@export var dust_particles: int = 6
@export var flip_particles: int = 16
@export var unlock_particles: int = 48

@export_group("Jump Ring")
@export var jump_ring_color: Color = Color(1.0, 1.0, 1.0, 0.9)
@export var ring_start_radius: float = 4.0
@export var ring_end_radius: float = 22.0
@export var ring_flatness: float = 0.3
@export var ring_time: float = 0.3
@export var ring_width: float = 2.0
@export var ring_segments: int = 28
@export var air_ring_size_multiplier: float = 1.3

var sprite: Sprite2D
var sprite_base_position: Vector2 = Vector2.ZERO
var spin_tween: Tween
var last_rotation: float = 0.0
var power_manager: PowerManager
var fade_ramp: Gradient
var flash_rect: ColorRect
var flash_tween: Tween
var scale_tween: Tween
var trauma: float = 0.0
var shaken_camera: Camera2D
var applied_offset: Vector2 = Vector2.ZERO
var just_died: bool = false


func _ready() -> void:
	if player == null:
		player = get_parent().get_node_or_null("Player") as PlatformerController
	if player == null:
		return
	sprite = player.get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		sprite_base_position = sprite.position
	for child in player.get_children():
		if child is PowerManager:
			power_manager = child
			break
	build_fade_ramp()
	build_overlay()
	player.died.connect(on_died)
	player.jumped.connect(on_jumped)
	player.air_jumped.connect(on_air_jumped)
	player.landed.connect(on_landed)
	player.gravity_changed.connect(on_gravity_changed)
	LevelManager.level_changed.connect(on_level_changed)
	if power_manager != null:
		power_manager.power_unlocked.connect(on_power_unlocked)


func _process(delta: float) -> void:
	trauma = maxf(trauma - shake_decay * delta, 0.0)
	var cam := get_viewport().get_camera_2d()
	if cam != shaken_camera:
		shaken_camera = cam
		applied_offset = Vector2.ZERO
	if cam == null:
		return
	var target := Vector2.ZERO
	if trauma > 0.0:
		target = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * max_shake * trauma * trauma
		target = target.round()
	cam.offset += target - applied_offset
	applied_offset = target


func build_fade_ramp() -> void:
	fade_ramp = Gradient.new()
	fade_ramp.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	fade_ramp.offsets = PackedFloat32Array([0.0, 1.0])


func build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	flash_rect = ColorRect.new()
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	layer.add_child(flash_rect)


func power_color() -> Color:
	if power_manager != null and power_manager.current_power != null:
		return power_manager.current_power.color
	return default_color


func feet_position() -> Vector2:
	return player.global_position + player.gravity_vector * feet_offset


func add_shake(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func flash(color: Color, alpha: float, time: float) -> void:
	if flash_rect == null or alpha <= 0.0:
		return
	if flash_tween != null:
		flash_tween.kill()
	flash_rect.color = Color(color.r, color.g, color.b, alpha)
	flash_tween = create_tween()
	flash_tween.tween_property(flash_rect, "color:a", 0.0, time)


func punch(target_scale: Vector2) -> void:
	if sprite == null:
		return
	if scale_tween != null:
		scale_tween.kill()
	apply_squash(target_scale)
	scale_tween = create_tween()
	scale_tween.tween_interval(squash_hold_time)
	scale_tween.tween_method(apply_squash, target_scale, Vector2.ONE, squash_recovery).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func apply_squash(value: Vector2) -> void:
	if sprite == null:
		return
	sprite.scale = value
	if anchor_to_feet:
		sprite.position.y = sprite_base_position.y + feet_offset * (1.0 - value.y)


func spawn_burst(pos: Vector2, color: Color, amount: int, speed: float, lifetime: float, direction: Vector2 = Vector2.UP, spread: float = 180.0, gravity: float = 0.0, size: Vector2 = Vector2(2.0, 4.0)) -> void:
	var particles := CPUParticles2D.new()
	particles.one_shot = true
	particles.emitting = false
	particles.amount = amount
	particles.lifetime = lifetime
	particles.explosiveness = 1.0
	particles.direction = direction
	particles.spread = spread
	particles.initial_velocity_min = speed * 0.4
	particles.initial_velocity_max = speed
	particles.gravity = Vector2(0.0, gravity)
	particles.scale_amount_min = size.x
	particles.scale_amount_max = size.y
	particles.color = color
	particles.color_ramp = fade_ramp
	particles.z_index = 20
	add_child(particles)
	particles.global_position = pos
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


func spawn_ring(pos: Vector2, color: Color, size_multiplier: float) -> void:
	var line := Line2D.new()
	line.closed = true
	line.width = ring_width
	line.default_color = color
	line.z_index = 20
	add_child(line)
	line.global_position = pos
	line.rotation = player.rotation
	var ring_tween := create_tween()
	ring_tween.tween_method(update_ring.bind(line, color, size_multiplier), 0.0, 1.0, ring_time)
	ring_tween.tween_callback(line.queue_free)


func update_ring(progress: float, line: Line2D, color: Color, size_multiplier: float) -> void:
	var eased := 1.0 - pow(1.0 - progress, 3.0)
	var radius := lerpf(ring_start_radius, ring_end_radius * size_multiplier, eased)
	var points := PackedVector2Array()
	for i in ring_segments:
		var angle := TAU * float(i) / float(ring_segments)
		points.append(Vector2(cos(angle) * radius, sin(angle) * radius * ring_flatness))
	line.points = points
	line.default_color = Color(color.r, color.g, color.b, color.a * (1.0 - progress))
	line.width = lerpf(ring_width, 0.5, progress)


func on_died() -> void:
	just_died = true
	var color := power_color()
	spawn_burst(player.global_position, color, death_particles, 260.0, 0.6, Vector2.UP, 180.0, 420.0, Vector2(2.0, 5.0))
	spawn_burst(player.global_position, Color.WHITE, maxi(int(death_particles * 0.33), 1), 160.0, 0.4, Vector2.UP, 180.0, 0.0, Vector2(1.0, 3.0))
	add_shake(death_shake)
	flash(color, death_flash_alpha, death_flash_time)


func on_jumped() -> void:
	punch(jump_stretch)
	spawn_ring(feet_position(), jump_ring_color, 1.0)


func on_air_jumped() -> void:
	punch(jump_stretch)
	spawn_ring(feet_position(), power_color(), air_ring_size_multiplier)


func on_landed(impact_speed: float) -> void:
	if impact_speed < min_land_speed:
		return
	var amount := clampf(inverse_lerp(min_land_speed, max_land_speed, impact_speed), min_land_amount, 1.0)
	punch(Vector2.ONE.lerp(land_squash, amount))
	spawn_burst(feet_position(), dust_color, dust_particles + int(amount * 6.0), 90.0, 0.4, -player.gravity_vector, 85.0, 0.0, Vector2(1.5, 3.5))
	add_shake(land_shake * amount)


func on_gravity_changed(_direction: Vector2, animate: bool) -> void:
	var new_rotation := player.rotation
	if sprite != null:
		if spin_tween != null:
			spin_tween.kill()
		if animate:
			sprite.rotation = angle_difference(new_rotation, last_rotation)
			spin_tween = create_tween()
			spin_tween.tween_property(sprite, "rotation", 0.0, spin_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			sprite.rotation = 0.0
	last_rotation = new_rotation
	if not animate:
		return
	var color := power_color()
	punch(flip_punch)
	spawn_burst(player.global_position, color, flip_particles, 150.0, 0.35, Vector2.UP, 180.0, 0.0, Vector2(2.0, 4.0))
	flash(color, flip_flash_alpha, flip_flash_time)
	add_shake(flip_shake)


func on_power_unlocked(power: Power) -> void:
	spawn_burst(player.global_position, power.color, unlock_particles, 240.0, 0.8, Vector2.UP, 180.0, 0.0, Vector2(2.0, 5.0))
	flash(power.color, unlock_flash_alpha, unlock_flash_time)
	add_shake(unlock_shake)


func on_level_changed(_level: Node) -> void:
	if just_died:
		just_died = false
		return
	flash(Color.BLACK, arrival_fade_alpha, arrival_fade_time)
