@tool
class_name Solid
extends StaticBody3D
## A fixed box: walls, floors, ledges and furniture. Resize it in the Inspector.

enum Pattern { PLAIN, PLANKS, WALLPAPER, SMOOTH }

static var _materials: Dictionary = {}

@export var size := Vector3.ONE:
	set(value):
		size = value
		_rebuild()
@export var color := Color(0.5, 0.45, 0.4):
	set(value):
		color = value
		_rebuild()
@export var pattern := Pattern.PLAIN:
	set(value):
		pattern = value
		_rebuild()
## Turn off for thin decoration that should not block the player.
@export var solid := true

var _mesh: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_mesh = MeshInstance3D.new()
	_mesh.mesh = BoxMesh.new()
	add_child(_mesh)
	if solid:
		_shape = CollisionShape3D.new()
		_shape.shape = BoxShape3D.new()
		add_child(_shape)
	_rebuild()


func _rebuild() -> void:
	if _mesh == null:
		return
	(_mesh.mesh as BoxMesh).size = size
	if _shape:
		(_shape.shape as BoxShape3D).size = size
	var key := [color, pattern]
	if not _materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = preload("res://assets/shaders/surface.gdshader")
		material.set_shader_parameter("base", color)
		material.set_shader_parameter("pattern", pattern)
		_materials[key] = material
	_mesh.material_override = _materials[key]
