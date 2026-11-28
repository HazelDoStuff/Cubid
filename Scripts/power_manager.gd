class_name PowerManager
extends Node

signal power_changed(power: Power, index: int)
signal power_used(power: Power)
signal power_unlocked(power: Power)

@export var powers: Array[Power] = []
@export var action_use: StringName = &"Ability"
@export var action_scroll: StringName = &"Scroll"
@export var wrap_around: bool = true
@export var unlock_all_for_testing: bool = false

var unlocked: Array[Power] = []
var index: int = 0
var cooldown_timer: float = 0.0

@onready var player: PlatformerController = get_parent() as PlatformerController

var current_power: Power:
	get:
		if unlocked.is_empty():
			return null
		return unlocked[index]


func _ready() -> void:
	for power in powers:
		if unlock_all_for_testing or power.unlock_level.is_empty():
			unlocked.append(power)
	LevelManager.level_changed.connect(on_level_changed)
	power_changed.emit(current_power, index)


func _physics_process(delta: float) -> void:
	cooldown_timer = maxf(cooldown_timer - delta, 0.0)
	if Input.is_action_just_pressed(action_scroll):
		scroll()
	if Input.is_action_just_pressed(action_use):
		use_current()


func on_level_changed(_level: Node) -> void:
	for power in powers:
		if power in unlocked:
			continue
		if power.unlock_level == LevelManager.current_path:
			unlock(power)


func unlock(power: Power) -> void:
	unlocked.append(power)
	index = unlocked.size() - 1
	power_unlocked.emit(power)
	power_changed.emit(power, index)


func scroll() -> void:
	if unlocked.size() < 2:
		return
	var next := index + 1
	if next >= unlocked.size():
		if not wrap_around:
			return
		next = 0
	index = next
	power_changed.emit(current_power, index)


func use_current() -> void:
	var power := current_power
	if power == null or cooldown_timer > 0.0:
		return
	if not power.can_activate(player):
		return
	power.activate(player)
	cooldown_timer = power.cooldown
	power_used.emit(power)
