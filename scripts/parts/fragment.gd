@tool
class_name Fragment
extends Area3D
## A hidden piece of memory. Finding every one will unlock the Rewrite ending.

signal found(text: String)

@export var id := ""
@export_multiline var text := ""
@export var only_in_echo := false

var _gem: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.38
	shape.shape = ball
	add_child(shape)
	_gem = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.42
	mesh.radial_segments = 4
	mesh.rings = 1
	_gem.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.95, 0.8)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.85, 0.5)
	material.emission_energy_multiplier = 1.3
	_gem.material_override = material
	add_child(_gem)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.85, 0.55)
	_light.light_energy = 0.7
	_light.omni_range = 2.5
	add_child(_light)
	if Engine.is_editor_hint():
		return
	if Progress.fragments.has(id):
		queue_free()
		return
	body_entered.connect(_on_body_entered)
	if only_in_echo:
		Echo.swapped.connect(_on_swapped)
		_on_swapped(Echo.active)


func _process(delta: float) -> void:
	_gem.rotate_y(delta * 1.2)
	_gem.position.y = sin(Time.get_ticks_msec() * 0.002) * 0.05


func _on_swapped(in_echo: bool) -> void:
	visible = in_echo
	set_deferred("monitoring", in_echo)


func _on_body_entered(_body: Node3D) -> void:
	Progress.collect(id)
	Sfx.play("fragment")
	found.emit(text)
	queue_free()
