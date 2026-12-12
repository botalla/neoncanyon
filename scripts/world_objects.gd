class_name WorldObjects
extends Node

# ==============================================================================
# 1. REACTIVE NEON PLATFORM (Static or Moving Hover Platform)
# ==============================================================================
class NeonPlatform extends AnimatableBody2D:
	var size: Vector2 = Vector2(96, 20)
	var accent: Color = Color("00f5ff")
	var accent2: Color = Color("ff2a85")
	var is_hover: bool = false
	var move_offset: Vector2 = Vector2.ZERO
	var move_speed: float = 1.6
	var _origin: Vector2 = Vector2.ZERO
	var _t: float = 0.0
	var _pulse: float = 0.0

	func setup(p_pos: Vector2, p_size: Vector2, p_hover: bool = false, p_move: Vector2 = Vector2.ZERO, p_speed: float = 1.6) -> void:
		position = p_pos
		_origin = p_pos
		size = p_size
		is_hover = p_hover
		move_offset = p_move
		move_speed = p_speed
		sync_to_physics = true
		collision_layer = 1
		collision_mask = 0

		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = size
		col.shape = sh
		col.position = size * 0.5
		add_child(col)

	func pulse_neon(strength: float = 1.0) -> void:
		_pulse = maxf(_pulse, strength)

	func _physics_process(delta: float) -> void:
		if move_offset.length_squared() > 1.0:
			_t += delta * move_speed
			position = _origin + move_offset * (0.5 - 0.5 * cos(_t))
		if _pulse > 0.0:
			_pulse = maxf(0.0, _pulse - delta * 3.2)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# Dark cyber-steel base
		draw_rect(r, Color("141933"))
		# Lower shadow bevel
		draw_rect(Rect2(0, size.y - 4, size.x, 4), Color("0b0d1f"))
		# Internal tech ribs / girder details
		var step := 24
		for x in range(8, int(size.x) - 6, step):
			draw_rect(Rect2(x, 6, 12, maxf(4.0, size.y - 11.0)), Color("1e274d"))
			draw_rect(Rect2(x + 2, 8, 8, 2), Color(accent2.r, accent2.g, accent2.b, 0.55 + _pulse * 0.45))

		# Reactive bright neon top strip!
		var glow_col := accent.lerp(Color.WHITE, _pulse * 0.65)
		draw_rect(Rect2(0, 0, size.x, 3), glow_col)
		if _pulse > 0.05:
			draw_rect(Rect2(0, -2, size.x, 6), Color(accent.r, accent.g, accent.b, _pulse * 0.35))
		# Neon side edge trims
		draw_rect(Rect2(0, 0, 2, size.y), accent2)
		draw_rect(Rect2(size.x - 2, 0, 2, size.y), accent)

		# Hover thruster glow underneath floating platforms
		if is_hover:
			draw_rect(Rect2(6, size.y, size.x - 12, 2), Color(0.0, 0.96, 1.0, 0.55))
			draw_rect(Rect2(12, size.y + 2, size.x - 24, 2), Color(1.0, 0.16, 0.52, 0.35))

# ==============================================================================
# 2. NEON BOOST PAD (Scrolling >>>> chevrons from the reference image!)
# ==============================================================================
class BoostPad extends Area2D:
	var boost_vel: Vector2 = Vector2(445.0, -70.0)
	var width: float = 56.0
	var _t: float = 0.0
	var _cooldown: float = 0.0
	var _flash: float = 0.0

	func setup(p_pos: Vector2, p_width: float = 56.0, p_vel: Vector2 = Vector2(445.0, -70.0)) -> void:
		position = p_pos
		width = p_width
		boost_vel = p_vel
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(width, 16)
		col.shape = sh
		col.position = Vector2(width * 0.5, -6)
		add_child(col)
		body_entered.connect(_on_body_entered)

	func _on_body_entered(body: Node) -> void:
		if _cooldown > 0.0:
			return
		if body is Player:
			_cooldown = 0.35
			_flash = 1.0
			body.apply_boost(boost_vel, 2.5)
			FxSpawner.spawn_popup(get_parent(), position + Vector2(width * 0.5, -20), "TURBO!", Color("ff2a85"))

	func _process(delta: float) -> void:
		_t += delta * 10.0
		if _cooldown > 0.0:
			_cooldown -= delta
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta * 3.0)
		queue_redraw()

	func _draw() -> void:
		# Glowing pad base
		draw_rect(Rect2(0, -3, width, 4), Color("00f5ff") if _flash <= 0.1 else Color.WHITE)
		# Animated scrolling >>>> chevrons!
		var count := int(width / 12.0)
		var active_idx := int(_t) % maxi(count, 1)
		for i in range(count):
			var cx := 6.0 + float(i) * 12.0
			var is_lit := (i == active_idx) or (i == (active_idx + 1) % maxi(count, 1)) or _flash > 0.2
			var col := Color("ff2a85") if i % 2 == 0 else Color("00f5ff")
			if is_lit:
				col = col.lerp(Color.WHITE, 0.5)
			else:
				col.a = 0.45
			draw_line(Vector2(cx - 4, -14), Vector2(cx + 2, -9), col, 2.2)
			draw_line(Vector2(cx + 2, -9), Vector2(cx - 4, -4), col, 2.2)

# ==============================================================================
# 3. ENERGY ORB / CYBER CUBE COLLECTIBLE
# ==============================================================================
class EnergyOrb extends Area2D:
	var _sprite: Sprite2D
	var _glow: Sprite2D
	var _base_y: float = 0.0
	var _t: float = 0.0
	var _collected: bool = false
	var _player_ref: Player = null

	func setup(p_pos: Vector2, p_player: Player = null) -> void:
		position = p_pos
		_base_y = p_pos.y
		_t = p_pos.x * 0.04
		_player_ref = p_player
		collision_layer = 8
		collision_mask = 2

		var col := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 10.0
		col.shape = sh
		add_child(col)

		_glow = Sprite2D.new()
		_glow.texture = ArtFactory.get_tex("glow")
		_glow.modulate = Color(0.0, 0.96, 1.0, 0.48)
		_glow.scale = Vector2(0.95, 0.95)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = mat
		add_child(_glow)

		_sprite = Sprite2D.new()
		_sprite.texture = ArtFactory.get_tex("orb_0")
		add_child(_sprite)

		body_entered.connect(_on_body_entered)

	func _process(delta: float) -> void:
		if _collected:
			return
		_t += delta * 6.0
		position.y = _base_y + sin(_t) * 3.5
		var frame := int(_t * 1.4) % 4
		_sprite.texture = ArtFactory.get_tex("orb_%d" % frame)
		_glow.scale = Vector2.ONE * (0.88 + 0.16 * sin(_t * 1.5))

		# Subtle magnetic pull when runner zips close!
		if _player_ref != null and is_instance_valid(_player_ref):
			var dist := global_position.distance_to(_player_ref.global_position)
			if dist < 48.0:
				global_position = global_position.lerp(_player_ref.global_position, minf(1.0, delta * 12.0))
				_base_y = position.y

	func _on_body_entered(body: Node) -> void:
		if _collected or not (body is Player):
			return
		_collected = true
		GameState.orbs_collected += 1
		var gained := GameState.add_score(100, true)
		body.refresh_dash()
		var pitch := 1.0 + float(mini(GameState.combo, 10)) * 0.055
		Sfx.play("orb", pitch)
		FxSpawner.spawn_burst(get_parent(), global_position, Color("00f5ff"), 14, 50.0, 145.0, 120.0, 0.35)
		FxSpawner.spawn_ring(get_parent(), global_position, Color("ff2a85"), 0.2, 1.4, 0.2)
		var label := "+%d" % gained
		if GameState.combo >= 3:
			label += " x%d!" % GameState.combo
		FxSpawner.spawn_popup(get_parent(), global_position, label, Color("ffd166") if GameState.combo >= 3 else Color("00f5ff"))
		queue_free()

# ==============================================================================
# 4. LASER SPIKES HAZARD
# ==============================================================================
class LaserSpikes extends Area2D:
	var count: int = 3

	func setup(p_pos: Vector2, p_count: int = 3) -> void:
		position = p_pos
		count = maxi(1, p_count)
		collision_layer = 4
		collision_mask = 2

		var total_w := float(count) * 16.0
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(total_w - 4.0, 10.0)
		col.shape = sh
		col.position = Vector2(total_w * 0.5, -5.0)
		add_child(col)

		var tex := ArtFactory.get_tex("spike")
		for i in range(count):
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.position = Vector2(float(i) * 16.0 + 8.0, -7.0)
			add_child(sp)

		body_entered.connect(_on_body_entered)

	func _on_body_entered(body: Node) -> void:
		if body is Player:
			body.take_hit(Vector2(-body.facing, -1.0))

# ==============================================================================
# 5. PATROL CYBER-DRONE (Smashable via Dash or Stomp!)
# ==============================================================================
class PatrolDrone extends Area2D:
	var patrol_dist: float = 64.0
	var patrol_speed: float = 2.0
	var _origin: Vector2 = Vector2.ZERO
	var _t: float = 0.0
	var _sprite: Sprite2D
	var _dead: bool = false

	func setup(p_pos: Vector2, p_dist: float = 64.0, p_speed: float = 2.0) -> void:
		position = p_pos
		_origin = p_pos
		patrol_dist = p_dist
		patrol_speed = p_speed
		collision_layer = 16
		collision_mask = 2

		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(18, 14)
		col.shape = sh
		add_child(col)

		var glow := Sprite2D.new()
		glow.texture = ArtFactory.get_tex("glow")
		glow.modulate = Color(1.0, 0.16, 0.52, 0.4)
		glow.scale = Vector2(1.1, 1.1)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		add_child(glow)

		_sprite = Sprite2D.new()
		_sprite.texture = ArtFactory.get_tex("drone_0")
		add_child(_sprite)

		body_entered.connect(_on_body_entered)

	func _process(delta: float) -> void:
		if _dead:
			return
		_t += delta * patrol_speed
		position.x = _origin.x + sin(_t) * patrol_dist
		position.y = _origin.y + cos(_t * 2.0) * 5.0
		_sprite.texture = ArtFactory.get_tex("drone_%d" % (int(_t * 4.0) % 2))

	func _on_body_entered(body: Node) -> void:
		if _dead or not (body is Player):
			return
		var p: Player = body as Player
		# Player smashes drone if dashing OR stomping from above!
		var is_stomp: bool = p.velocity.y > 0.0 and p.global_position.y < global_position.y - 2.0
		if p.is_dashing or is_stomp:
			_dead = true
			var gained := GameState.add_score(250, true)
			p.smash_bounce()
			Sfx.play("smash")
			FxSpawner.spawn_burst(get_parent(), global_position, Color("ff2a85"), 24, 70.0, 210.0, 200.0, 0.45)
			FxSpawner.spawn_burst(get_parent(), global_position, Color("00f5ff"), 14, 50.0, 160.0, 140.0, 0.4)
			FxSpawner.spawn_ring(get_parent(), global_position, Color("ffd166"), 0.3, 2.5, 0.25)
			FxSpawner.spawn_popup(get_parent(), global_position, "SMASH +%d!" % gained, Color("39ff14"))
			queue_free()
		else:
			p.take_hit(Vector2(-1.0 if p.global_position.x < global_position.x else 1.0, -1.0))

# ==============================================================================
# 6. CHECKPOINT PILLAR
# ==============================================================================
class CheckpointGate extends Area2D:
	var activated: bool = false
	var _t: float = 0.0

	func setup(p_pos: Vector2) -> void:
		position = p_pos
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(20, 46)
		col.shape = sh
		col.position = Vector2(0, -23)
		add_child(col)
		body_entered.connect(_on_body_entered)

	func _process(delta: float) -> void:
		_t += delta * 5.0
		queue_redraw()

	func _on_body_entered(body: Node) -> void:
		if activated or not (body is Player):
			return
		activated = true
		body.checkpoint_pos = position
		Sfx.play("orb", 1.35)
		FxSpawner.spawn_burst(get_parent(), position + Vector2(0, -24), Color("39ff14"), 18, 50.0, 150.0, 120.0, 0.4)
		FxSpawner.spawn_popup(get_parent(), position + Vector2(0, -34), "CHECKPOINT!", Color("39ff14"))

	func _draw() -> void:
		var col := Color("39ff14") if activated else Color("ff2a85")
		draw_rect(Rect2(-3, -40, 6, 40), Color("1f2647"))
		draw_rect(Rect2(-2, -38, 4, 36), col)
		var pulse := 6.0 + sin(_t) * 2.0
		draw_circle(Vector2(0, -42), pulse, Color(col.r, col.g, col.b, 0.35))
		draw_circle(Vector2(0, -42), 3.5, Color.WHITE if activated else col)

# ==============================================================================
# 7. FINISH PORTAL (GO >> NEON ARCH)
# ==============================================================================
class FinishPortal extends Area2D:
	signal reached
	var _done: bool = false
	var _t: float = 0.0

	func setup(p_pos: Vector2) -> void:
		position = p_pos
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(36, 68)
		col.shape = sh
		col.position = Vector2(0, -34)
		add_child(col)
		body_entered.connect(_on_body_entered)

	func _process(delta: float) -> void:
		_t += delta * 6.0
		queue_redraw()

	func _on_body_entered(body: Node) -> void:
		if _done or not (body is Player):
			return
		_done = true
		Sfx.play("win")
		FxSpawner.spawn_burst(get_parent(), position + Vector2(0, -30), Color("ffd166"), 36, 80.0, 260.0, 160.0, 0.65)
		FxSpawner.spawn_burst(get_parent(), position + Vector2(0, -30), Color("00f5ff"), 28, 70.0, 220.0, 140.0, 0.6)
		FxSpawner.spawn_ring(get_parent(), position + Vector2(0, -30), Color("39ff14"), 0.4, 3.8, 0.45)
		reached.emit()

	func _draw() -> void:
		# Glowing neon archway
		draw_rect(Rect2(-18, -64, 36, 64), Color(0.0, 0.96, 1.0, 0.14 + 0.06 * sin(_t)))
		draw_rect(Rect2(-20, -68, 6, 68), Color("1f2647"))
		draw_rect(Rect2(14, -68, 6, 68), Color("1f2647"))
		draw_rect(Rect2(-22, -74, 44, 14), Color("141933"))
		draw_rect(Rect2(-22, -74, 44, 14), Color("39ff14"), false, 2.0)
		draw_line(Vector2(-17, -60), Vector2(-17, 0), Color("00f5ff"), 2.0)
		draw_line(Vector2(17, -60), Vector2(17, 0), Color("ff2a85"), 2.0)
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(-15, -63), "GO >>", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("39ff14"))
