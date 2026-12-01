## L86-43 preview: on the ride north she pulls away and the beast wheels on her
## with the new lunge_snarl clip. Saves every rendered frame (slowed) with its
## game time, for a clip.
##   res://tools/_probe/snarl_probe.tscn -- <out_dir>
extends Node

var out_dir := "user://snarl"
var game: Node
var feyre: Node3D
var ride: RideNorth


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _v(p: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]


func _state() -> String:
	var s := "feyre %s" % _v(feyre.global_position)
	if ride:
		s += " | ride running %s beat '%s' step %s" % [ride.running, ride.current_beat_label() if ride.running else "", ride.step]
		if ride.horse and is_instance_valid(ride.horse):
			var d := ride.horse.global_position - feyre.global_position
			d.y = 0.0
			s += " mare %s (%.1f m) verb '%s' station %s" % [_v(ride.horse.global_position), d.length(),
					ride.horse.use_verb, ride.horse.is_in_group(&"station")]
	var up := UsePrompt.of(get_tree())
	s += " | prompt %s" % (str(up.offered()) if up else "none")
	return s


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img and img.get_width() > 8:
			img.save_png("%s/%s.png" % [out_dir, name])
	print("SHOT %s | %s" % [name, _state()])


func _key(action: StringName, down: bool) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k := (e as InputEventKey).duplicate() as InputEventKey
			k.pressed = down
			Input.parse_input_event(k)
			return
	var a := InputEventAction.new()
	a.action = action
	a.pressed = down
	Input.parse_input_event(a)


func _run() -> void:
	game = (load("res://story/act1/act1_game.tscn") as PackedScene).instantiate()
	add_child(game)
	var w := 0.0
	while not game.get(&"spawned") and w < 90.0:
		await _wait(0.5)
		w += 0.5
	feyre = game.get(&"feyre")
	await _wait(3.0)
	for flag in ["wolf_killed", "pelt_sold", CottageEvening.SUPPER, CottageEvening.SLEPT, "fact.cottage_door_broken",
			"beast_claim_accepted"]:
		WorldState.raise_deed(flag)
	w = 0.0
	while w < 30.0:
		ride = Act1Anchors.find_ride(get_tree())
		if ride and ride.running and ride.horse:
			break
		await _wait(0.25)
		w += 0.25
	print("PROBE ride | %s" % _state())
	if ride == null or ride.horse == null:
		print("PROBE no mare")
		get_tree().quit(1)
		return
	await _wait(2.0)
	# Beside her near side, facing her, as a player walks up.
	var m := ride.horse.global_transform
	var at := m.origin - m.basis.x.normalized() * 1.4
	at.y = feyre.global_position.y if absf(feyre.global_position.y - at.y) < 2.0 else at.y + 0.2
	if feyre is CharacterBody3D:
		(feyre as CharacterBody3D).velocity = Vector3.ZERO
	feyre.global_position = at
	feyre.look_at(Vector3(m.origin.x, at.y, m.origin.z), Vector3.UP, true)
	await _wait(1.5)
	await _shot("0a_at_the_mare")
	_key(&"interact", true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_key(&"interact", false)
	await _wait(0.4)
	await _shot("0b_getting_up")
	await _wait(3.0)
	ride.autopilot = func() -> Array:
		var to := ride.heading() - ride.horse.global_position
		to.y = 0.0
		return [to.normalized() if to.length() > 0.1 else Vector3.ZERO, false]
	var w3 := 0.0
	while ride.progress < 330.0 and w3 < 120.0:
		await _wait(0.1)
		w3 += 0.1
	# She reins up and turns off his road; the ride's own tiers stay out of it.
	ride.autopilot = func() -> Array: return [Vector3.ZERO, false]
	var b := ride.beast as BeastActor
	b.set_process(false)
	var model: Node = b.get(&"_cast")
	var anim: AnimationPlayer = model.get(&"anim")
	var mare := ride.horse
	mare.steer = Vector3.ZERO
	mare.gallop = false
	await _wait(1.2)
	print("PROBE beast %s mare %s gap %.1f" % [_v(b.global_position), _v(mare.global_position), b.global_position.distance_to(mare.global_position)])
	Engine.time_scale = 0.2
	var t0 := Time.get_ticks_usec()
	var game := 0.0
	var n := 0
	var times := PackedFloat64Array()
	var from_yaw := b.rotation.y
	var look := mare.global_position - b.global_position
	var to_yaw := atan2(-look.x, -look.z)
	var played := false
	var held := false
	while game < 3.6:
		var dt := get_process_delta_time()
		game += dt
		# 0.35 s of nothing, then he wheels in 0.3 s and the lunge begins as he comes round.
		var k := clampf((game - 0.35) / 0.3, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		b.rotation.y = lerp_angle(from_yaw, to_yaw, k)
		if game >= 0.45 and not played:
			played = true
			anim.play(&"lunge_snarl", 0.08)
			SoundDirector.cue(&"beast_snarl", b.global_position)
		if played and not held and not anim.is_playing():
			held = true
			anim.play(&"snarl_hold", 0.2)
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
		# One frame per 1/30 s of game time.
		if game >= n / 30.0:
			if DisplayServer.get_name() != "headless":
				var img := get_viewport().get_texture().get_image()
				img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
				img.save_jpg("%s/f%04d.jpg" % [out_dir, n], 0.9)
			times.append(game)
			n += 1
			if n % 15 == 0:
				print("PROBE t %.2f clip %s pos %.2f" % [game, anim.current_animation, anim.current_animation_position])
	Engine.time_scale = 1.0
	var f := FileAccess.open("%s/times.txt" % out_dir, FileAccess.WRITE)
	for t in times:
		f.store_line("%.4f" % t)
	f.close()
	print("PROBE frames %d over %.2f s game" % [n, game])
	get_tree().quit(0)
