extends Node
## An automated player. It sends real key and mouse events, solves the rooms,
## tries to cheat, and checks the rules. Run every scenario with tests/run.sh, or one with:
##   godot --headless --path . --fixed-fps 60 res://tests/playthrough.tscn -- --test solve_1
## Add "shots" after the scenario name (and drop --headless) to save screenshots.

var main: Node
var player: Player
var failures: PackedStringArray = []
var checks := 0
var shots := false
var scenario := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	scenario = args[args.find("--test") + 1]
	shots = "shots" in args
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	player = main.player
	await frames(5)
	if has_method(scenario):
		await call(scenario)
	else:
		failures.append("no such scenario")
	Progress.delete_test_save()
	for failure in failures:
		print("  FAIL  ", failure)
	print("%s %s (%d checks)" % ["PASS" if failures.is_empty() else "FAIL", scenario, checks])
	get_tree().quit(0 if failures.is_empty() else 1)


# --- Solving the rooms ------------------------------------------------------

func solve_1() -> void:
	await begin(0)
	await shot("room1_start")
	check(not Echo.enabled, "the Echo is not available in the first room")
	aim(object("Lamp").global_position)
	await tap("capture")
	check(player.lens == Laws.LIGHT, "the Lens takes Lightness from the lamp")
	check(object("Lamp").law == Laws.NONE, "the lamp loses it")
	await frames(60)
	check(object("Lamp").global_position.y < 0.4, "the lamp falls")
	aim(object("Block").global_position)
	await tap("apply")
	check(object("Block").law == Laws.LIGHT and player.lens == Laws.NONE, "the block gains Lightness")
	await walk_to(Vector3(-1.0, 0, 1.6))
	aim(object("Block").global_position)
	await tap("interact")
	check(player.carrying == object("Block"), "the light block can be carried")
	player.yaw += PI * 0.9
	await frames(40)
	check(player.carrying == object("Block"), "a quick turn does not drop it")
	await shot("room1_carry")
	await walk_to(Vector3(2.4, 0, 0.4))
	await carry_over(Vector3(3, 0.7, -4), Vector3(3, 0, -1.9))
	check(not door().is_open, "a weightless block does not press the plate")
	await tap("interact")
	aim(object("Block").global_position)
	await tap("capture")
	await frames(90)
	check(door().is_open, "the heavy block opens the door")
	await shot("room1_door")
	await walk_to(Vector3(0.0, 0, -5.4))
	await leave_through(Vector3(0, 0, -9.7), 1)


func solve_2() -> void:
	await begin(1)
	await shot("room2_start")
	aim(object("Clock").global_position)
	await tap("capture")
	check(player.lens == Laws.STILL, "the Lens takes Stillness from the clock")
	await walk_to(Vector3(-1.0, 0, 2.0))
	await tap("swap")
	check(Echo.active, "the player enters the Echo")
	var slab := object("Slab")
	await until(func() -> bool: return slab.global_position.y > 1.55, 600)
	aim(slab.global_position)
	await tap("apply")
	check(slab.law == Laws.STILL, "the slab is held still")
	var height := slab.global_position.y
	await frames(30)
	await shot("room2_echo")
	await tap("swap")
	await frames(60)
	check(not Echo.active, "the player returns to the Room")
	check(absf(slab.global_position.y - height) < 0.01, "the slab stays in the air in the Room")
	await shot("room2_climb")
	await climb_ledge()
	check(player.global_position.y > 2.7, "the player climbs to the ledge")
	await leave_through(Vector3(0, 0, -10.8), 2)


func solve_3() -> void:
	await begin(2)
	await shot("room3_start")
	aim(object("Clock").global_position)
	await tap("capture")
	check(player.lens == Laws.NONE, "the veil blocks the Lens in the Room")
	aim(object("Lamp").global_position)
	await tap("capture")
	aim(object("Slab").global_position)
	await tap("apply")
	check(object("Slab").law == Laws.LIGHT, "the slab gains Lightness")
	await walk_to(Vector3(-1.2, 0, 7.4))
	await tap("swap")
	await frames(30)
	aim(object("Clock").global_position)
	await tap("capture")
	check(player.lens == Laws.STILL, "in the Echo the clock can be reached")
	await shot("room3_echo")
	await tap("swap")
	await frames(30)
	await walk_to(Vector3(-0.6, 0, 7.6))
	aim(object("Slab").global_position)
	await tap("interact")
	check(player.carrying == object("Slab"), "the light slab can be carried")
	player.yaw = 0.0
	player.pitch = deg_to_rad(-28.0)
	await frames(30)
	await walk_to(Vector3(0, 0, 3.35), false, false)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-28.0)
	await frames(50)
	await tap("apply")
	check(object("Slab").law == Laws.STILL and player.lens == Laws.LIGHT, "trading holds the slab and returns Lightness")
	await shot("room3_bridge")
	await walk_to(Vector3(0, 0, 5.2))
	await cross_on_slab()
	check(player.global_position.z < -5.9 and player.global_position.y > -0.1, "the player crosses the gap")
	var block := object("FarBlock")
	aim(block.global_position)
	await tap("apply")
	await walk_to(Vector3(1.2, 0, -7.2))
	aim(block.global_position)
	await tap("interact")
	check(player.carrying == block, "the far block can be carried")
	await walk_to(Vector3(-1.5, 0, -7.6))
	await carry_over(Vector3(-3, 0.7, -11), Vector3(-3, 0, -8.9))
	await tap("interact")
	aim(block.global_position)
	await tap("capture")
	await frames(90)
	check(door().is_open, "the last door opens")
	await shot("room3_door")
	await walk_to(Vector3(0, 0, -12.2))
	hold("move_forward")
	face(Vector3(0, 0, -17))
	await until(func() -> bool: return main.state == main.State.ENDING, 240)
	release("move_forward")
	check(main.state == main.State.ENDING, "the ending appears")
	check(Progress.finished, "the finished game is saved")
	await frames(10)
	await shot("ending")


# --- Hidden fragments -------------------------------------------------------

func fragments() -> void:
	await begin(0)
	aim(object("Lamp").global_position)
	await tap("capture")
	aim(object("Block").global_position)
	await tap("apply")
	await walk_to(Vector3(-1.0, 0, 1.6))
	aim(object("Block").global_position)
	await tap("interact")
	await walk_to(Vector3(-1.4, 0, -1.6))
	await carry_over(Vector3(-4.1, 0.65, -4.05), Vector3(-2.6, 0, -2.4))
	await tap("interact")
	aim(object("Block").global_position)
	await tap("capture")
	await frames(60)
	var top := object("Block").global_position
	await run_jump(top + Vector3(1.8, 0, 1.3), Vector3(top.x, 1.2, top.z), 0.75)
	await frames(20)
	check(player.global_position.y > 1.1, "the block works as a step")
	await run_jump(player.global_position, Vector3(-4.2, 2.3, -5.6), 0.0)
	await frames(30)
	check(Progress.fragments.has("hallway"), "the hallway fragment can be reached")

	await begin(1)
	await walk_to(Vector3(-4.6, 0, 3.5))
	hold("move_forward")
	face(Vector3(-8, 0, 3.5))
	await frames(60)
	release("move_forward")
	check(player.global_position.x > -5.95, "the amber veil is solid in the Room")
	await walk_to(Vector3(-4.6, 0, 3.5))
	await tap("swap")
	await walk_to(Vector3(-7.2, 0, 3.5))
	check(Progress.fragments.has("clock"), "the clock fragment can be reached from the Echo")
	await walk_to(Vector3(-6.4, 0, 3.5))
	await tap("swap")
	check(Echo.active, "swapping inside a veil is refused")
	await walk_to(Vector3(-4.6, 0, 3.5))
	await tap("swap")
	check(not Echo.active, "swapping clear of the veil works")

	await begin(2)
	var slab := object("Slab")
	slab.global_position = Vector3(-1.6, 0.1, 0.6)
	slab.set_law(Laws.STILL)
	await frames(5)
	await run_jump(Vector3(-1.6, 0, 5.6), Vector3(-1.6, 0.3, 0.6), 3.4)
	await frames(20)
	check(player.global_position.y > 0.1, "the player stands on the bridge slab")
	await walk_to(Vector3(-0.95, 0, 0.0))
	await run_jump(player.global_position, Vector3(-6.1, 0, -1.0), 4.1)
	await frames(40)
	check(Progress.fragments.has("floor"), "the nook fragment can be reached")
	check(Progress.fragments.size() == 3, "all three fragments are counted")


# --- Rules ------------------------------------------------------------------

func rules() -> void:
	await begin(2)
	var lamp := object("Lamp")
	var slab := object("Slab")
	aim(slab.global_position)
	await tap("capture")
	check(player.lens == Laws.NONE, "taking from an object with no law does nothing")
	await tap("apply")
	check(slab.law == Laws.NONE, "giving from an empty Lens does nothing")
	aim(lamp.global_position)
	await tap("capture")
	check(count_laws() == [1, 1], "laws are moved, not copied")
	await tap("swap")
	aim(object("Clock").global_position)
	await tap("capture")
	check(player.lens == Laws.STILL and object("Clock").law == Laws.LIGHT, "a full Lens trades")
	check(count_laws() == [1, 1], "trading loses nothing")

	# Falling things and falling players come back.
	await tap("reset")
	await frames(5)
	check(not Echo.active and player.lens == Laws.NONE, "reset clears the Lens and the Echo")
	check(object("Lamp").law == Laws.LIGHT and object("Clock").law == Laws.STILL, "reset restores the laws")
	slab = object("Slab")
	var home := slab.global_position
	slab.global_position = Vector3(0, 0, -1)
	await frames(150)
	check(slab.global_position.distance_to(home) < 0.3, "a slab dropped in the pit returns")
	player.global_position = Vector3(0, 0.2, -1)
	await frames(120)
	check(player.global_position.z > 3.0 and player.global_position.y > -0.1, "a fallen player returns to the start")

	# The Lens empties at the exit.
	aim(object("Lamp").global_position)
	await tap("capture")
	check(player.lens == Laws.LIGHT, "the Lens is full before leaving")
	main.play_room(1)
	await frames(3)
	check(player.lens == Laws.NONE, "the Lens empties in the next room")

	# Wedged between a still slab and the edge of the floor: jumping gets out.
	main.play_room(2)
	await frames(10)
	slab = object("Slab")
	slab.global_position = Vector3(0, -0.1, 0.9)
	slab.set_law(Laws.STILL)
	player.global_position = Vector3(0, 0.3, 2.7)
	await frames(60)
	check(player.global_position.y < -0.1 and player.global_position.y > -1.5, "the player can be wedged in a narrow gap")
	face(Vector3(0, 0, 6))
	hold("move_forward")
	await tap("jump")
	await frames(40)
	release("move_forward")
	check(player.global_position.y > -0.05 and player.global_position.z > 3.0, "a wedged player can jump out")
	main.play_room(1)
	await frames(10)

	# In the Echo loose things rise, and swapping needs solid ground.
	slab = object("Slab")
	await tap("swap")
	await frames(120)
	check(slab.global_position.y > 0.6, "loose things rise in the Echo")
	await tap("swap")
	await frames(120)
	check(slab.global_position.y < 0.3, "they fall again in the Room")
	hold("jump")
	await frames(10)
	release("jump")
	await tap("swap")
	check(not Echo.active, "swapping in mid-air is refused")


# --- Cheating ---------------------------------------------------------------

func no_skips() -> void:
	# Room 1: neither the player nor the lamp is heavy enough for the plate.
	await begin(0)
	await walk_to(Vector3(3, 0, -4))
	await frames(40)
	check(not door().is_open, "the player cannot hold the plate down")
	object("Lamp").set_law(Laws.NONE)
	object("Lamp").global_position = Vector3(3, 0.5, -3.4)
	await frames(60)
	check(not door().is_open, "the player and the lamp together are still too light")

	# Room 2: the ledge is out of reach without a still slab.
	await begin(1)
	await run_jump(Vector3(-2.7, 0, 0.4), Vector3(-2.7, 1.0, -2.7), 1.9)
	await frames(20)
	check(player.global_position.y > 0.95, "the step can be climbed")
	var best := 0.0
	for i in 3:
		face(Vector3(-2.7, 0, -8))
		hold("move_forward")
		hold("run")
		await tap("jump")
		for f in 45:
			await frames(1)
			best = maxf(best, player.global_position.y)
		release("run")
		release("move_forward")
	check(player.global_position.y < 2.5, "the ledge cannot be reached from the step")

	# Riding the loose slab up in the Echo, then swapping and jumping at once.
	await begin(1)
	await run_jump(Vector3(-2.7, 0, 0.4), Vector3(-2.7, 1.0, -2.7), 1.9)
	await tap("swap")
	var slab := object("Slab")
	await until(func() -> bool: return slab.global_position.y > 1.5, 600)
	await run_jump(player.global_position, Vector3(0, 1.7, -2.7), 0.45)
	await tap("swap")
	face(Vector3(0, 0, -8))
	hold("move_forward")
	hold("jump")
	await frames(6)
	release("jump")
	for i in 4:
		await tap("jump")
		await frames(4)
	await frames(60)
	release("move_forward")
	check(player.global_position.y < 2.5, "a loose slab cannot be used as a lift")

	# Room 3: the gap is too wide to jump, and a light slab gives way.
	await begin(2)
	await run_jump(Vector3(0, 0, 9.4), Vector3(0, 0, -6), 6.2)
	await frames(100)
	check(player.global_position.z > 2.9, "the gap cannot be jumped")
	await begin(2)
	slab = object("Slab")
	slab.global_position = Vector3(0, 0.0, -0.4)
	slab.set_law(Laws.LIGHT)
	await frames(30)
	hold("jump")
	await cross_on_slab(true)
	release("jump")
	await frames(100)
	check(player.global_position.z > 2.9, "a light slab cannot be used as a bridge")


## The hardest skip in room 3: a light slab left as high and as far out as the
## player can reach, crossed at a run with many different hop timings.
func no_high_bridge() -> void:
	var furthest := 99.0
	for height: float in [0.7, 0.95, 1.1]:
		for wait: int in [1, 4, 8, 12, 16, 20]:
			await begin(2)
			var slab := object("Slab")
			slab.global_position = Vector3(0, height, -0.1)
			slab.set_law(Laws.LIGHT)
			player.global_position = Vector3(0, 0, 5.4)
			face(Vector3(0, 0, -8))
			hold("move_forward")
			hold("run")
			await until(func() -> bool: return player.global_position.z < 3.05, 200)
			hold("jump")
			await frames(3)
			release("jump")
			await until(func() -> bool: return player.is_on_floor() or player.global_position.y < -1.0, 200)
			await frames(wait)
			hold("jump")
			await frames(3)
			release("jump")
			for i in 70:
				await frames(1)
				if player.global_position.y > -0.05 and player.global_position.z < 2.0:
					furthest = minf(furthest, player.global_position.z)
	print("  furthest crossing at floor height: z = %.2f (the far edge is at -6.00)" % furthest)
	check(furthest > -4.8, "no hop timing crosses on a light slab")


# --- Menus, saving, hints and options ---------------------------------------

func flow() -> void:
	check(main.state == main.State.MENU and main.menu.visible, "the game opens on the menu")
	await shot("menu")
	main.menu.new_game_pressed.emit()
	await frames(5)
	check(main.state == main.State.PLAYING and main.room_index == 0, "New game starts the first room")
	check(main.hud._hint.visible and "W A S D" in main.hud._hint.text, "the first room shows the real movement keys")
	var before := player.yaw
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(100, 0)
	motion.relative = motion.screen_relative
	Input.parse_input_event(motion)
	await frames(2)
	check(player.yaw < before - 0.1, "moving the mouse right turns right")
	for i in 3:
		await tap("hint")
		check(main.hud._hint.text.begins_with("Hint %d of 3" % (i + 1)), "hint %d is shown" % (i + 1))
	await tap("pause")
	check(get_tree().paused and main.menu.visible and not main.hud.visible, "Esc pauses and hides the HUD")
	await shot("pause")
	main.menu.show_options()
	await frames(2)
	await shot("options")
	main.menu.show_controls()
	await frames(2)
	await shot("controls")
	main.menu.go_back()
	main.menu.go_back()
	await tap("pause")
	check(not get_tree().paused and main.state == main.State.PLAYING, "Esc resumes")

	# Rebinding, including a clash: the two actions trade keys.
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	Settings.rebind("swap", key)
	check(Settings.bindings["swap"] == ["key", KEY_E] and Settings.bindings["interact"] == ["key", KEY_Q],
			"a clashing key is traded")
	main.play_room(1)
	await frames(5)
	await tap("swap")
	check(Echo.active, "the new swap key works")
	Settings.reset_bindings()
	check(Settings.bindings["swap"] == ["key", KEY_Q], "bindings can be restored")

	# Saving and continuing.
	Progress.collect("test")
	Progress.room = 0
	Progress.fragments = {}
	Progress.load_progress()
	check(Progress.room == 1 and Progress.fragments.has("test"), "progress is read back from disk")
	main.show_menu()
	await frames(3)
	check(main.state == main.State.MENU and not get_tree().paused, "leaving returns to the menu")
	main.menu.continue_pressed.emit()
	await frames(3)
	check(main.room_index == 1 and main.state == main.State.PLAYING, "Continue returns to the saved room")
	for quality in 3:
		Settings.quality = quality
		Settings.apply()
		await frames(2)
	check(get_viewport().scaling_3d_scale == 1.0, "graphics presets apply")


## Frame time in the heaviest view of each room. Needs a real window.
func speed() -> void:
	for quality in [0, 1, 2]:
		Settings.quality = quality
		Settings.apply()
		for index in 3:
			await begin(index)
			await get_tree().create_timer(1.0).timeout
			var start := Time.get_ticks_usec()
			var count := 0
			while Time.get_ticks_usec() - start < 2500000:
				await get_tree().process_frame
				count += 1
			print("  %s, room %d: %.0f fps" % [["Low", "Medium", "High"][quality], index + 1,
					count / ((Time.get_ticks_usec() - start) / 1000000.0)])


# --- Helpers ----------------------------------------------------------------

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)


func begin(index: int) -> void:
	for action: Array in Settings.ACTIONS:
		release(action[0])
	main.play_room(index)
	await frames(20)


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func until(condition: Callable, limit: int) -> void:
	for i in limit:
		if condition.call():
			return
		await frames(1)
	failures.append("timed out waiting in " + scenario)


func object(object_name: String) -> LawObject:
	return main.room.get_node(object_name)


func door() -> Door:
	return main.room.get_node("Door")


func count_laws() -> Array:
	var totals := [0, 0]
	var held: Array = [player.lens]
	for node: LawObject in get_tree().get_nodes_in_group("law_objects"):
		held.append(node.law)
	for law: int in held:
		if law != Laws.NONE:
			totals[law - 1] += 1
	return totals


func send(action: String, down: bool) -> void:
	var binding: Array = Settings.bindings[action]
	if binding[0] == "mouse":
		var click := InputEventMouseButton.new()
		click.button_index = binding[1]
		click.pressed = down
		click.position = Vector2(2, 2)
		Input.parse_input_event(click)
	else:
		var key := InputEventKey.new()
		key.physical_keycode = binding[1]
		key.pressed = down
		Input.parse_input_event(key)
	Input.flush_buffered_events()


func hold(action: String) -> void:
	send(action, true)


func release(action: String) -> void:
	send(action, false)


func tap(action: String) -> void:
	await frames(2)
	send(action, true)
	await frames(2)
	send(action, false)
	await frames(2)


func face(point: Vector3) -> void:
	var to := point - player.global_position
	player.yaw = atan2(-to.x, -to.z)


func aim(point: Vector3) -> void:
	face(point)
	var to := point - player.eye()
	player.pitch = atan2(to.y, Vector2(to.x, to.z).length())


func walk_to(point: Vector3, run := false, turn := true) -> void:
	var keep := player.yaw
	hold("move_forward")
	if run:
		hold("run")
	var arrived := false
	for i in 500:
		var to := point - player.global_position
		to.y = 0.0
		if to.length() < 0.12:
			arrived = true
			break
		face(point)
		await frames(1)
	release("run")
	release("move_forward")
	if not turn:
		player.yaw = keep
	await frames(8)
	if not arrived:
		failures.append("%s: could not walk to %s, stuck at %s" % [scenario, point, player.global_position])


## Runs from `from` towards `to` and jumps `before` metres short of it.
func run_jump(from: Vector3, to: Vector3, before: float) -> void:
	if from.distance_to(player.global_position) > 0.2:
		await walk_to(from)
	face(to)
	hold("move_forward")
	hold("run")
	for i in 200:
		var flat := Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length()
		if flat <= before or before == 0.0:
			break
		face(to)
		await frames(1)
	hold("jump")
	await frames(2)
	release("jump")
	for i in 80:
		var flat := Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length()
		if flat < 0.15 or (i > 5 and player.is_on_floor() and flat < 0.6):
			break
		face(to)
		await frames(1)
	release("run")
	release("move_forward")
	await until(func() -> bool: return player.is_on_floor(), 200)


## Walks to `stand` while looking so that the carried object ends up at `target`.
func carry_over(target: Vector3, stand: Vector3) -> void:
	await walk_to(stand)
	for i in 60:
		aim(target)
		await frames(1)


func climb_ledge() -> void:
	await run_jump(Vector3(-2.7, 0, 0.4), Vector3(-2.7, 1.0, -2.7), 1.9)
	await frames(15)
	check(player.global_position.y > 0.95, "the player is on the step")
	await run_jump(player.global_position, Vector3(0, 1.8, -2.7), 2.1)
	await frames(15)
	check(player.global_position.y > 1.5, "the player is on the slab")
	await run_jump(player.global_position, Vector3(0, 2.8, -5.4), 2.4)
	await frames(15)


func cross_on_slab(keep_jumping := false) -> void:
	face(Vector3(player.global_position.x, 0, -8))
	hold("move_forward")
	# Walk onto the slab (running would overshoot it), then run off its far end.
	await until(func() -> bool: return player.global_position.z < 3.6, 200)
	for hop in 2:
		if hop == 1:
			hold("run")
		if keep_jumping:
			release("jump")
			await frames(1)
			hold("jump")
			await frames(6)
		else:
			await tap("jump")
		await until(func() -> bool: return player.is_on_floor() or player.global_position.y < -3.0, 200)
		if hop == 0 and not keep_jumping:
			# Run to the far end of the slab before the second jump.
			var end := object("Slab").global_position.z - 1.2
			await until(func() -> bool: return player.global_position.z < end or player.global_position.y < -3.0, 100)
	await frames(10)
	release("run")
	release("move_forward")


func leave_through(point: Vector3, next: int) -> void:
	hold("move_forward")
	for i in 300:
		if main.room_index == next:
			break
		face(point)
		await frames(1)
	release("move_forward")
	check(main.room_index == next, "the exit leads to the next room")
	check(Progress.room == next, "progress is saved at the exit")


func shot(shot_name: String) -> void:
	if not shots:
		return
	await frames(20)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://tests/shots")
	get_viewport().get_texture().get_image().save_png("res://tests/shots/%s.png" % shot_name)
