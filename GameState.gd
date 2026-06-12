extends Node

const SAVE_PATH := "user://ashen_depths_save.json"
const START_POS := Vector2(238, 472)

var player := {
	"hp": 36, "max_hp": 36, "atk": 10, "def": 3,
	"level": 1, "exp": 0, "mana": 10, "max_mana": 10
}
var player_pos := START_POS
var world_flags := {
	"saved_once": false,
	"treant_state": "alive",
	"treant_met": false,
	"treant_talked": false,
	"treant_arm_disabled": false
}

func reset_after_defeat() -> void:
	player["hp"] = player["max_hp"]
	player["mana"] = player["max_mana"]
	player_pos = START_POS

func save_game() -> bool:
	world_flags["saved_once"] = true
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({
		"player": player,
		"player_pos": [player_pos.x, player_pos.y],
		"world_flags": world_flags
	}))
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	player.merge(data.get("player", {}), true)
	world_flags.merge(data.get("world_flags", {}), true)
	var saved_pos = data.get("player_pos", [START_POS.x, START_POS.y])
	player_pos = Vector2(saved_pos[0], saved_pos[1])
	return true
