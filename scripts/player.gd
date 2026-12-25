class_name Player
extends CharacterBody3D
## First-person movement, the Law Lens, carrying, and swapping to the Echo.

signal lens_changed
signal message(text: String)
signal aim_changed

const WEIGHT := 60.0
const WALK_SPEED := 4.2
const RUN_SPEED := 6.2
const GRAVITY := 14.0
const JUMP_HEIGHT := 1.3
const EYE_HEIGHT := 1.62
const LENS_REACH := 14.0
const CARRY_REACH := 3.4
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.12
## No jumping for a moment after a swap, so nothing can be skipped by swapping
## in mid-hop.
const SWAP_JUMP_LOCK := 0.35

var yaw := 0.0
var pitch := 0.0
var lens := Laws.NONE
var carrying: LawObject
var aimed: LawObject
## False while a menu or the ending is up.
var in_control := false

var _spawn := Transform3D.IDENTITY
var _air_time := 0.0
var _jump_wanted := 0.0
var _jump_lock := 0.0
var _bob := 0.0
var _bob_amount := 0.0
var _was_falling := 0.0
var _step_phase := 0.0
var _wedged_time := 0.0
## What the player last stood on. Remembered through the coyote-time grace
## period, so a sinking slab cannot be used for a full jump.
var _footing: LawObject

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 8
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Settings.changed.connect(_on_settings_changed)
	_on_settings_changed()


func enter_room(at: Transform3D) -> void:
	carrying = null
	_footing = null
	_set_aimed(null)
	lens = Laws.NONE
	_spawn = at
	_return_to_spawn()
	lens_changed.emit()


func eye() -> Vector3:
	return global_position + Vector3.UP * EYE_HEIGHT


func look_direction() -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0)) * Vector3.FORWARD


## Where a carried object should float.
func carry_point(object: LawObject) -> Vector3:
	return eye() + look_direction() * (1.3 + maxf(object.size.x, object.size.z) * 0.5)


func put_down() -> void:
	if carrying:
		carrying.carrier = null
		carrying.linear_velocity = Vector3.ZERO
		carrying = null
		aim_changed.emit()


func _input(event: InputEvent) -> void:
	if in_control and event is InputEventMouseMotion:
		var turn: Vector2 = event.screen_relative * 0.0022 * Settings.sensitivity
		yaw = wrapf(yaw - turn.x, -PI, PI)
		pitch = clampf(pitch - turn.y, -1.5, 1.5)


func _physics_process(delta: float) -> void:
	if global_position.y < -8.0:
		put_down()
		_return_to_spawn()
	_move(delta)
	_update_aim()
	if in_control:
		_use_lens()
		if Input.is_action_just_pressed("interact"):
			_interact()
		if Input.is_action_just_pressed("swap"):
			_swap()


func _process(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var walking := is_on_floor() and speed > 0.5
	_bob_amount = move_toward(_bob_amount, 1.0 if walking and Settings.head_bob else 0.0, delta * 5.0)
	_bob += delta * speed * 1.9
	var origin := get_global_transform_interpolated().origin
	origin.y += EYE_HEIGHT + sin(_bob) * 0.035 * _bob_amount
	camera.global_position = origin
	camera.global_basis = Basis.from_euler(Vector3(pitch, yaw, 0.0))
	# A small widening of the view while the worlds change over.
	camera.fov = Settings.fov + sin(Echo.blend * PI) * 6.0


func _move(delta: float) -> void:
	var wish := Vector2.ZERO
	var speed := WALK_SPEED
	if in_control:
		wish = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if Input.is_action_pressed("run"):
			speed = RUN_SPEED
		if Input.is_action_just_pressed("jump"):
			_jump_wanted = JUMP_BUFFER
	var direction := Basis(Vector3.UP, yaw) * Vector3(wish.x, 0.0, wish.y)
	var grounded := is_on_floor()
	var pace := 45.0 if grounded else 16.0
	velocity.x = move_toward(velocity.x, direction.x * speed, pace * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, pace * delta)

	# Caught between two edges with nothing underfoot: let the player jump out.
	var stuck := not grounded and get_real_velocity().length() < 0.3
	_wedged_time = _wedged_time + delta if stuck else 0.0
	if _wedged_time > 0.12:
		grounded = true
		velocity.y = 0.0
		_footing = null

	if grounded:
		# A slab that drops away leaves nothing underfoot. That must not count as
		# solid ground, so the old footing stays until something else is touched.
		var ground := move_and_collide(Vector3.DOWN * 0.12, true)
		if ground:
			_footing = ground.get_collider() as LawObject
		if is_instance_valid(_footing):
			_footing.stand_on()

	_air_time = 0.0 if grounded else _air_time + delta
	_jump_wanted -= delta
	_jump_lock -= delta
	var can_jump := _jump_lock <= 0.0 and _air_time < COYOTE_TIME
	if _jump_wanted > 0.0 and can_jump and is_instance_valid(_footing) and not _footing.is_firm():
		# Pushing off something weightless only pushes it away.
		_deny("It gives way. There is nothing to push against.")
		_jump_wanted = 0.0
		can_jump = false
	if _jump_wanted > 0.0 and can_jump:
		velocity.y = sqrt(2.0 * GRAVITY * JUMP_HEIGHT)
		_jump_wanted = 0.0
		_air_time = COYOTE_TIME
		Sfx.play("step", 0.0, 1.3)
	elif not grounded:
		velocity.y -= GRAVITY * delta
	_was_falling = velocity.y
	move_and_slide()
	if is_on_floor() and not grounded and _was_falling < -3.0:
		Sfx.play("land", clampf(-_was_falling - 10.0, -8.0, 2.0))
	_play_steps(delta)


func _play_steps(delta: float) -> void:
	if not is_on_floor():
		return
	_step_phase += delta * Vector2(velocity.x, velocity.z).length()
	if _step_phase > 2.1:
		_step_phase = 0.0
		Sfx.play("step", -7.0, randf_range(0.85, 1.1))


func _object_underfoot() -> LawObject:
	var hit := move_and_collide(Vector3.DOWN * 0.12, true)
	return hit.get_collider() as LawObject if hit else null


func _update_aim() -> void:
	var query := PhysicsRayQueryParameters3D.create(
			eye(), eye() + look_direction() * LENS_REACH, 1 | 2 | 8, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	_set_aimed(hit.collider as LawObject if hit else null)


func _set_aimed(object: LawObject) -> void:
	if object == aimed and (object == null or is_instance_valid(object)):
		return
	if is_instance_valid(aimed):
		aimed.set_focus(false)
	aimed = object
	if aimed:
		aimed.set_focus(true)
	aim_changed.emit()


func _use_lens() -> void:
	var taking := Input.is_action_just_pressed("capture")
	var giving := Input.is_action_just_pressed("apply")
	if not taking and not giving:
		return
	if aimed == null:
		if giving and lens != Laws.NONE:
			_deny("Aim at something that can hold a law.")
		return
	if taking and aimed.law == Laws.NONE:
		_deny("It has no law to take.")
		return
	if giving and lens == Laws.NONE:
		_deny("The Lens is empty.")
		return
	if aimed.law == lens:
		_deny("It already holds %s." % Laws.NAMES[lens])
		return
	# Taking and giving are the same trade, so a law can never be lost.
	var from_object := aimed.law
	var from_lens := lens
	lens = from_object
	aimed.set_law(from_lens)
	var law := from_object if taking else from_lens
	Sfx.play(("take_" if taking else "give_") + ("light" if law == Laws.LIGHT else "still"))
	lens_changed.emit()
	aim_changed.emit()


func _interact() -> void:
	if carrying:
		put_down()
		return
	if aimed == null or eye().distance_to(aimed.global_position) > CARRY_REACH:
		return
	match aimed.law:
		Laws.NONE:
			_deny("Too heavy to lift.")
		Laws.STILL:
			_deny("Time has stopped for it. It will not move.")
		Laws.LIGHT:
			if _object_underfoot() != aimed:
				carrying = aimed
				carrying.picked_up_by(self)
				Sfx.play("click")
				aim_changed.emit()


func _swap() -> void:
	if not Echo.enabled:
		return
	if not is_on_floor():
		_deny("You need solid ground to swap.")
		return
	for veil: Veil in get_tree().get_nodes_in_group("veils"):
		if veil.would_trap(global_position, not Echo.active):
			_deny("Something solid stands here in the other world.")
			return
	_jump_lock = SWAP_JUMP_LOCK
	Echo.set_active(not Echo.active)
	Sfx.play("swap_in" if Echo.active else "swap_out")


func _deny(text: String) -> void:
	Sfx.play("deny", -4.0)
	message.emit(text)


func _return_to_spawn() -> void:
	global_position = _spawn.origin
	yaw = _spawn.basis.get_euler().y
	pitch = 0.0
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _on_settings_changed() -> void:
	camera.fov = Settings.fov
