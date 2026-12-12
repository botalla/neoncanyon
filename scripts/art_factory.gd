extends Node

# Procedural pixel-art texture generator for Neon Canyon.
# Generates crisp ImageTextures once at startup so the APK has zero missing assets.

var textures: Dictionary = {}

# Synthwave Neon Palette (sampled directly from reference concept art)
const COL_CLEAR := Color(0, 0, 0, 0)
const COL_OUTLINE := Color("0e0c1f")
const COL_SUIT_DARK := Color("1c2541")
const COL_SUIT_MID := Color("2f4172")
const COL_SUIT_LIGHT := Color("4f6aa8")
const COL_CYAN := Color("00f5ff")
const COL_CYAN_BRIGHT := Color("a8ffff")
const COL_PINK := Color("ff2a85")
const COL_PINK_BRIGHT := Color("ff8ec4")
const COL_GOLD := Color("ffd166")
const COL_ORANGE := Color("ff7b3a")
const COL_LIME := Color("39ff14")
const COL_WHITE := Color("ffffff")

func _ready() -> void:
	_build_all_textures()

func get_tex(key: String) -> Texture2D:
	if not textures.has(key):
		_build_all_textures()
	return textures.get(key)

func _build_all_textures() -> void:
	if not textures.is_empty():
		return
	_build_player_frames()
	_build_orb_frames()
	_build_hearts()
	_build_particles_and_glow()
	_build_hazards_and_enemies()
	_build_touch_buttons()

func _make_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(COL_CLEAR)
	return img

func _to_tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)

func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for py in range(y, y + h):
		for px_i in range(x, x + w):
			_px(img, px_i, py, c)

func _line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	var x := x0
	var y := y0
	while true:
		_px(img, x, y, c)
		if x == x1 and y == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x += sx
		if e2 <= dx:
			err += dx
			y += sy

func _draw_runner_frame(
	lean: int,
	bob: int,
	leg_a_x: int, leg_a_y: int,
	leg_b_x: int, leg_b_y: int,
	arm_f_x: int, arm_f_y: int,
	arm_b_x: int, arm_b_y: int,
	scarf_wave: int,
	dash_glow: bool = false
) -> ImageTexture:
	var img := _make_img(24, 24)
	var hx := 11 + lean
	var hy := 4 + bob

	# Flowing neon cyan scarf behind head
	_line(img, hx - 2, hy + 4, hx - 6, hy + 3 + scarf_wave, COL_CYAN)
	_line(img, hx - 6, hy + 3 + scarf_wave, hx - 10, hy + 4 - scarf_wave, COL_CYAN_BRIGHT)
	_line(img, hx - 3, hy + 5, hx - 7, hy + 5 + scarf_wave, COL_PINK)

	# Back arm
	_line(img, hx - 1, hy + 6, hx + arm_b_x, hy + 6 + arm_b_y, COL_SUIT_DARK)
	_px(img, hx + arm_b_x, hy + 6 + arm_b_y, COL_CYAN)

	# Back leg
	var hip_x := 10 + (lean / 2)
	var hip_y := 13 + bob
	_line(img, hip_x, hip_y, hip_x + leg_b_x, hip_y + leg_b_y, COL_SUIT_DARK)
	_line(img, hip_x + 1, hip_y, hip_x + leg_b_x + 1, hip_y + leg_b_y, COL_SUIT_MID)
	_rect(img, hip_x + leg_b_x, hip_y + leg_b_y, 3, 2, COL_PINK)

	# Torso (leaning cyber jacket)
	_rect(img, hip_x - 1, hy + 5, 5, 8, COL_SUIT_MID)
	_rect(img, hip_x, hy + 6, 3, 6, COL_SUIT_DARK)
	# Neon chest trim
	_line(img, hip_x + 2, hy + 6, hip_x + 3, hy + 11, COL_CYAN)
	_px(img, hip_x + 1, hy + 9, COL_PINK)

	# Front leg
	_line(img, hip_x + 1, hip_y, hip_x + leg_a_x, hip_y + leg_a_y, COL_SUIT_LIGHT)
	_line(img, hip_x + 2, hip_y, hip_x + leg_a_x + 1, hip_y + leg_a_y, COL_SUIT_MID)
	_rect(img, hip_x + leg_a_x, hip_y + leg_a_y, 3, 2, COL_CYAN)

	# Front arm
	_line(img, hx, hy + 6, hx + arm_f_x, hy + 6 + arm_f_y, COL_SUIT_LIGHT)
	_px(img, hx + arm_f_x, hy + 6 + arm_f_y, COL_CYAN_BRIGHT)

	# Head & cyber helmet + glowing visor
	_rect(img, hx - 2, hy, 6, 5, COL_SUIT_DARK)
	_rect(img, hx - 1, hy - 1, 4, 2, COL_SUIT_LIGHT)
	# Visor (iconic glowing cyan/pink cyber visor)
	_rect(img, hx + 1, hy + 1, 4, 2, COL_CYAN)
	_rect(img, hx + 2, hy + 1, 2, 1, COL_WHITE)
	_px(img, hx, hy + 2, COL_PINK)

	if dash_glow:
		for i in range(4):
			_line(img, 0, 5 + i * 4, 8, 5 + i * 4, COL_CYAN if i % 2 == 0 else COL_PINK)

	return _to_tex(img)

func _build_player_frames() -> void:
	textures["player_idle"] = _draw_runner_frame(0, 0, 2, 8, -2, 8, 3, 3, -3, 3, 0)
	textures["player_run_0"] = _draw_runner_frame(2, 0, 5, 7, -5, 6, 4, 1, -4, 2, 1)
	textures["player_run_1"] = _draw_runner_frame(2, -1, 3, 8, -3, 7, 2, 3, -2, 2, 0)
	textures["player_run_2"] = _draw_runner_frame(2, 0, -2, 8, 2, 7, -3, 2, 3, 1, -1)
	textures["player_run_3"] = _draw_runner_frame(2, 0, -5, 6, 5, 7, -4, 2, 4, 1, 0)
	textures["player_run_4"] = _draw_runner_frame(2, -1, -3, 7, 3, 8, -2, 2, 2, 3, 1)
	textures["player_run_5"] = _draw_runner_frame(2, 0, 2, 7, -2, 8, 3, 1, -3, 2, -1)
	textures["player_jump"] = _draw_runner_frame(1, -1, 4, 5, -3, 7, 4, -2, -4, 1, 1)
	textures["player_fall"] = _draw_runner_frame(0, 0, 2, 7, -3, 6, 4, -1, -4, -1, -1)
	textures["player_dash"] = _draw_runner_frame(4, 1, -6, 4, -4, 6, 5, 0, -5, 1, 0, true)

func _build_orb_frames() -> void:
	for f in range(4):
		var img := _make_img(16, 16)
		var cx := 8
		var cy := 8
		var pulse := 0 if f % 2 == 0 else 1
		for y in range(16):
			for x in range(16):
				var d := absi(x - cx) + absi(y - cy)
				if d == 6 + pulse:
					_px(img, x, y, Color(0.0, 0.96, 1.0, 0.45))
				elif d == 5:
					_px(img, x, y, COL_CYAN)
				elif d == 4:
					_px(img, x, y, COL_PINK if (x + y + f) % 2 == 0 else COL_CYAN_BRIGHT)
				elif d <= 2:
					_px(img, x, y, COL_WHITE if f != 2 else COL_CYAN_BRIGHT)
				elif d == 3:
					_px(img, x, y, COL_PINK_BRIGHT)
		# Corner sparkles
		if f == 0 or f == 2:
			_px(img, 2, 2, COL_CYAN_BRIGHT)
			_px(img, 13, 13, COL_PINK_BRIGHT)
		else:
			_px(img, 13, 2, COL_CYAN_BRIGHT)
			_px(img, 2, 13, COL_PINK_BRIGHT)
		textures["orb_%d" % f] = _to_tex(img)

func _build_hearts() -> void:
	var shape := [
		"..XXX..XXX..",
		".XXXXX.XXXX.",
		"XXXXXXXXXXXX",
		"XXXXXXXXXXXX",
		"XXXXXXXXXXXX",
		".XXXXXXXXXX.",
		"..XXXXXXXX..",
		"...XXXXXX...",
		"....XXXX....",
		".....XX.....",
	]
	for filled in [true, false]:
		var img := _make_img(12, 10)
		for y in range(shape.size()):
			var row: String = shape[y]
			for x in range(row.length()):
				if row[x] == "X":
					if filled:
						var c := COL_PINK
						if y <= 2 and (x == 2 or x == 3 or x == 8):
							c = COL_PINK_BRIGHT
						elif y >= 7:
							c = Color("b0175c")
						_px(img, x, y, c)
					else:
						var is_edge := (y == 0 or y == shape.size() - 1 or x == 0 or x == row.length() - 1)
						if not is_edge:
							if shape[y - 1][x] == "." or shape[y + 1][x] == "." or row[x - 1] == "." or row[x + 1] == ".":
								is_edge = true
						_px(img, x, y, Color("4a3b6e") if is_edge else Color(0.12, 0.08, 0.24, 0.65))
		textures["heart_full" if filled else "heart_empty"] = _to_tex(img)

func _build_particles_and_glow() -> void:
	# 4x4 crisp pixel spark
	var p := _make_img(4, 4)
	_rect(p, 1, 0, 2, 4, COL_WHITE)
	_rect(p, 0, 1, 4, 2, COL_WHITE)
	textures["spark"] = _to_tex(p)

	# 32x32 soft radial glow
	var g := _make_img(32, 32)
	for y in range(32):
		for x in range(32):
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * a
			_px(g, x, y, Color(1.0, 1.0, 1.0, a))
	textures["glow"] = _to_tex(g)

	# 2x2 square pixel
	var sq := _make_img(3, 3)
	_rect(sq, 0, 0, 3, 3, COL_WHITE)
	textures["pixel"] = _to_tex(sq)

func _build_hazards_and_enemies() -> void:
	# Laser spikes (16x14)
	var sp := _make_img(16, 14)
	for s in range(2):
		var bx := s * 8
		for h in range(12):
			var half_w := maxi(0, (11 - h) / 3)
			var cx := bx + 4
			for dx in range(-half_w, half_w + 1):
				var col := COL_PINK
				if h >= 8:
					col = COL_WHITE
				elif h >= 5:
					col = COL_ORANGE
				elif absi(dx) == half_w:
					col = Color("8c144a")
				_px(sp, cx + dx, 12 - h, col)
	_rect(sp, 0, 12, 16, 2, COL_SUIT_DARK)
	_rect(sp, 1, 12, 14, 1, COL_PINK)
	textures["spike"] = _to_tex(sp)

	# Patrol cyber drone (20x16, 2 frames)
	for f in range(2):
		var dr := _make_img(20, 16)
		# Top antenna / wings
		_rect(dr, 2, 4 + f, 16, 7, COL_SUIT_DARK)
		_rect(dr, 4, 3 + f, 12, 9, COL_SUIT_MID)
		_rect(dr, 1, 5 + f, 3, 4, COL_CYAN)
		_rect(dr, 16, 5 + f, 3, 4, COL_CYAN)
		# Glowing magenta scanner eye
		var eye_x := 8 + (f * 2 - 1)
		_rect(dr, 6, 6 + f, 8, 3, COL_OUTLINE)
		_rect(dr, eye_x, 6 + f, 3, 3, COL_PINK)
		_px(dr, eye_x + 1, 7 + f, COL_WHITE)
		# Thruster flame
		_rect(dr, 8, 12 + f, 4, 2, COL_ORANGE if f == 0 else COL_GOLD)
		textures["drone_%d" % f] = _to_tex(dr)

func _build_touch_buttons() -> void:
	textures["btn_left"] = _make_circle_btn("left", COL_CYAN)
	textures["btn_right"] = _make_circle_btn("right", COL_CYAN)
	textures["btn_jump"] = _make_circle_btn("jump", COL_CYAN)
	textures["btn_dash"] = _make_circle_btn("dash", COL_PINK)
	textures["btn_pause"] = _make_circle_btn("pause", COL_GOLD, 28)

func _make_circle_btn(kind: String, accent: Color, size: int = 56) -> ImageTexture:
	var img := _make_img(size, size)
	var half := float(size) * 0.5
	var r := half - 2.0
	for y in range(size):
		for x in range(size):
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length()
			if d <= r:
				if d >= r - 2.2:
					_px(img, x, y, Color(accent.r, accent.g, accent.b, 0.85))
				else:
					_px(img, x, y, Color(0.08, 0.06, 0.18, 0.42))

	var c := int(half)
	var col := Color(accent.r, accent.g, accent.b, 0.95)
	if kind == "left":
		for t in range(-2, 3):
			_line(img, c + 6, c - 10 + t, c - 8, c + t, col)
			_line(img, c - 8, c + t, c + 6, c + 10 + t, col)
	elif kind == "right":
		for t in range(-2, 3):
			_line(img, c - 6, c - 10 + t, c + 8, c + t, col)
			_line(img, c + 8, c + t, c - 6, c + 10 + t, col)
	elif kind == "jump":
		for t in range(-2, 3):
			_line(img, c - 10 + t, c + 5, c + t, c - 9, col)
			_line(img, c + t, c - 9, c + 10 + t, c + 5, col)
	elif kind == "dash":
		for offset in [-5, 4]:
			for t in range(-1, 2):
				_line(img, c - 6 + offset, c - 8 + t, c + 4 + offset, c + t, col)
				_line(img, c + 4 + offset, c + t, c - 6 + offset, c + 8 + t, col)
	elif kind == "pause":
		_rect(img, c - 5, c - 6, 3, 12, col)
		_rect(img, c + 2, c - 6, 3, 12, col)
	return _to_tex(img)
