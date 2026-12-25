@tool
class_name LawObject
extends RigidBody3D
## Something the Lens can take a law from or give a law to.
##
##  No law     heavy in the Room, slowly rises in the Echo
##  Lightness  weightless in both worlds, and can be carried
##  Stillness  fixed in place in both worlds, and can be stood on

signal law_changed

enum Kind { BLOCK, SLAB, LAMP, CLOCK }

const RISE_SPEED := 0.42
const SINK_SPEED := 8.0
const COLORS := {
	Kind.BLOCK: Color(0.42, 0.27, 0.18),
	Kind.SLAB: Color(0.36, 0.32, 0.28),
	Kind.LAMP: Color(0.95, 0.72, 0.42),
	Kind.CLOCK: Color(0.72, 0.62, 0.42),
}

@export var kind := Kind.BLOCK:
	set(value):
		kind = value
		_rebuild()
@export var size := Vector3.ONE:
	set(value):
		size = value
		_rebuild()
@export_enum("None:0", "Lightness:1", "Stillness:2") var start_law := 0
## How hard it presses on a pressure plate. The player counts as 60.
@export var weight := 120.0

var law := Laws.NONE
## The player carrying this, if any.
var carrier: Player

var _ridden := false
var _home: Transform3D
var _material: ShaderMaterial
var _visual: Node3D
var _shape: CollisionShape3D
var _icon: Sprite3D
var _lamp: OmniLight3D
var _quiet_until := 0
## Passes through the player while carried, and afterwards until clear of them.
var _ghost_for: Player


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2 | 4 | 8
	mass = weight
	can_sleep = false
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	# Objects may turn when carried, but never tip over.
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	contact_monitor = true
	max_contacts_reported = 4
	_material = ShaderMaterial.new()
	_material.shader = preload("res://assets/shaders/law_object.gdshader")
	_shape = CollisionShape3D.new()
	add_child(_shape)
	_visual = Node3D.new()
	add_child(_visual)
	_icon = Sprite3D.new()
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.pixel_size = 0.0026
	_icon.shaded = false
	add_child(_icon)
	_rebuild()
	_home = global_transform
	_quiet_until = Time.get_ticks_msec() + 600
	law = start_law
	_refresh()
	if not Engine.is_editor_hint():
		add_to_group("law_objects")
		Echo.swapped.connect(_on_swapped)
		body_entered.connect(_on_body_entered)


func set_law(value: int) -> void:
	if value == law:
		return
	law = value
	if carrier and law != Laws.LIGHT:
		carrier.put_down()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_refresh()
	if law == Laws.LIGHT:
		linear_velocity = Vector3.UP * 0.5
	law_changed.emit()


## Only things with weight, or things held still, are firm enough to jump from.
func is_firm() -> bool:
	return law == Laws.STILL or (law == Laws.NONE and not Echo.active)


## What a pressure plate feels.
func pressing_weight() -> float:
	return weight if law == Laws.NONE and not Echo.active else 0.0


func set_focus(on: bool) -> void:
	_material.set_shader_parameter("focus", 1.0 if on else 0.0)


func picked_up_by(player: Player) -> void:
	carrier = player
	_ghost_for = player
	add_collision_exception_with(player)


## The player calls this every physics frame while standing on the object.
func stand_on() -> void:
	_ridden = true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if global_position.y < -9.0:
		_go_home()
		return
	if _ghost_for and not carrier and not _overlaps(_ghost_for):
		remove_collision_exception_with(_ghost_for)
		_ghost_for = null
	if law == Laws.STILL:
		return
	if carrier:
		_follow_carrier()
	elif _ridden and not is_firm():
		# Drops away faster than the player can fall, so it is never a bridge.
		linear_velocity.y = -SINK_SPEED
	elif law == Laws.NONE and Echo.active:
		linear_velocity.y = move_toward(linear_velocity.y, RISE_SPEED, 5.0 * delta)
		linear_velocity.x = move_toward(linear_velocity.x, 0.0, 3.0 * delta)
		linear_velocity.z = move_toward(linear_velocity.z, 0.0, 3.0 * delta)
	_ridden = false


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or law != Laws.LIGHT or carrier:
		return
	_visual.position.y = sin(Time.get_ticks_msec() * 0.0016 + _home.origin.x) * 0.04


func _follow_carrier() -> void:
	var offset := carrier.carry_point(self) - global_position
	if offset.length() > 6.0:
		carrier.put_down()
		return
	linear_velocity = (offset * 14.0).limit_length(12.0)
	# A box looks the same turned half way round, so take the shorter turn.
	var turn := wrapf(carrier.yaw - global_rotation.y, -PI / 2.0, PI / 2.0)
	angular_velocity = Vector3(0.0, turn * 10.0, 0.0)


func _overlaps(player: Player) -> bool:
	var feet := to_local(player.global_position)
	return absf(feet.x) < size.x * 0.5 + 0.36 and absf(feet.z) < size.z * 0.5 + 0.36 \
			and feet.y < size.y * 0.5 - 0.02 and feet.y + 1.8 > -size.y * 0.5


## Fallen things come back, so a puzzle can never become unsolvable.
func _go_home() -> void:
	if carrier:
		carrier.put_down()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = _home
	reset_physics_interpolation()


func _on_swapped(_in_echo: bool) -> void:
	_refresh()


func _on_body_entered(_body: Node) -> void:
	if Time.get_ticks_msec() > _quiet_until and law == Laws.NONE and not Echo.active:
		_quiet_until = Time.get_ticks_msec() + 300
		Sfx.play("thud", -2.0, clampf(1.6 - weight / 150.0, 0.7, 1.6))


func _refresh() -> void:
	freeze = law == Laws.STILL
	gravity_scale = 1.0 if law == Laws.NONE and not Echo.active else 0.0
	linear_damp = 1.6 if law == Laws.LIGHT else 0.0
	angular_damp = 4.0
	if law != Laws.LIGHT:
		_visual.position.y = 0.0
	_material.set_shader_parameter("law", law)
	_material.set_shader_parameter("law_color", Laws.COLORS[law])
	_icon.texture = Laws.ICONS[law]
	_icon.modulate = Laws.COLORS[law]


func _rebuild() -> void:
	if _visual == null:
		return
	for child in _visual.get_children():
		child.free()
	_material.set_shader_parameter("base", COLORS[kind])
	_material.set_shader_parameter("glow", 0.55 if kind == Kind.LAMP else 0.0)
	_material.set_shader_parameter("extent", size if kind in [Kind.BLOCK, Kind.SLAB] else Vector3.ZERO)
	_icon.position = Vector3(0.0, size.y * 0.5 + 0.32, 0.0)
	match kind:
		Kind.LAMP:
			var ball := SphereShape3D.new()
			ball.radius = size.x * 0.5
			_shape.shape = ball
			var globe := SphereMesh.new()
			globe.radius = size.x * 0.5
			globe.height = size.x
			_add_mesh(globe)
			_lamp = OmniLight3D.new()
			_lamp.light_color = Color(1.0, 0.8, 0.5)
			_lamp.light_energy = 0.9
			_lamp.omni_range = 6.0
			_visual.add_child(_lamp)
		Kind.CLOCK:
			_use_box_shape()
			var face := CylinderMesh.new()
			face.top_radius = size.x * 0.5
			face.bottom_radius = size.x * 0.5
			face.height = size.z
			_add_mesh(face).rotation.x = PI / 2.0
			# Nine minutes past nine: [angle, length] of the minute and hour hands.
			for hand: Array in [[deg_to_rad(-54.0), 0.42], [deg_to_rad(-274.5), 0.28]]:
				for side: float in [-1.0, 1.0]:
					var bar := BoxMesh.new()
					bar.size = Vector3(0.05, size.x * hand[1], 0.02)
					var mesh := _add_mesh(bar, Color(0.05, 0.05, 0.07))
					var pivot := Basis(Vector3.BACK, hand[0] * side)
					mesh.basis = pivot
					mesh.position = pivot * Vector3(0.0, size.x * hand[1] * 0.5, 0.0) \
							+ Vector3(0.0, 0.0, side * (size.z * 0.5 + 0.015))
		_:
			_use_box_shape()
			var box := BoxMesh.new()
			box.size = size
			_add_mesh(box)


func _use_box_shape() -> void:
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box


func _add_mesh(mesh: Mesh, plain_color := Color.TRANSPARENT) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	if plain_color.a > 0.0:
		var flat := StandardMaterial3D.new()
		flat.albedo_color = plain_color
		instance.material_override = flat
	else:
		instance.material_override = _material
	_visual.add_child(instance)
	return instance
