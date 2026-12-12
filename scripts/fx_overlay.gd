extends Node2D

# Foreground reactive FX overlay (Layer 2):
# - Fast parallax neon embers (1.25x scroll)
# - Dynamic TURBO / HYPER speed lines around screen edges
# - Reactive boost flash & damage flash vignette

var camera_pos: Vector2 = Vector2.ZERO
var speed_intensity: float = 0.0 # 0.0 -> 1.0 as speed approaches TURBO/HYPER
var _flash_color: Color = Color(0, 0, 0, 0)
var _flash_alpha: float = 0.0
var _time: float = 0.0
var _embers: Array[Dictionary] = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	for i in range(28):
		_embers.append({
			"x": rng.randf_range(0.0, 900.0),
			"y": rng.randf_range(0.0, 420.0),
			"size": rng.randf_range(1.5, 3.2),
			"col": Color("00f5ff") if i % 3 == 0 else (Color("ff2a85") if i % 3 == 1 else Color("ffd166")),
			"drift": rng.randf_range(14.0, 36.0),
		})

func trigger_flash(col: Color, strength: float = 0.45) -> void:
	_flash_color = col
	_flash_alpha = maxf(_flash_alpha, strength)

func _process(delta: float) -> void:
	_time += delta
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.4)
	queue_redraw()

func _draw() -> void:
	var vp := get_viewport_rect().size
	var w := vp.x
	var h := vp.y

	# 1. Foreground 1.25x parallax floating neon embers
	for e in _embers:
		var ex := fposmod(float(e["x"]) - camera_pos.x * 1.25 - _time * float(e["drift"]), w + 60.0) - 30.0
		var ey := fposmod(float(e["y"]) - camera_pos.y * 0.25 + sin(_time * 2.0 + float(e["x"])) * 8.0, h)
		var col: Color = e["col"]
		var s: float = e["size"]
		draw_rect(Rect2(ex, ey, s, s), Color(col.r, col.g, col.b, 0.52))

	# 2. Dynamic anime/cyberpunk speed lines when in TURBO / HYPER!
	if speed_intensity > 0.05:
		var line_count := int(lerpf(6.0, 22.0, speed_intensity))
		for i in range(line_count):
			var seed_v: float = float(i) * 37.3 + floorf(_time * 24.0) * 13.7
			var ly := fposmod(seed_v * 19.1, h)
			# Concentrate speed lines near top and bottom thirds so center stays readable
			if ly > h * 0.28 and ly < h * 0.72:
				ly = ly * 0.35 if i % 2 == 0 else h - (h - ly) * 0.35
			var length := lerpf(36.0, 130.0, speed_intensity) * (0.6 + 0.4 * fposmod(seed_v, 1.0))
			var lx := fposmod(seed_v * 83.7 - _time * 1100.0, w + 160.0) - 80.0
			var col := Color("00f5ff") if i % 2 == 0 else Color("ff2a85")
			draw_line(Vector2(lx, ly), Vector2(lx + length, ly), Color(col.r, col.g, col.b, 0.35 * speed_intensity), 1.5)

	# 3. Reactive screen-edge flash (boost / damage / combo)
	if _flash_alpha > 0.01:
		var c := Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha * 0.45)
		draw_rect(Rect2(0, 0, w, 10.0), c)
		draw_rect(Rect2(0, h - 10.0, w, 10.0), c)
		draw_rect(Rect2(0, 0, 10.0, h), c)
		draw_rect(Rect2(w - 10.0, 0, 10.0, h), c)
		draw_rect(Rect2(0, 0, w, h), Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha * 0.14))
