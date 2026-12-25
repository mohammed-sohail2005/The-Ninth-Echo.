class_name EchoText
extends Label3D
## Writing on a wall that can only be read in the Echo.


func _ready() -> void:
	font_size = 40
	pixel_size = 0.005
	outline_size = 0
	shaded = false
	double_sided = false
	modulate = Color(0.75, 0.82, 1.0, 0.0)


func _process(_delta: float) -> void:
	modulate.a = Echo.blend * 0.9
	visible = Echo.blend > 0.02
