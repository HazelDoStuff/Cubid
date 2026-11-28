class_name PowerTint
extends Sprite2D

const SHADER_CODE := """
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;

const float SATURATION_BOOST = 1.25;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 tex_hsv = rgb2hsv(tex.rgb);
	vec3 tint_hsv = rgb2hsv(tint.rgb);
	float sat = clamp(tex_hsv.y * tint_hsv.y * SATURATION_BOOST, 0.0, 1.0);
	vec3 shifted = hsv2rgb(vec3(tint_hsv.x, sat, tex_hsv.z * tint_hsv.z));
	COLOR = vec4(mix(tex.rgb, shifted, strength), tex.a);
}
"""

@export var power_manager: PowerManager
@export var transition_time: float = 0.12
@export_range(0.0, 1.0, 0.01) var effect_strength: float = 1.0

var shader_material: ShaderMaterial
var tween: Tween
var current_color: Color = Color.WHITE
var current_strength: float = 0.0


func _ready() -> void:
	var shader := Shader.new()
	shader.code = SHADER_CODE
	shader_material = ShaderMaterial.new()
	shader_material.shader = shader
	material = shader_material
	set_tint(current_color)
	set_strength(current_strength)
	if power_manager != null:
		power_manager.power_changed.connect(on_power_changed)
		on_power_changed(power_manager.current_power, power_manager.index)


func set_tint(value: Color) -> void:
	current_color = value
	shader_material.set_shader_parameter("tint", value)


func set_strength(value: float) -> void:
	current_strength = value
	shader_material.set_shader_parameter("strength", value)


func on_power_changed(power: Power, _index: int) -> void:
	var target_color := current_color
	var target_strength := 0.0
	if power != null:
		target_color = power.color
		target_strength = effect_strength
	if tween != null:
		tween.kill()
	tween = create_tween().set_parallel(true)
	tween.tween_method(set_tint, current_color, target_color, transition_time)
	tween.tween_method(set_strength, current_strength, target_strength, transition_time)
