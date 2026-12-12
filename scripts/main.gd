extends Node2D

const ParallaxBgScript = preload("res://scripts/parallax_bg.gd")
const FxOverlayScript = preload("res://scripts/fx_overlay.gd")
const HudScript = preload("res://scripts/hud.gd")

var parallax_bg: Node2D
var fx_overlay: Node2D
var hud: CanvasLayer
var world_container: Node2D
var player: Player

var _in_title: bool = true
var _title_scroll_x: float = 0.0

func _ready() -> void:
	# 1. Background Parallax CanvasLayer (-10)
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	parallax_bg = ParallaxBgScript.new()
	bg_layer.add_child(parallax_bg)

	# 2. World Container (Playable neon platforms, boost pads, orbs, drones, hazards)
	world_container = Node2D.new()
	add_child(world_container)

	# 3. Player
	player = Player.new()
	player.visible = false
	player.lock_controls(true)
	player.died.connect(_on_player_died)
	player.speed_updated.connect(_on_player_speed_updated)
	player.flash_requested.connect(_on_flash_requested)
	add_child(player)

	# 4. Foreground FX Overlay CanvasLayer (2)
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 2
	add_child(fx_layer)
	fx_overlay = FxOverlayScript.new()
	fx_layer.add_child(fx_overlay)

	# 5. HUD & Touch Controls CanvasLayer (10)
	hud = HudScript.new()
	hud.start_level_requested.connect(_start_level)
	hud.restart_requested.connect(_restart_level)
	hud.next_level_requested.connect(_next_level)
	hud.main_menu_requested.connect(_return_to_title)
	hud.pause_toggled.connect(_toggle_pause)
	add_child(hud)

func _unhandled_input(event: InputEvent) -> void:
	if not _in_title and event.is_action_pressed("pause"):
		_toggle_pause()

func _process(delta: float) -> void:
	if _in_title:
		_title_scroll_x += 120.0 * delta
		parallax_bg.camera_pos = Vector2(_title_scroll_x, 0.0)
		fx_overlay.camera_pos = Vector2(_title_scroll_x, 0.0)
		fx_overlay.speed_intensity = 0.25
	else:
		var cam_center := player.camera.get_screen_center_position()
		parallax_bg.camera_pos = cam_center
		fx_overlay.camera_pos = cam_center

func _start_level(level_idx: int) -> void:
	get_tree().paused = false
	_in_title = false
	GameState.start_level(level_idx)
	parallax_bg.set_level_theme(level_idx)
	var start_pos := LevelBuilder.build_level(world_container, level_idx, player, _on_level_finished)
	player.visible = true
	player.reset_to_start(start_pos)
	player.camera.make_current()
	hud.show_gameplay()
	fx_overlay.trigger_flash(Color("00f5ff"), 0.4)

func _restart_level() -> void:
	_start_level(GameState.current_level_index)

func _next_level() -> void:
	var nxt := mini(GameState.current_level_index + 1, GameState.LEVEL_NAMES.size() - 1)
	_start_level(nxt)

func _return_to_title() -> void:
	get_tree().paused = false
	_in_title = true
	GameState.is_running_level = false
	player.visible = false
	player.lock_controls(true)
	for child in world_container.get_children():
		child.queue_free()
	hud.show_title()

func _toggle_pause() -> void:
	if _in_title or not GameState.is_running_level:
		return
	var next_paused := not get_tree().paused
	get_tree().paused = next_paused
	hud.show_pause(next_paused)

func _on_player_speed_updated(speed_ratio: float, _tier_name: String, _tier_color: Color) -> void:
	fx_overlay.speed_intensity = clampf((speed_ratio - 0.52) / 0.48, 0.0, 1.0)

func _on_flash_requested(col: Color, strength: float) -> void:
	fx_overlay.trigger_flash(col, strength)

func _on_level_finished() -> void:
	player.lock_controls(true)
	var summary := GameState.finish_level()
	fx_overlay.trigger_flash(Color("39ff14"), 0.55)
	hud.show_level_clear(summary)

func _on_player_died() -> void:
	GameState.is_running_level = false
	hud.show_game_over()
