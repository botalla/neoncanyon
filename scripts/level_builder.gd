class_name LevelBuilder
extends Node

# Builds 4 handcrafted, high-speed synthwave platformer levels with boost pads,
# hover platforms, laser spikes, patrol drones, energy orb arcs, checkpoints, and finish gates.

static func build_level(container: Node2D, level_idx: int, player: Player, on_finish: Callable) -> Vector2:
	for child in container.get_children():
		child.queue_free()

	var orb_count := 0
	var start_pos := Vector2(64, 240)

	match level_idx:
		0:
			orb_count = _build_level_1(container, player, on_finish)
			start_pos = Vector2(56, 232)
		1:
			orb_count = _build_level_2(container, player, on_finish)
			start_pos = Vector2(56, 232)
		2:
			orb_count = _build_level_3(container, player, on_finish)
			start_pos = Vector2(56, 232)
		_:
			orb_count = _build_level_4(container, player, on_finish)
			start_pos = Vector2(56, 232)

	GameState.orbs_total = orb_count
	return start_pos

static func _plat(c: Node2D, x: float, y: float, w: float, h: float = 22.0, hover: bool = false, move: Vector2 = Vector2.ZERO, spd: float = 1.6) -> void:
	var p := WorldObjects.NeonPlatform.new()
	p.setup(Vector2(x, y), Vector2(w, h), hover, move, spd)
	c.add_child(p)

static func _boost(c: Node2D, x: float, y: float, w: float = 56.0, vel: Vector2 = Vector2(445.0, -75.0)) -> void:
	var b := WorldObjects.BoostPad.new()
	b.setup(Vector2(x, y), w, vel)
	c.add_child(b)

static func _orb(c: Node2D, x: float, y: float, player: Player) -> int:
	var o := WorldObjects.EnergyOrb.new()
	o.setup(Vector2(x, y), player)
	c.add_child(o)
	return 1

static func _orb_line(c: Node2D, x0: float, y0: float, count: int, dx: float, dy: float, player: Player) -> int:
	for i in range(count):
		_orb(c, x0 + float(i) * dx, y0 + float(i) * dy, player)
	return count

static func _orb_arc(c: Node2D, x0: float, y0: float, x1: float, peak_y: float, count: int, player: Player) -> int:
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var x := lerpf(x0, x1, t)
		var y := lerpf(y0, peak_y, sin(t * PI))
		_orb(c, x, y, player)
	return count

static func _spikes(c: Node2D, x: float, y: float, count: int) -> void:
	var s := WorldObjects.LaserSpikes.new()
	s.setup(Vector2(x, y), count)
	c.add_child(s)

static func _drone(c: Node2D, x: float, y: float, dist: float = 56.0, spd: float = 2.0) -> void:
	var d := WorldObjects.PatrolDrone.new()
	d.setup(Vector2(x, y), dist, spd)
	c.add_child(d)

static func _checkpoint(c: Node2D, x: float, y: float) -> void:
	var cp := WorldObjects.CheckpointGate.new()
	cp.setup(Vector2(x, y))
	c.add_child(cp)

static func _finish(c: Node2D, x: float, y: float, on_finish: Callable) -> void:
	var f := WorldObjects.FinishPortal.new()
	f.setup(Vector2(x, y))
	f.reached.connect(on_finish)
	c.add_child(f)

# ==============================================================================
# LEVEL 1: SUNSET OVERPASS (Fast, welcoming intro to speed, boost pads & orbs)
# ==============================================================================
static func _build_level_1(c: Node2D, player: Player, on_finish: Callable) -> int:
	var orbs := 0
	# Starting runway with first boost pad!
	_plat(c, 0, 260, 320, 120)
	_boost(c, 160, 260, 64, Vector2(430, -40))
	orbs += _orb_line(c, 120, 238, 5, 28, 0, player)

	# First jump over canyon gap with orb arc
	orbs += _orb_arc(c, 330, 232, 430, 185, 5, player)
	_plat(c, 420, 248, 220, 130)
	_plat(c, 490, 192, 84, 16, true) # Optional upper hover platform
	orbs += _orb_line(c, 504, 170, 3, 28, 0, player)

	# Step-up highway with laser spike pit in the middle
	_plat(c, 690, 236, 300, 140)
	_spikes(c, 790, 236, 3)
	orbs += _orb_arc(c, 770, 210, 860, 168, 4, player)

	# High-speed boost jump!
	_boost(c, 920, 236, 60, Vector2(465, -145))
	orbs += _orb_arc(c, 995, 190, 1175, 125, 6, player)

	# Mid-level checkpoint island
	_plat(c, 1150, 218, 240, 160)
	_checkpoint(c, 1210, 218)
	_drone(c, 1320, 196, 40, 2.0)

	# Hover platform stepping stones
	_plat(c, 1450, 200, 84, 16, true)
	orbs += _orb_line(c, 1468, 178, 2, 34, 0, player)
	_plat(c, 1595, 174, 84, 16, true, Vector2(0, 34), 1.8)
	orbs += _orb_line(c, 1615, 150, 2, 34, 0, player)
	_plat(c, 1745, 212, 260, 160)
	_boost(c, 1800, 212, 64, Vector2(455, -50))
	orbs += _orb_line(c, 1875, 188, 4, 28, 0, player)

	# Final turbo stretch to finish gate
	_plat(c, 2080, 224, 340, 150)
	_spikes(c, 2170, 224, 2)
	orbs += _orb_arc(c, 2150, 198, 2225, 165, 3, player)
	_finish(c, 2350, 224, on_finish)
	return orbs

# ==============================================================================
# LEVEL 2: ZURBO DISTRICT (Hover platforms, patrol drones & split routes)
# ==============================================================================
static func _build_level_2(c: Node2D, player: Player, on_finish: Callable) -> int:
	var orbs := 0
	_plat(c, 0, 260, 260, 120)
	_boost(c, 155, 260, 60, Vector2(450, -60))
	orbs += _orb_line(c, 120, 236, 4, 28, 0, player)

	# Split high/low neon overpass
	_plat(c, 330, 248, 280, 130)
	_spikes(c, 420, 248, 4)
	_plat(c, 405, 178, 100, 16, true)
	orbs += _orb_line(c, 422, 154, 3, 28, 0, player)
	_drone(c, 550, 224, 36, 2.4)

	# Moving hover bridge sequence
	_plat(c, 680, 226, 86, 16, true, Vector2(60, 0), 1.7)
	orbs += _orb(c, 745, 198, player)
	_plat(c, 880, 196, 86, 16, true, Vector2(0, 48), 2.0)
	orbs += _orb_arc(c, 960, 175, 1065, 138, 4, player)

	# Checkpoint + Drone alley
	_plat(c, 1045, 224, 320, 150)
	_checkpoint(c, 1090, 224)
	_boost(c, 1140, 224, 56, Vector2(460, -30))
	_drone(c, 1245, 204, 34, 2.2)
	_drone(c, 1320, 204, 30, 2.5)
	orbs += _orb_line(c, 1210, 180, 5, 28, 0, player)

	# Canyon jump with twin hover platforms
	_plat(c, 1445, 204, 78, 16, true)
	_plat(c, 1585, 166, 78, 16, true)
	orbs += _orb_arc(c, 1465, 176, 1645, 122, 5, player)
	_plat(c, 1730, 224, 240, 150)
	_spikes(c, 1800, 224, 3)
	_boost(c, 1890, 224, 60, Vector2(475, -135))
	orbs += _orb_arc(c, 1975, 175, 2145, 112, 6, player)

	# Finish platform
	_plat(c, 2120, 214, 320, 160)
	_drone(c, 2230, 192, 42, 2.6)
	_finish(c, 2375, 214, on_finish)
	return orbs

# ==============================================================================
# LEVEL 3: SKYWAY EXPRESS (High-altitude speedway, chain boosts & aerial combos)
# ==============================================================================
static func _build_level_3(c: Node2D, player: Player, on_finish: Callable) -> int:
	var orbs := 0
	_plat(c, 0, 250, 240, 130)
	_boost(c, 150, 250, 64, Vector2(470, -135))
	orbs += _orb_arc(c, 230, 200, 390, 130, 5, player)

	# Elevated skyway tower 1
	_plat(c, 370, 210, 200, 170)
	_drone(c, 470, 188, 45, 2.4)
	_boost(c, 500, 210, 56, Vector2(470, -120))

	# Mid-air hover chain
	_plat(c, 650, 180, 74, 16, true)
	orbs += _orb_line(c, 666, 156, 2, 32, 0, player)
	_plat(c, 790, 150, 74, 16, true, Vector2(0, 40), 2.2)
	orbs += _orb_line(c, 806, 126, 2, 32, 0, player)
	_plat(c, 935, 192, 74, 16, true)
	_drone(c, 972, 160, 28, 2.8)

	# Checkpoint tower
	_plat(c, 1085, 224, 280, 155)
	_checkpoint(c, 1130, 224)
	_spikes(c, 1200, 224, 3)
	_boost(c, 1285, 224, 60, Vector2(485, -145))
	orbs += _orb_arc(c, 1365, 175, 1555, 105, 6, player)

	# Speed gauntlet deck
	_plat(c, 1530, 200, 360, 180)
	_spikes(c, 1610, 200, 3)
	_drone(c, 1720, 178, 38, 2.6)
	_spikes(c, 1790, 200, 3)
	_plat(c, 1660, 134, 110, 16, true) # High-speed upper bypass
	orbs += _orb_line(c, 1676, 112, 4, 26, 0, player)

	# Final turbo leap!
	_plat(c, 1965, 214, 140, 160)
	_boost(c, 2025, 214, 64, Vector2(495, -155))
	orbs += _orb_arc(c, 2110, 165, 2295, 100, 6, player)
	_plat(c, 2270, 206, 300, 170)
	_finish(c, 2500, 206, on_finish)
	return orbs

# ==============================================================================
# LEVEL 4: NEON CANYON (The signature stage from the reference concept art!)
# ==============================================================================
static func _build_level_4(c: Node2D, player: Player, on_finish: Callable) -> int:
	var orbs := 0
	# Iconic opening straightaway with >>>> boost chevrons into a stepped ramp & hover blocks over laser spikes!
	_plat(c, 0, 266, 260, 120)
	_boost(c, 120, 266, 72, Vector2(460, -45))
	orbs += _orb_line(c, 110, 240, 4, 30, 0, player)

	# Stepped neon ramp
	_plat(c, 256, 246, 86, 140)
	_orb(c, 326, 216, player) # Floating orb right before the jump, just like the image!

	# Laser spike pit with floating cyan hover-blocks overhead (exact visual homage!)
	_plat(c, 342, 276, 120, 110)
	_spikes(c, 354, 276, 6)
	_plat(c, 366, 212, 82, 16, true)
	orbs += _orb_line(c, 382, 188, 2, 34, 0, player)

	# Neon canyon ledge with orbs & drone
	_plat(c, 462, 250, 240, 130)
	orbs += _orb_line(c, 505, 226, 3, 28, 0, player)
	_drone(c, 620, 226, 40, 2.7)

	# Turbo canyon launch!
	_boost(c, 635, 250, 60, Vector2(485, -150))
	orbs += _orb_arc(c, 715, 195, 910, 118, 6, player)

	# Elevated twin hover highway
	_plat(c, 885, 206, 92, 16, true, Vector2(56, 0), 2.1)
	_plat(c, 1085, 184, 92, 16, true, Vector2(0, 44), 2.2)
	orbs += _orb_line(c, 1105, 158, 3, 26, 0, player)

	# Checkpoint plaza
	_plat(c, 1245, 232, 300, 150)
	_checkpoint(c, 1295, 232)
	_boost(c, 1360, 232, 64, Vector2(485, -50))
	_drone(c, 1475, 210, 36, 2.8)
	orbs += _orb_line(c, 1410, 188, 4, 28, 0, player)

	# High-speed spike & drone slalom
	_plat(c, 1620, 222, 420, 160)
	_spikes(c, 1695, 222, 3)
	_plat(c, 1755, 164, 90, 16, true)
	orbs += _orb_line(c, 1775, 140, 3, 26, 0, player)
	_drone(c, 1845, 198, 42, 3.0)
	_spikes(c, 1915, 222, 3)
	_boost(c, 1975, 222, 60, Vector2(500, -155))

	# Epic aerial hyper-jump to the Neon Canyon Finish Gate!
	orbs += _orb_arc(c, 2060, 172, 2265, 96, 7, player)
	_plat(c, 2235, 210, 100, 16, true)
	_drone(c, 2285, 180, 30, 3.0)
	_plat(c, 2400, 224, 340, 160)
	orbs += _orb_line(c, 2440, 198, 4, 28, 0, player)
	_finish(c, 2665, 224, on_finish)
	return orbs
