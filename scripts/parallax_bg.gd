extends Node2D

# Multi-layer synthwave scrolling parallax background inspired by Neon Canyon.
# Renders inside a CanvasLayer at layer = -10 and tracks camera_pos smoothly.

var camera_pos: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _train_x: float = -300.0
var _cars: Array[Dictionary] = []
var _shuttles: Array[Dictionary] = []
var _stars: Array[Vector3] = []
var _theme_shift: float = 0.0 # Slight hue shift per level for variety

const SIGNS := ["NEON", "ZURBO", "SPEED", "GO >>", "TURBO", "CYBER"]

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2084
	for i in range(42):
		_stars.append(Vector3(rng.randf(), rng.randf_range(0.02, 0.36), rng.randf_range(1.5, 4.0)))
	for i in range(8):
		_cars.append({
			"x": rng.randf_range(0.0, 900.0),
			"speed": rng.randf_range(95.0, 185.0) * (1.0 if i % 2 == 0 else -1.0),
			"lane": i % 2,
			"col": Color("00f5ff") if i % 3 != 0 else Color("ff2a85"),
		})
	for i in range(3):
		_shuttles.append({
			"x": rng.randf_range(0.0, 800.0),
			"y": rng.randf_range(0.30, 0.50),
			"speed": rng.randf_range(35.0, 65.0),
		})

func set_level_theme(level_idx: int) -> void:
	_theme_shift = float(level_idx) * 0.05

func _process(delta: float) -> void:
	_time += delta
	_train_x += 340.0 * delta
	if _train_x > 1600.0:
		_train_x = -420.0
	for car in _cars:
		car["x"] = fposmod(float(car["x"]) + float(car["speed"]) * delta, 960.0)
	for sh in _shuttles:
		sh["x"] = fposmod(float(sh["x"]) + float(sh["speed"]) * delta, 960.0)
	queue_redraw()

func _draw() -> void:
	var vp := get_viewport_rect().size
	var w := vp.x
	var h := vp.y
	var horizon_y := h * 0.62 - clampf(camera_pos.y * 0.02, -16.0, 16.0)

	# 1. SKY GRADIENT (deep violet -> magenta -> coral -> warm sunset gold)
	var bands := 14
	var c_top := Color.from_hsv(fposmod(0.75 + _theme_shift, 1.0), 0.72, 0.22)
	var c_mid := Color.from_hsv(fposmod(0.86 + _theme_shift * 0.5, 1.0), 0.66, 0.48)
	var c_hor := Color("ff7b54")
	for i in range(bands):
		var t0 := float(i) / float(bands)
		var t1 := float(i + 1) / float(bands)
		var col: Color
		if t0 < 0.55:
			col = c_top.lerp(c_mid, t0 / 0.55)
		else:
			col = c_mid.lerp(c_hor, (t0 - 0.55) / 0.45)
		draw_rect(Rect2(0, t0 * horizon_y, w, (t1 - t0) * horizon_y + 2.0), col)

	# Lower abyss below horizon
	draw_rect(Rect2(0, horizon_y, w, h - horizon_y + 4.0), Color("24103a"))
	draw_rect(Rect2(0, horizon_y, w, (h - horizon_y) * 0.45), Color(0.55, 0.16, 0.42, 0.42))

	# Twinkling stars
	for s in _stars:
		var a := 0.35 + 0.55 * (0.5 + 0.5 * sin(_time * s.z + s.x * 20.0))
		draw_rect(Rect2(s.x * w, s.y * horizon_y, 2.0, 2.0), Color(0.85, 0.95, 1.0, a))

	# 2. GIANT STRIPED SYNTHWAVE SUN
	var sun_center := Vector2(w * 0.50, horizon_y - h * 0.14)
	var sun_r := minf(w, h) * 0.22
	# Soft outer halo
	draw_circle(sun_center, sun_r * 1.35, Color(1.0, 0.48, 0.35, 0.12))
	draw_circle(sun_center, sun_r * 1.14, Color(1.0, 0.68, 0.32, 0.18))
	# Striped sun slices
	var slice_count := 26
	for i in range(slice_count):
		var fy := -1.0 + 2.0 * (float(i) / float(slice_count))
		var py := sun_center.y + fy * sun_r
		# Classic synthwave horizontal scanline gaps on lower half
		if fy > 0.15 and (i % 2 == 0):
			continue
		var half_w := sqrt(maxf(0.0, 1.0 - fy * fy)) * sun_r
		var slice_h := (2.0 * sun_r / float(slice_count)) + 0.6
		var sun_col := Color("fff07c").lerp(Color("ff4f79"), clampf((fy + 0.8) * 0.58, 0.0, 1.0))
		draw_rect(Rect2(sun_center.x - half_w, py, half_w * 2.0, slice_h), sun_col)

	# 3. RETRO DRIFTING CLOUDS (0.04x parallax)
	var cloud_scroll := fposmod(camera_pos.x * 0.04 + _time * 4.0, w + 200.0)
	for i in range(5):
		var cx := fposmod(float(i) * (w * 0.27) - cloud_scroll, w + 180.0) - 90.0
		var cy := h * (0.14 + float(i % 3) * 0.09)
		_draw_retro_cloud(Vector2(cx, cy), 42.0 + float(i % 2) * 18.0)

	# 4. PERSPECTIVE SYNTHWAVE HORIZON GRID (0.10x parallax)
	_draw_horizon_grid(w, h, horizon_y)

	# 5. FAR CITY SKYLINE & FLYING SHUTTLES (0.12x parallax)
	_draw_far_city(w, horizon_y)
	for sh in _shuttles:
		var sx := fposmod(float(sh["x"]) - camera_pos.x * 0.12, w + 80.0) - 40.0
		var sy := h * float(sh["y"])
		draw_rect(Rect2(sx, sy, 10, 3), Color("28345c"))
		draw_rect(Rect2(sx + 6, sy, 4, 2), Color("00f5ff"))
		draw_line(Vector2(sx - 14, sy + 1.5), Vector2(sx, sy + 1.5), Color(0.0, 0.96, 1.0, 0.55), 1.5)

	# 6. CYBERPUNK STEPPED ZIGGURAT & HIGHWAY WITH HOVER-CARS (0.24x parallax)
	_draw_ziggurat_layer(w, h, horizon_y)

	# 7. ELEVATED MONORAIL TRACK & SPEEDING CYBER-TRAIN (0.46x parallax)
	_draw_monorail_layer(w, h, horizon_y)

	# 8. MID-NEAR CYBER TOWERS & GLOWING NEON BILLBOARDS (0.72x parallax)
	_draw_near_towers_layer(w, h, horizon_y)

func _draw_retro_cloud(pos: Vector2, width: float) -> void:
	var c_body := Color(0.36, 0.16, 0.44, 0.72)
	var c_rim := Color(1.0, 0.56, 0.48, 0.65)
	draw_rect(Rect2(pos.x, pos.y, width, 7.0), c_body)
	draw_rect(Rect2(pos.x + 8.0, pos.y - 5.0, width * 0.58, 6.0), c_body)
	draw_rect(Rect2(pos.x + 16.0, pos.y - 9.0, width * 0.30, 5.0), c_body)
	draw_rect(Rect2(pos.x + 2.0, pos.y + 6.0, width - 4.0, 2.0), c_rim)

func _draw_horizon_grid(w: float, h: float, horizon_y: float) -> void:
	var grid_col := Color(1.0, 0.28, 0.62, 0.36)
	var grid_bright := Color(1.0, 0.62, 0.38, 0.45)
	# Horizontal perspective lines
	for i in range(1, 11):
		var t := float(i) / 10.0
		var y := horizon_y + pow(t, 1.9) * (h - horizon_y)
		draw_line(Vector2(0, y), Vector2(w, y), grid_col, 1.0)
	# Vanishing radial lines scrolling with camera_pos.x
	var vanish := Vector2(w * 0.5, horizon_y)
	var spacing := 56.0
	var offset := fposmod(-camera_pos.x * 0.16, spacing)
	var cols := int(w / spacing) + 12
	for i in range(-6, cols):
		var bx := float(i) * spacing + offset
		var top_x := lerpf(vanish.x, bx, 0.12)
		draw_line(Vector2(top_x, horizon_y), Vector2(bx, h), grid_bright if i % 2 == 0 else grid_col, 1.0)

func _draw_far_city(w: float, horizon_y: float) -> void:
	var tile_w := 360.0
	var scroll := fposmod(camera_pos.x * 0.12, tile_w)
	var bldgs := [
		[10, 48, 22], [38, 76, 20], [64, 38, 28], [102, 92, 24],
		[136, 56, 20], [170, 68, 30], [212, 44, 22], [244, 84, 26],
		[282, 52, 24], [316, 70, 28],
	]
	var c_sil := Color("271546")
	var c_rim := Color("9a3875")
	for rep in range(-1, int(ceil(w / tile_w)) + 2):
		var base_x := float(rep) * tile_w - scroll
		for b in bldgs:
			var bx := base_x + float(b[0])
			var bh := float(b[1])
			var bw := float(b[2])
			draw_rect(Rect2(bx, horizon_y - bh, bw, bh + 10.0), c_sil)
			draw_rect(Rect2(bx, horizon_y - bh, bw, 2.0), c_rim)
			# Antenna spire
			draw_line(Vector2(bx + bw * 0.5, horizon_y - bh), Vector2(bx + bw * 0.5, horizon_y - bh - 12.0), c_rim, 1.0)
			# Tiny glowing windows
			for wy in range(6, int(bh) - 8, 8):
				if (int(b[0]) + wy) % 3 != 0:
					draw_rect(Rect2(bx + 4, horizon_y - bh + wy, 3, 2), Color("ffd166", 0.55))
				if (int(b[0]) + wy) % 4 == 0:
					draw_rect(Rect2(bx + bw - 8, horizon_y - bh + wy, 4, 2), Color("00f5ff", 0.5))

func _draw_ziggurat_layer(w: float, h: float, horizon_y: float) -> void:
	var tile_w := 560.0
	var scroll := fposmod(camera_pos.x * 0.24, tile_w)
	var base_y := horizon_y + 42.0
	for rep in range(-1, int(ceil(w / tile_w)) + 2):
		var ox := float(rep) * tile_w - scroll
		# Iconic stepped cyberpunk ziggurat / pyramid (from reference image!)
		var zx := ox + 280.0
		var tiers := [
			[156.0, 20.0], [126.0, 18.0], [96.0, 16.0], [66.0, 14.0], [38.0, 14.0]
		]
		var cur_y := base_y
		for idx in range(tiers.size()):
			var tw: float = tiers[idx][0]
			var th: float = tiers[idx][1]
			cur_y -= th
			draw_rect(Rect2(zx - tw * 0.5, cur_y, tw, th), Color("241b47"))
			draw_rect(Rect2(zx - tw * 0.5, cur_y, tw, 2.0), Color("00f5ff", 0.65) if idx % 2 == 0 else Color("ff2a85", 0.65))
			# Window bands
			for wx in range(int(-tw * 0.4), int(tw * 0.4), 14):
				draw_rect(Rect2(zx + float(wx), cur_y + 6.0, 7.0, 2.0), Color("00f5ff", 0.72))
		# Spire on top
		draw_rect(Rect2(zx - 3.0, cur_y - 14.0, 6.0, 14.0), Color("362866"))
		draw_line(Vector2(zx, cur_y - 14.0), Vector2(zx, cur_y - 34.0), Color("ff2a85"), 2.0)

		# Elevated sweeping highway bridge behind mid-ground
		var road_y := base_y + 10.0
		draw_rect(Rect2(ox, road_y, tile_w + 2.0, 8.0), Color("1e1b3d"))
		draw_line(Vector2(ox, road_y), Vector2(ox + tile_w + 2.0, road_y), Color("ff2a85", 0.75), 1.5)
		draw_line(Vector2(ox, road_y + 8.0), Vector2(ox + tile_w + 2.0, road_y + 8.0), Color("00f5ff", 0.55), 1.0)
		# Support columns
		for px in [60.0, 220.0, 420.0]:
			draw_rect(Rect2(ox + px, road_y + 8.0, 10.0, h - road_y), Color("161330"))

	# Zooming hover-cars on the elevated highway
	var highway_y := base_y + 6.0
	for car in _cars:
		var cx := fposmod(float(car["x"]) - camera_pos.x * 0.24, w + 120.0) - 60.0
		var cy := highway_y + float(car["lane"]) * 3.0
		var col: Color = car["col"]
		var dir := 1.0 if float(car["speed"]) > 0.0 else -1.0
		draw_line(Vector2(cx - dir * 18.0, cy + 1.0), Vector2(cx, cy + 1.0), Color(col.r, col.g, col.b, 0.55), 2.0)
		draw_rect(Rect2(cx - 5.0, cy - 1.0, 10.0, 3.0), Color("2b325c"))
		draw_rect(Rect2(cx + (2.0 if dir > 0 else -5.0), cy - 1.0, 3.0, 2.0), col)

func _draw_monorail_layer(w: float, h: float, horizon_y: float) -> void:
	var track_y := horizon_y - 16.0
	var tile_w := 440.0
	var scroll := fposmod(camera_pos.x * 0.46, tile_w)

	# Continuous monorail girder beam
	draw_rect(Rect2(0, track_y, w, 9.0), Color("181d3b"))
	draw_line(Vector2(0, track_y), Vector2(w, track_y), Color("00f5ff", 0.85), 1.5)
	draw_line(Vector2(0, track_y + 8.0), Vector2(w, track_y + 8.0), Color("ff2a85", 0.7), 1.5)

	for rep in range(-1, int(ceil(w / tile_w)) + 2):
		var ox := float(rep) * tile_w - scroll
		# Heavy lattice truss pillar
		for px in [80.0, 300.0]:
			var x: float = ox + float(px)
			draw_rect(Rect2(x, track_y + 9.0, 14.0, h - track_y), Color("131730"))
			draw_rect(Rect2(x + 2.0, track_y + 9.0, 2.0, h - track_y), Color("28345c"))
			# Cross braces
			for by in range(int(track_y) + 14, int(h), 18):
				draw_line(Vector2(x + 2, by), Vector2(x + 12, by + 14), Color("2d3a68"), 1.0)
				draw_line(Vector2(x + 12, by), Vector2(x + 2, by + 14), Color("2d3a68"), 1.0)

		# Hanging cargo crates (iconic detail from the reference image!)
		var crate_x := ox + 190.0
		draw_line(Vector2(crate_x + 6, track_y + 9), Vector2(crate_x + 6, track_y + 34), Color("445282"), 1.5)
		draw_line(Vector2(crate_x + 22, track_y + 9), Vector2(crate_x + 22, track_y + 34), Color("445282"), 1.5)
		draw_rect(Rect2(crate_x, track_y + 34, 28, 20), Color("1f2647"))
		draw_rect(Rect2(crate_x, track_y + 34, 28, 20), Color("4e649c"), false, 1.5)
		draw_line(Vector2(crate_x + 2, track_y + 36), Vector2(crate_x + 26, track_y + 52), Color("364675"), 1.0)

	# Speeding Cyber-Train on the monorail!
	var tx := _train_x - fposmod(camera_pos.x * 0.46, 1600.0)
	if tx < -420.0:
		tx += 1600.0
	# Speed streaks behind train
	for i in range(4):
		var sy := track_y - 12.0 + float(i) * 3.0
		draw_line(Vector2(tx - 65.0 - float(i) * 12.0, sy), Vector2(tx, sy), Color(0.0, 0.96, 1.0, 0.45 - float(i) * 0.08), 1.5)
	# 4 train cars
	for c in range(4):
		var cx := tx + float(c) * 34.0
		draw_rect(Rect2(cx, track_y - 13.0, 31.0, 12.0), Color("1e2952"))
		draw_rect(Rect2(cx + 2.0, track_y - 10.0, 27.0, 4.0), Color("00f5ff"))
		draw_rect(Rect2(cx, track_y - 4.0, 31.0, 2.0), Color("ff2a85"))
	# Nose cone headlight
	draw_rect(Rect2(tx + 136.0, track_y - 11.0, 10.0, 10.0), Color("304178"))
	draw_rect(Rect2(tx + 143.0, track_y - 8.0, 5.0, 4.0), Color("ffffff"))

func _draw_near_towers_layer(w: float, h: float, horizon_y: float) -> void:
	var tile_w := 520.0
	var scroll := fposmod(camera_pos.x * 0.72, tile_w)
	var font := ThemeDB.fallback_font
	for rep in range(-1, int(ceil(w / tile_w)) + 2):
		var ox := float(rep) * tile_w - scroll
		# Left cyber tower with glowing pink NEON/ZURBO billboard
		var bx1 := ox + 32.0
		var by1 := horizon_y - 68.0
		draw_rect(Rect2(bx1, by1, 66.0, h - by1 + 10.0), Color("141730"))
		draw_rect(Rect2(bx1, by1, 3.0, h - by1 + 10.0), Color("ff2a85", 0.55))
		draw_rect(Rect2(bx1 + 63.0, by1, 3.0, h - by1 + 10.0), Color("00f5ff", 0.45))
		# Billboard 1
		var sign_idx1 := absi(rep * 2) % SIGNS.size()
		var flicker1 := 0.85 + 0.15 * sin(_time * 11.0 + float(rep))
		_draw_neon_sign(font, Vector2(bx1 - 6.0, by1 + 22.0), SIGNS[sign_idx1], Color("ff2a85"), flicker1)

		# Right cyber tower with cyan/lime SPEED / GO >> billboard
		var bx2 := ox + 310.0
		var by2 := horizon_y - 44.0
		draw_rect(Rect2(bx2, by2, 74.0, h - by2 + 10.0), Color("161a36"))
		draw_rect(Rect2(bx2, by2, 74.0, 3.0), Color("00f5ff", 0.6))
		var sign_idx2 := absi(rep * 2 + 1) % SIGNS.size()
		var col2 := Color("00f5ff") if sign_idx2 % 2 == 0 else Color("39ff14")
		var flicker2 := 0.88 + 0.12 * cos(_time * 7.5 + float(rep) * 2.0)
		_draw_neon_sign(font, Vector2(bx2 + 4.0, by2 + 26.0), SIGNS[sign_idx2], col2, flicker2)

		# Dangling catenary cable between towers
		var p0 := Vector2(bx1 + 66.0, by1 + 48.0)
		var p2 := Vector2(bx2, by2 + 24.0)
		var prev := p0
		for seg in range(1, 9):
			var t := float(seg) / 8.0
			var pt := p0.lerp(p2, t)
			pt.y += sin(t * PI) * 22.0
			draw_line(prev, pt, Color("100e24"), 1.5)
			prev = pt

func _draw_neon_sign(font: Font, pos: Vector2, text: String, col: Color, alpha: float) -> void:
	var box := Rect2(pos.x, pos.y, 64.0, 20.0)
	draw_rect(box.grow(3.0), Color(col.r, col.g, col.b, 0.16 * alpha))
	draw_rect(box, Color(0.08, 0.06, 0.18, 0.92))
	draw_rect(box, Color(col.r, col.g, col.b, 0.92 * alpha), false, 1.5)
	if font != null:
		draw_string(font, pos + Vector2(7.0, 14.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(col.r, col.g, col.b, alpha))
