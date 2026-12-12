class_name Player
extends CharacterBody2D

signal died
signal took_damage(new_hp: int)
signal speed_updated(speed_ratio: float, tier_name: String, tier_color: Color)
signal flash_requested(color: Color, strength: float)

const BASE_RUN_SPEED := 235.0
const SPRINT_MAX_SPEED := 315.0
const TURBO_MAX_SPEED := 465.0
const ACCEL_GROUND := 1650.0
const ACCEL_AIR := 1150.0
const FRICTION := 1550.0
const GRAVITY := 1020.0
const FALL_GRAVITY := 1320.0
const JUMP_VELOCITY := -365.0
const DOUBLE_JUMP_VELOCITY := -335.0
const WALL_SLIDE_MAX := 110.0
const DASH_SPEED := 475.0
const DASH_DURATION := 0.17
const DASH_COOLDOWN := 0.62

var facing: int = 1
var checkpoint_pos: Vector2 = Vector2(64, 210)
var dash_cooldown_left: float = 0.0
var is_dashing: bool = false
var _dash_timer: float = 0.0
var _turbo_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _jumps_left: int = 2
var _invuln_timer: float = 0.0
var _was_on_floor: bool = false
var _anim_timer: float = 0.0
var _anim_frame: int = 0
var _ghost_timer: float = 0.0
var _shake_trauma: float = 0.0
var _look_ahead_x: float = 48.0
var _scarf_points: PackedVector2Array = PackedVector2Array()
var _current_tier: String = "CRUISE"
var _controls_locked: bool = false

var sprite: Sprite2D
var glow_sprite: Sprite2D
var run_sparks: CPUParticles2D
var scarf_line: Line2D
var camera: Camera2D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 20)
	col.shape = rect
	col.position = Vector2(0, 2)
	add_child(col)

	# Additive neon under-glow
	glow_sprite = Sprite2D.new()
	glow_sprite.texture = ArtFactory.get_tex("glow")
	glow_sprite.scale = Vector2(1.4, 1.4)
	glow_sprite.modulate = Color(0.0, 0.96, 1.0, 0.35)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_sprite.material = mat
	add_child(glow_sprite)

	# Flowing neon cyan scarf ribbon (drawn in world coordinates via top_level)
	scarf_line = Line2D.new()
	scarf_line.top_level = true
	scarf_line.width = 3.0
	scarf_line.default_color = Color("00f5ff")
	var width_curve := Curve.new()
	width_curve.add_point(Vector2(0.0, 1.0))
	width_curve.add_point(Vector2(1.0, 0.15))
	scarf_line.width_curve = width_curve
	var scarf_grad := Gradient.new()
	scarf_grad.set_color(0, Color("a8ffff"))
	scarf_grad.add_point(0.4, Color("00f5ff"))
	scarf_grad.set_color(scarf_grad.get_point_count() - 1, Color(1.0, 0.16, 0.52, 0.0))
	scarf_line.gradient = scarf_grad
	scarf_line.z_index = 4
	add_child(scarf_line)
	for i in range(9):
		_scarf_points.append(global_position)

	# Runner pixel sprite
	sprite = Sprite2D.new()
	sprite.texture = ArtFactory.get_tex("player_idle")
	sprite.z_index = 5
	add_child(sprite)

	# Golden/cyan heel spark particles while sprinting (directly matching reference image!)
	run_sparks = CPUParticles2D.new()
	run_sparks.position = Vector2(-6, 11)
	run_sparks.emitting = false
	run_sparks.amount = 26
	run_sparks.lifetime = 0.28
	run_sparks.texture = ArtFactory.get_tex("spark")
	run_sparks.direction = Vector2(-1, -0.45)
	run_sparks.spread = 28.0
	run_sparks.initial_velocity_min = 55.0
	run_sparks.initial_velocity_max = 135.0
	run_sparks.gravity = Vector2(0, 260)
	run_sparks.scale_amount_min = 0.65
	run_sparks.scale_amount_max = 1.2
	var spark_grad := Gradient.new()
	spark_grad.set_color(0, Color("fff07c"))
	spark_grad.add_point(0.35, Color("ff7b3a"))
	spark_grad.set_color(spark_grad.get_point_count() - 1, Color(1.0, 0.16, 0.52, 0.0))
	run_sparks.color_ramp = spark_grad
	add_child(run_sparks)

	# Dynamic Camera2D with look-ahead & smooth speed zoom
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.limit_left = -40
	camera.limit_top = -120
	camera.limit_bottom = 440
	add_child(camera)

func reset_to_start(start_pos: Vector2) -> void:
	global_position = start_pos
	checkpoint_pos = start_pos
	velocity = Vector2.ZERO
	facing = 1
	is_dashing = false
	_dash_timer = 0.0
	dash_cooldown_left = 0.0
	_turbo_timer = 0.0
	_invuln_timer = 0.0
	_controls_locked = false
	for i in range(_scarf_points.size()):
		_scarf_points[i] = start_pos

func lock_controls(locked: bool) -> void:
	_controls_locked = locked
	if locked:
		velocity.x = 0.0

func add_shake(amount: float) -> void:
	_shake_trauma = minf(_shake_trauma + amount, 1.0)

func apply_boost(boost_vel: Vector2, turbo_sec: float = 2.4) -> void:
	velocity.x = maxf(velocity.x, boost_vel.x) if boost_vel.x >= 0.0 else minf(velocity.x, boost_vel.x)
	if absf(boost_vel.y) > 1.0:
		velocity.y = boost_vel.y
	_turbo_timer = maxf(_turbo_timer, turbo_sec)
	dash_cooldown_left = 0.0
	_jumps_left = 2
	add_shake(0.38)
	flash_requested.emit(Color("00f5ff"), 0.55)
	FxSpawner.spawn_burst(get_parent(), global_position + Vector2(0, 8), Color("00f5ff"), 20, 80.0, 210.0, 120.0, 0.4)
	FxSpawner.spawn_ring(get_parent(), global_position, Color("ff2a85"), 0.3, 2.4, 0.28)
	Sfx.play("boost")

func refresh_dash() -> void:
	dash_cooldown_left = 0.0

func take_hit(knockback_dir: Vector2 = Vector2(-1, -1)) -> void:
	if _invuln_timer > 0.0 or _controls_locked:
		return
	GameState.set_health(GameState.health - 1)
	took_damage.emit(GameState.health)
	Sfx.play("hurt")
	add_shake(0.75)
	flash_requested.emit(Color("ff2a85"), 0.7)
	FxSpawner.spawn_burst(get_parent(), global_position, Color("ff2a85"), 22, 70.0, 190.0, 240.0, 0.45)
	_do_hitstop(0.045)
	if GameState.health <= 0:
		_controls_locked = true
		died.emit()
		return
	_invuln_timer = 1.15
	_turbo_timer = 0.0
	is_dashing = false
	velocity = Vector2(knockback_dir.x * 180.0, -240.0)

func respawn_from_pit() -> void:
	if _controls_locked:
		return
	GameState.set_health(GameState.health - 1)
	took_damage.emit(GameState.health)
	Sfx.play("hurt")
	add_shake(0.65)
	flash_requested.emit(Color("ff2a85"), 0.65)
	if GameState.health <= 0:
		_controls_locked = true
		died.emit()
		return
	global_position = checkpoint_pos + Vector2(0, -18)
	velocity = Vector2.ZERO
	_invuln_timer = 1.25
	_turbo_timer = 0.0
	FxSpawner.spawn_ring(get_parent(), global_position, Color("00f5ff"), 0.2, 2.2, 0.3)

func smash_bounce() -> void:
	velocity.y = -290.0
	_jumps_left = 1
	dash_cooldown_left = 0.0
	_turbo_timer = maxf(_turbo_timer, 1.3)
	add_shake(0.45)
	_do_hitstop(0.038)

func _do_hitstop(dur: float) -> void:
	Engine.time_scale = 0.08
	await get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = 1.0

func _physics_process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
	if dash_cooldown_left > 0.0:
		dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	if _turbo_timer > 0.0:
		_turbo_timer = maxf(0.0, _turbo_timer - delta)

	var input_x := 0.0
	if not _controls_locked:
		input_x = Input.get_axis("move_left", "move_right")
		if input_x != 0.0:
			facing = 1 if input_x > 0.0 else -1
		if Input.is_action_just_pressed("jump"):
			_jump_buffer = 0.14
		if Input.is_action_just_pressed("dash") and dash_cooldown_left <= 0.0 and not is_dashing:
			_start_dash()

	if _jump_buffer > 0.0:
		_jump_buffer -= delta

	var on_floor := is_on_floor()
	if on_floor:
		_coyote_timer = 0.12
		_jumps_left = 2
		if not _was_on_floor:
			_on_landed()
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	# Handle Turbo Dash
	if is_dashing:
		_dash_timer -= delta
		velocity = Vector2(float(facing) * DASH_SPEED, 0.0)
		if _dash_timer <= 0.0:
			is_dashing = false
			velocity.x = float(facing) * SPRINT_MAX_SPEED
	else:
		# Horizontal momentum
		var target_max := TURBO_MAX_SPEED if _turbo_timer > 0.0 else SPRINT_MAX_SPEED
		var accel := ACCEL_GROUND if on_floor else ACCEL_AIR
		if absf(input_x) > 0.05:
			# Gradually ramp from BASE_RUN_SPEED to target_max
			var desired := input_x * (target_max if absf(velocity.x) > BASE_RUN_SPEED * 0.85 else BASE_RUN_SPEED)
			if _turbo_timer > 0.0 and signf(input_x) == signf(velocity.x):
				desired = input_x * TURBO_MAX_SPEED
			velocity.x = move_toward(velocity.x, desired, accel * delta)
		else:
			var decel := FRICTION if on_floor else FRICTION * 0.35
			velocity.x = move_toward(velocity.x, 0.0, decel * delta)

		# Gravity & wall slide
		var grav := GRAVITY if velocity.y < 0.0 else FALL_GRAVITY
		velocity.y += grav * delta
		if is_on_wall() and not on_floor and velocity.y > WALL_SLIDE_MAX and absf(input_x) > 0.1:
			velocity.y = WALL_SLIDE_MAX
			if randf() < 0.35:
				FxSpawner.spawn_burst(get_parent(), global_position + Vector2(facing * 7, 0), Color("00f5ff"), 2, 20.0, 55.0, 120.0, 0.2)

		# Execute buffered jump (ground/coyote, wall-jump, or double-jump)
		if _jump_buffer > 0.0 and not _controls_locked:
			if _coyote_timer > 0.0:
				_do_jump(JUMP_VELOCITY, false)
			elif is_on_wall() and not on_floor:
				var wall_n := get_wall_normal()
				velocity.x = wall_n.x * 265.0
				facing = 1 if wall_n.x > 0.0 else -1
				_do_jump(JUMP_VELOCITY * 0.94, false)
			elif _jumps_left > 0:
				_do_jump(DOUBLE_JUMP_VELOCITY, true)

		# Variable jump height on release
		if not _controls_locked and Input.is_action_just_released("jump") and velocity.y < -110.0:
			velocity.y *= 0.56

	var pre_land_vy := velocity.y
	move_and_slide()

	# Trigger reactive platform glow when standing on one
	if is_on_floor():
		for i in range(get_slide_collision_count()):
			var col_info := get_slide_collision(i)
			var collider := col_info.get_collider()
			if collider != null and collider.has_method("pulse_neon"):
				collider.pulse_neon(clampf(absf(pre_land_vy) / 360.0, 0.35, 1.0))

	_was_on_floor = is_on_floor()

	# Check canyon fall abyss
	if global_position.y > 410.0:
		respawn_from_pit()

	_update_visuals(delta)
	_update_camera(delta)
	_update_speed_tier()

func _start_dash() -> void:
	is_dashing = true
	_dash_timer = DASH_DURATION
	dash_cooldown_left = DASH_COOLDOWN
	_turbo_timer = maxf(_turbo_timer, 1.1)
	sprite.scale = Vector2(1.38, 0.74)
	add_shake(0.32)
	flash_requested.emit(Color("ff2a85"), 0.35)
	FxSpawner.spawn_burst(get_parent(), global_position, Color("ff2a85"), 14, 60.0, 165.0, 60.0, 0.32)
	FxSpawner.spawn_ring(get_parent(), global_position, Color("00f5ff"), 0.25, 1.9, 0.22)
	Sfx.play("dash")

func _do_jump(vel_y: float, is_double: bool) -> void:
	velocity.y = vel_y
	_jump_buffer = 0.0
	_coyote_timer = 0.0
	_jumps_left = maxi(0, _jumps_left - 1)
	sprite.scale = Vector2(0.76, 1.30)
	if is_double:
		FxSpawner.spawn_ring(get_parent(), global_position + Vector2(0, 8), Color("00f5ff"), 0.2, 1.8, 0.24)
		FxSpawner.spawn_burst(get_parent(), global_position + Vector2(0, 8), Color("00f5ff"), 12, 45.0, 130.0, 160.0, 0.3)
		Sfx.play("double_jump")
	else:
		FxSpawner.spawn_burst(get_parent(), global_position + Vector2(0, 10), Color("ffd166"), 8, 35.0, 95.0, 200.0, 0.25)
		Sfx.play("jump")

func _on_landed() -> void:
	sprite.scale = Vector2(1.30, 0.72)
	FxSpawner.spawn_burst(get_parent(), global_position + Vector2(0, 11), Color("00f5ff"), 7, 30.0, 85.0, 180.0, 0.22)
	Sfx.play("land", randf_range(0.9, 1.1), -4.0)

func _update_visuals(delta: float) -> void:
	# Smooth squash-and-stretch recovery
	sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
	sprite.flip_h = (facing < 0)

	# Invulnerability blink
	if _invuln_timer > 0.0:
		sprite.modulate.a = 0.35 if int(_invuln_timer * 20.0) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0

	var spd := absf(velocity.x)
	# Sprite animation
	if is_dashing:
		sprite.texture = ArtFactory.get_tex("player_dash")
	elif not is_on_floor():
		sprite.texture = ArtFactory.get_tex("player_jump" if velocity.y < 0.0 else "player_fall")
	elif spd > 22.0:
		_anim_timer += delta * clampf(spd / 22.0, 7.0, 22.0)
		_anim_frame = int(_anim_timer) % 6
		sprite.texture = ArtFactory.get_tex("player_run_%d" % _anim_frame)
	else:
		sprite.texture = ArtFactory.get_tex("player_idle")

	# Heel sparks while sprinting on ground!
	run_sparks.position = Vector2(-facing * 7.0, 11.0)
	run_sparks.direction = Vector2(-facing, -0.45)
	run_sparks.emitting = is_on_floor() and spd > 90.0
	if spd > 320.0 or _turbo_timer > 0.0:
		glow_sprite.modulate = Color(1.0, 0.16, 0.52, 0.5)
	else:
		glow_sprite.modulate = Color(0.0, 0.96, 1.0, 0.32)

	# Ghost afterimages during dash or TURBO/HYPER speed
	if is_dashing or spd > 305.0 or _turbo_timer > 0.0:
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.032 if is_dashing else 0.065
			var tint := Color("ff2a85") if is_dashing else Color("00f5ff")
			FxSpawner.spawn_afterimage(get_parent(), global_position, sprite.texture, sprite.flip_h, tint)

	# Update flowing neon scarf ribbon
	var anchor := global_position + Vector2(-facing * 3.0, -5.0)
	_scarf_points[0] = anchor
	for i in range(1, _scarf_points.size()):
		var prev := _scarf_points[i - 1]
		var target := prev + Vector2(-facing * 4.5, sin(Time.get_ticks_msec() * 0.018 + float(i) * 0.7) * 1.4)
		_scarf_points[i] = _scarf_points[i].lerp(target, minf(1.0, delta * 26.0))
	scarf_line.points = _scarf_points

func _update_camera(delta: float) -> void:
	var target_ahead := float(facing) * (76.0 if absf(velocity.x) > 260.0 else 44.0)
	_look_ahead_x = lerpf(_look_ahead_x, target_ahead, minf(1.0, delta * 4.5))
	var shake_off := Vector2.ZERO
	if _shake_trauma > 0.0:
		var mag := _shake_trauma * _shake_trauma * 12.0
		shake_off = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.2)
	camera.offset = Vector2(_look_ahead_x, -26.0) + shake_off

	# Dynamic speed zoom-out!
	var spd_ratio := clampf((absf(velocity.x) - 220.0) / 240.0, 0.0, 1.0)
	var target_zoom := lerpf(1.0, 0.89, spd_ratio)
	camera.zoom = camera.zoom.lerp(Vector2(target_zoom, target_zoom), minf(1.0, delta * 3.5))

func _update_speed_tier() -> void:
	var spd := absf(velocity.x)
	var tier := "CRUISE"
	var col := Color("00f5ff")
	var ratio := clampf(spd / TURBO_MAX_SPEED, 0.0, 1.0)
	if spd >= 395.0 or is_dashing:
		tier = "HYPER"
		col = Color("ffd166")
	elif spd >= 295.0 or _turbo_timer > 0.0:
		tier = "TURBO"
		col = Color("ff2a85")
	elif spd >= 180.0:
		tier = "FAST"
		col = Color("39ff14")
	_current_tier = tier
	speed_updated.emit(ratio, tier, col)
	GameState.speed_tier_changed.emit(tier, col, ratio)
