@tool
class_name Door
extends StaticBody3D
## Slides up once every linked plate is pressed, then stays open.

signal opened

@export var size := Vector3(2.0, 3.0, 0.25)
@export var plates: Array[NodePath] = []

var is_open := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	_add_box(size, Vector3.ZERO, Color(0.30, 0.17, 0.12))
	for side: float in [-1.0, 1.0]:
		for y: float in [-0.68, 0.68]:
			_add_box(Vector3(size.x * 0.72, 1.05, 0.06), Vector3(0.0, y, side * size.z * 0.5), Color(0.38, 0.22, 0.15))
		_add_box(Vector3(0.1, 0.1, 0.14), Vector3(size.x * 0.42, -0.1, side * (size.z * 0.5 + 0.05)), Color(0.85, 0.68, 0.35))
	if not Engine.is_editor_hint():
		for path in plates:
			(get_node(path) as Plate).pressed_changed.connect(_check)


func _add_box(box_size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = box_size
	mesh.mesh = box
	mesh.position = at
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/law_object.gdshader")
	material.set_shader_parameter("base", color)
	mesh.material_override = material
	add_child(mesh)


func _check(_pressed: bool) -> void:
	if is_open:
		return
	for path in plates:
		if not (get_node(path) as Plate).pressed:
			return
	is_open = true
	Sfx.play("door")
	opened.emit()
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "position:y", position.y + size.y - 0.05, 1.3)
