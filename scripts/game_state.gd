extends Node

signal score_changed(new_score: int, combo: int)
signal health_changed(current: int, max_hp: int)
signal speed_tier_changed(tier_name: String, tier_color: Color, speed_ratio: float)
signal level_changed(level_index: int, level_name: String)

const SAVE_PATH := "user://neon_canyon_save.json"

const LEVEL_NAMES: Array[String] = [
	"LEVEL 1: SUNSET OVERPASS",
	"LEVEL 2: ZURBO DISTRICT",
	"LEVEL 3: SKYWAY EXPRESS",
	"LEVEL 4: NEON CANYON",
]

var current_level_index: int = 0
var score: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var level_time: float = 0.0
var is_running_level: bool = false
var max_health: int = 4
var health: int = 4
var orbs_collected: int = 0
var orbs_total: int = 0
var music_enabled: bool = true

var best_scores: Array[int] = [0, 0, 0, 0]
var best_times: Array[float] = [0.0, 0.0, 0.0, 0.0]

func _ready() -> void:
	_load_save()

func _process(delta: float) -> void:
	if is_running_level and not get_tree().paused:
		level_time += delta
		if combo > 0:
			combo_timer -= delta
			if combo_timer <= 0.0:
				combo = 0
				score_changed.emit(score, combo)

func start_level(idx: int) -> void:
	current_level_index = clampi(idx, 0, LEVEL_NAMES.size() - 1)
	score = 0
	combo = 0
	combo_timer = 0.0
	level_time = 0.0
	health = max_health
	orbs_collected = 0
	orbs_total = 0
	is_running_level = true
	level_changed.emit(current_level_index, LEVEL_NAMES[current_level_index])
	score_changed.emit(score, combo)
	health_changed.emit(health, max_health)

func add_score(base_points: int, bump_combo: bool = true) -> int:
	if bump_combo:
		combo = mini(combo + 1, 15)
		combo_timer = 2.6
	var mult := 1.0 + float(maxi(combo - 1, 0)) * 0.25
	var gained := int(round(float(base_points) * mult))
	score += gained
	score_changed.emit(score, combo)
	return gained

func set_health(new_hp: int) -> void:
	health = clampi(new_hp, 0, max_health)
	health_changed.emit(health, max_health)

func finish_level() -> Dictionary:
	is_running_level = false
	var time_bonus := maxi(0, int((90.0 - level_time) * 80.0))
	var hp_bonus := health * 500
	score += time_bonus + hp_bonus
	score_changed.emit(score, combo)

	var is_new_best := false
	if score > best_scores[current_level_index]:
		best_scores[current_level_index] = score
		is_new_best = true
	if best_times[current_level_index] <= 0.0 or level_time < best_times[current_level_index]:
		best_times[current_level_index] = level_time
	_save_data()

	var rank := "B"
	var orb_ratio := float(orbs_collected) / float(maxi(orbs_total, 1))
	if orb_ratio >= 0.75 and health >= 3 and level_time < 55.0:
		rank = "S"
	elif orb_ratio >= 0.5 and health >= 2:
		rank = "A"
	elif health <= 1:
		rank = "C"

	return {
		"score": score,
		"time": level_time,
		"time_bonus": time_bonus,
		"hp_bonus": hp_bonus,
		"orbs": orbs_collected,
		"orbs_total": orbs_total,
		"rank": rank,
		"is_new_best": is_new_best,
	}

func format_score(val: int) -> String:
	var s := "%06d" % val
	if s.length() > 3:
		return s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)
	return s

func format_time(sec: float) -> String:
	var mins := int(sec) / 60
	var rem := int(sec) % 60
	var cs := int((sec - floor(sec)) * 100.0)
	return "%02d:%02d.%02d" % [mins, rem, cs]

func _save_data() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"best_scores": best_scores,
		"best_times": best_times,
		"music_enabled": music_enabled,
	}))

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	if parsed.has("best_scores") and parsed["best_scores"] is Array:
		for i in mini(best_scores.size(), parsed["best_scores"].size()):
			best_scores[i] = int(parsed["best_scores"][i])
	if parsed.has("best_times") and parsed["best_times"] is Array:
		for i in mini(best_times.size(), parsed["best_times"].size()):
			best_times[i] = float(parsed["best_times"][i])
	if parsed.has("music_enabled"):
		music_enabled = bool(parsed["music_enabled"])
