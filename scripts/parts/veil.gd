@tool
class_name Veil
extends StaticBody3D
## A wall that is solid in one world and open in the other.
## Its colour and motion show which: amber belongs to the Room, violet to the Echo.

enum World { ROOM, ECHO }

const COLORS := { World.ROOM: Color(1.0, 0.62, 0.25), World.ECHO: Color(0.62, 0.45, 1.0) }

@export var size := Vector3(2.0, 3.0, 0.15):
	set(value):
		size = value
		_rebuild()
@export var solid_in := World.ROOM:
	set(value):
		solid_in = value
		_rebuild()

var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _material: ShaderMaterial


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	_material = ShaderMaterial.new()
	_material.shader = preload("res://assets/shaders/veil.gdshader")
	_mesh = MeshInstance3D.new()
	_mesh.mesh = BoxMesh.new()
	_mesh.material_override = _material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_shape = CollisionShape3D.new()
	_shape.shape = BoxShape3D.new()
	add_child(_shape)
	_rebuild()
	if not Engine.is_editor_hint():
		add_to_group("veils")
		Echo.swapped.connect(_on_swapped)
		_on_swapped(Echo.active)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		_material.set_shader_parameter("solidity", Echo.blend if solid_in == World.ECHO else 1.0 - Echo.blend)


## True if a player standing at `feet` would be inside this wall after swapping.
func would_trap(feet: Vector3, to_echo: bool) -> bool:
	if to_echo != (solid_in == World.ECHO):
		return false
	var local := to_local(feet)
	return absf(local.x) < size.x * 0.5 + 0.36 and absf(local.z) < size.z * 0.5 + 0.36 \
			and local.y < size.y * 0.5 and local.y + 1.8 > -size.y * 0.5


func _on_swapped(in_echo: bool) -> void:
	_shape.set_deferred("disabled", in_echo != (solid_in == World.ECHO))


func _rebuild() -> void:
	if _mesh == null:
		return
	(_mesh.mesh as BoxMesh).size = size
	(_shape.shape as BoxShape3D).size = size
	_material.set_shader_parameter("extent", size)
	_material.set_shader_parameter("color", COLORS[solid_in])
