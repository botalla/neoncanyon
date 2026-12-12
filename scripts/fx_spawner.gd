class_name FxSpawner
extends Node

# Static helpers for spawning one-shot particle bursts, rings, afterimages, and floating score popups.

static func spawn_burst(parent: Node, pos: Vector2, color: Color, count: int = 16, speed_min: float = 45.0, speed_max: float = 160.0, gravity_y: float = 280.0, lifetime: float = 0.45) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = lifetime
	p.texture = ArtFactory.get_tex("spark")
	p.spread = 180.0
	p.direction = Vector2(0, -1)
	p.initial_velocity_min = speed_min
	p.initial_velocity_max = speed_max
	p.gravity = Vector2(0, gravity_y)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var grad := Gradient.new()
	grad.set_color(0, Color.WHITE)
	grad.add_point(0.25, color)
	grad.set_color(grad.get_point_count() - 1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = grad
	parent.add_child(p)
	p.finished.connect(p.queue_free)

static func spawn_ring(parent: Node, pos: Vector2, color: Color, start_scale: float = 0.3, end_scale: float = 2.0, duration: float = 0.25) -> void:
	var ring := Sprite2D.new()
	ring.texture = ArtFactory.get_tex("glow")
	ring.position = pos
	ring.modulate = color
	ring.scale = Vector2.ONE * start_scale
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ring.material = mat
	parent.add_child(ring)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector2.ONE * end_scale, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "modulate:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(ring.queue_free)

static func spawn_afterimage(parent: Node, pos: Vector2, tex: Texture2D, flip_h: bool, tint: Color) -> void:
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.flip_h = flip_h
	ghost.position = pos
	ghost.modulate = Color(tint.r, tint.g, tint.b, 0.72)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ghost.material = mat
	parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ghost.queue_free)

static func spawn_popup(parent: Node, pos: Vector2, text: String, color: Color = Color("00f5ff")) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos - Vector2(28, 12)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("0d091c"))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.z_index = 20
	parent.add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 26.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)
