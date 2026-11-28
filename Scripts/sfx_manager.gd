class_name SfxManager
extends Node

@export var player: PlatformerController
@export var bus_name: StringName = &"Master"

@export_group("Jump")
@export var jump_sound: AudioStream
@export var jump_volume_db: float = 0.0
@export_range(0.0, 0.5, 0.01) var jump_pitch_variation: float = 0.08
@export_range(0.0, 12.0, 0.1) var jump_volume_variation_db: float = 1.5

@export_group("Death")
@export var death_sound: AudioStream
@export var death_volume_db: float = 0.0
@export_range(0.0, 0.5, 0.01) var death_pitch_variation: float = 0.05
@export_range(0.0, 12.0, 0.1) var death_volume_variation_db: float = 1.0

var power_manager: PowerManager
var last_pitch: Dictionary = {}


func _ready() -> void:
	if player == null:
		player = get_parent().get_node_or_null("Player") as PlatformerController
	if player == null:
		return
	for child in player.get_children():
		if child is PowerManager:
			power_manager = child
			break
	player.jumped.connect(on_jumped)
	player.air_jumped.connect(on_jumped)
	player.died.connect(on_died)
	if power_manager != null:
		power_manager.power_used.connect(on_power_used)


func on_jumped() -> void:
	play(jump_sound, jump_volume_db, jump_pitch_variation, jump_volume_variation_db)


func on_died() -> void:
	play(death_sound, death_volume_db, death_pitch_variation, death_volume_variation_db)


func on_power_used(power: Power) -> void:
	play(power.activate_sound, power.sound_volume_db, power.pitch_variation, power.volume_variation_db)


func pick_pitch(stream: AudioStream, amount: float) -> float:
	var pitch := 1.0
	for attempt in 4:
		pitch = 1.0 + randf_range(-amount, amount)
		if absf(pitch - float(last_pitch.get(stream, 0.0))) >= amount * 0.5:
			break
	last_pitch[stream] = pitch
	return pitch


func play(stream: AudioStream, volume_db: float, pitch_amount: float, volume_amount: float) -> void:
	if stream == null:
		return
	var source := AudioStreamPlayer.new()
	source.stream = stream
	source.bus = bus_name
	source.volume_db = volume_db + randf_range(-volume_amount, volume_amount)
	source.pitch_scale = pick_pitch(stream, pitch_amount)
	add_child(source)
	source.play()
	source.finished.connect(source.queue_free)
