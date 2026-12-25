@tool
class_name Plate
extends Area3D
## A pressure plate. It sinks part way under light loads, so the player can see
## that they are too light but on the right track.

signal pressed_changed(pressed: bool)

@export var size := Vector2(1.8, 1.8)
@export var needed_weight := 80.0

var pressed := false

var _top: MeshInstance3D
var _material: StandardMaterial3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 | 4
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x * 0.8, 0.3, size.y * 0.8)
	shape.shape = box
	shape.position.y = 0.15
	add_child(shape)
	var frame := MeshInstance3D.new()
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(size.x + 0.2, 0.03, size.y + 0.2)
	frame.mesh = frame_mesh
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.12, 0.11, 0.13)
	frame.material_override = frame_material
	add_child(frame)
	_top = MeshInstance3D.new()
	var top_mesh := BoxMesh.new()
	top_mesh.size = Vector3(size.x, 0.1, size.y)
	_top.mesh = top_mesh
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.45, 0.4, 0.36)
	_material.emission_enabled = true
	_material.emission = Color(0.45, 1.0, 0.6)
	_material.emission_energy_multiplier = 0.0
	_top.material_override = _material
	_top.position.y = 0.05
	add_child(_top)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var load_now := 0.0
	for body in get_overlapping_bodies():
		if body is LawObject:
			load_now += body.pressing_weight()
		elif body is Player and body.is_on_floor():
			load_now += Player.WEIGHT
	var ratio := clampf(load_now / needed_weight, 0.0, 1.0)
	_top.position.y = move_toward(_top.position.y, lerpf(0.05, -0.03, ratio), delta * 0.4)
	_material.emission_energy_multiplier = move_toward(
			_material.emission_energy_multiplier, 0.9 if ratio >= 1.0 else ratio * 0.15, delta * 3.0)
	if (ratio >= 1.0) != pressed:
		pressed = ratio >= 1.0
		Sfx.play("plate", 0.0, 1.0 if pressed else 0.8)
		pressed_changed.emit(pressed)
