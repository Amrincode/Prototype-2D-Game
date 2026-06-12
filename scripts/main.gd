extends Node2D

const SAVE_PATH := "user://ashen_depths_prototype_save.json"
const SCREEN := Vector2(1152, 648)
const ROOM := Rect2(48, 86, 1056, 500)
const ARENA := Rect2(650, 184, 410, 278)
const PLAYER_SPEED := 220.0
const HEART_SPEED := 245.0

var mode := "explore"
var player_pos := Vector2(182, 458)
var enemy_pos := Vector2(858, 258)
var shrine_pos := Vector2(215, 226)
var exit_pos := Vector2(1040, 515)
var notice := "Find a way out of the Ashen Depths."
var notice_timer := 5.0
var dialog_lines: Array[String] = []
var dialog_hint := ""
var return_mode := "explore"

var player := {
	"hp": 36, "max_hp": 36, "atk": 10, "def": 3, "level": 1, "exp": 0,
	"mana": 10, "max_mana": 10
}
var flags := {
	"knight_state": "alive", "knight_met": false, "knight_talked": false,
	"arm_disabled": false, "saved_once": false
}
var enemy := {}
var menu_index := 0
var target_index := 0
var target_names := ["Helm", "Sword Arm", "Legs", "Cracked Core"]
var target_notes := [
	"High damage, but difficult to land.",
	"Lower damage. Weakens the knight's attacks.",
	"Moderate damage. Slows the next bullet pattern.",
	"Strong magic-sensitive damage."
]
var combat_log: Array[String] = []
var timing_cursor := 0.0
var timing_direction := 1.0
var dodge_time := 0.0
var spawn_time := 0.0
var bullets: Array[Dictionary] = []
var heart_pos := ARENA.get_center()
var heart_invulnerability := 0.0
var defend_active := false
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	queue_redraw()

func _process(delta: float) -> void:
	if notice_timer > 0.0:
		notice_timer -= delta
	match mode:
		"explore":
			_process_explore(delta)
		"attack_timing":
			timing_cursor += timing_direction * delta * 1.55
			if timing_cursor >= 1.0 or timing_cursor <= 0.0:
				timing_cursor = clamp(timing_cursor, 0.0, 1.0)
				timing_direction *= -1.0
		"enemy_turn":
			_process_dodge(delta)
	queue_redraw()

func _process_explore(delta: float) -> void:
	var direction := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	)
	if direction.length() > 0.0:
		player_pos += direction.normalized() * PLAYER_SPEED * delta
	player_pos.x = clamp(player_pos.x, ROOM.position.x + 18.0, ROOM.end.x - 18.0)
	player_pos.y = clamp(player_pos.y, ROOM.position.y + 18.0, ROOM.end.y - 18.0)

func _process_dodge(delta: float) -> void:
	dodge_time -= delta
	spawn_time -= delta
	heart_invulnerability = max(0.0, heart_invulnerability - delta)
	var direction := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	)
	if direction.length() > 0.0:
		heart_pos += direction.normalized() * HEART_SPEED * delta
	heart_pos.x = clamp(heart_pos.x, ARENA.position.x + 11.0, ARENA.end.x - 11.0)
	heart_pos.y = clamp(heart_pos.y, ARENA.position.y + 11.0, ARENA.end.y - 11.0)
	if spawn_time <= 0.0:
		_spawn_pattern()
		spawn_time = 0.52 if not flags["arm_disabled"] else 0.68
	for bullet in bullets:
		bullet["pos"] += bullet["vel"] * delta
		if heart_invulnerability <= 0.0 and bullet["pos"].distance_to(heart_pos) < 13.0:
			var damage: int = max(1, int(enemy["atk"]) - int(player["def"]))
			if defend_active:
				damage = max(1, int(ceil(damage * 0.45)))
			player["hp"] = max(0, player["hp"] - damage)
			heart_invulnerability = 0.72
			_log("A shard hits you for %d damage." % damage)
	bullets = bullets.filter(func(bullet: Dictionary) -> bool:
		return ARENA.grow(34.0).has_point(bullet["pos"])
	)
	if player["hp"] <= 0:
		_finish_battle("defeat")
	elif dodge_time <= 0.0:
		bullets.clear()
		defend_active = false
		mode = "battle_menu"
		_log("Your turn. Choose carefully.")

func _spawn_pattern() -> void:
	var speed := 190.0 if not flags["arm_disabled"] else 145.0
	var phase := fmod(4.6 - dodge_time, 1.8)
	if phase < 0.9:
		var y := rng.randf_range(ARENA.position.y + 18.0, ARENA.end.y - 18.0)
		bullets.append({"pos": Vector2(ARENA.position.x - 16.0, y), "vel": Vector2(speed, rng.randf_range(-18.0, 18.0))})
		bullets.append({"pos": Vector2(ARENA.end.x + 16.0, ARENA.end.y - (y - ARENA.position.y)), "vel": Vector2(-speed, rng.randf_range(-18.0, 18.0))})
	else:
		var x := rng.randf_range(ARENA.position.x + 18.0, ARENA.end.x - 18.0)
		bullets.append({"pos": Vector2(x, ARENA.position.y - 16.0), "vel": Vector2(rng.randf_range(-24.0, 24.0), speed)})
		bullets.append({"pos": Vector2(ARENA.end.x - (x - ARENA.position.x), ARENA.end.y + 16.0), "vel": Vector2(rng.randf_range(-24.0, 24.0), -speed)})

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match mode:
		"explore":
			if event.keycode == KEY_E or event.keycode == KEY_ENTER:
				_interact()
			elif event.keycode == KEY_R:
				_load_game()
		"dialog":
			if event.keycode == KEY_ENTER or event.keycode == KEY_E or event.keycode == KEY_ESCAPE:
				mode = return_mode
			elif event.keycode == KEY_F and flags["knight_state"] == "alive":
				_start_battle()
		"battle_menu":
			if event.keycode == KEY_LEFT or event.keycode == KEY_A:
				menu_index = wrapi(menu_index - 1, 0, 6)
			elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
				menu_index = wrapi(menu_index + 1, 0, 6)
			elif event.keycode == KEY_ENTER or event.keycode == KEY_E:
				_choose_battle_action()
		"target_select":
			if event.keycode == KEY_UP or event.keycode == KEY_W:
				target_index = wrapi(target_index - 1, 0, target_names.size())
			elif event.keycode == KEY_DOWN or event.keycode == KEY_S:
				target_index = wrapi(target_index + 1, 0, target_names.size())
			elif event.keycode == KEY_ENTER or event.keycode == KEY_E:
				timing_cursor = 0.0
				timing_direction = 1.0
				mode = "attack_timing"
			elif event.keycode == KEY_ESCAPE:
				mode = "battle_menu"
		"attack_timing":
			if event.keycode == KEY_ENTER or event.keycode == KEY_E or event.keycode == KEY_SPACE:
				_resolve_strike()
		"result":
			if event.keycode == KEY_ENTER or event.keycode == KEY_E:
				mode = "explore"

func _interact() -> void:
	if player_pos.distance_to(shrine_pos) < 76.0:
		_save_game()
	elif player_pos.distance_to(enemy_pos) < 94.0 and flags["knight_state"] != "dead":
		flags["knight_met"] = true
		if flags["knight_state"] == "spared":
			_show_dialog([
				"The knight lowers its chipped blade.",
				"\"You chose restraint when violence was simpler.\"",
				"\"The eastern seal is open. Go, before the dark notices.\""
			], "Press Enter to continue.")
		elif flags["knight_talked"]:
			_show_dialog([
				"The hollow knight studies your stance.",
				"\"Still here? Break my sword-arm, and I may believe you seek passage rather than blood.\""
			], "Press F to challenge the knight, or Enter to step back.")
		else:
			_show_dialog([
				"An undead knight blocks the eastern seal.",
				"Beneath its cracked helm, a faint ember watches you.",
				"\"Name your purpose, wanderer.\""
			], "Press F to challenge the knight, or Enter to step back.")
	elif player_pos.distance_to(exit_pos) < 74.0:
		if flags["knight_state"] == "alive":
			_notify("The eastern seal is held shut by the knight's oath.")
		else:
			var route := "Merciful" if flags["knight_state"] == "spared" else "Violent"
			_show_dialog([
				"PROTOTYPE COMPLETE",
				"The eastern passage opens into deeper darkness.",
				"Route recorded: %s." % route,
				"This small slice proves exploration, reactive dialogue, combat, anatomy targeting, mercy, and persistence."
			], "Press Enter to return to the test room.")
	else:
		_notify("Nothing answers.")

func _start_battle() -> void:
	enemy = {"hp": 56, "max_hp": 56, "atk": 7, "name": "Hollow Oathkeeper"}
	combat_log.clear()
	_log("The Hollow Oathkeeper raises its chipped blade.")
	_log("Talk may reveal a nonviolent path.")
	menu_index = 0
	mode = "battle_menu"

func _choose_battle_action() -> void:
	match menu_index:
		0:
			mode = "target_select"
		1:
			if player["mana"] < 4:
				_log("Not enough mana for Arc Bolt.")
				return
			player["mana"] -= 4
			var damage := 15
			enemy["hp"] = max(0, enemy["hp"] - damage)
			_log("Arc Bolt pierces the cracked core for %d damage." % damage)
			_after_player_action()
		2:
			flags["knight_talked"] = true
			if flags["arm_disabled"]:
				_log("\"You disarmed me, yet stayed your hand... I yield.\"")
			else:
				_log("\"Break the arm that bears my oath. Then ask for mercy.\"")
			_after_player_action()
		3:
			var before: int = player["hp"]
			player["hp"] = min(player["max_hp"], player["hp"] + 12)
			_log("You drink a bitter tonic and recover %d HP." % (player["hp"] - before))
			_after_player_action()
		4:
			if _spare_ready():
				_finish_battle("spared")
			else:
				_log("The knight refuses. Learn what binds it first.")
		5:
			defend_active = true
			player["mana"] = min(player["max_mana"], player["mana"] + 2)
			_log("You brace yourself and recover 2 mana.")
			_after_player_action()

func _resolve_strike() -> void:
	var precision: float = 1.0 - abs(timing_cursor - 0.5) * 2.0
	var timing_multiplier: float = lerp(0.65, 1.55, precision)
	var anatomy_multiplier: float = [1.45, 0.72, 0.92, 1.22][target_index]
	var damage: int = max(1, int(round(player["atk"] * anatomy_multiplier * timing_multiplier)))
	enemy["hp"] = max(0, enemy["hp"] - damage)
	if target_index == 1 and not flags["arm_disabled"]:
		flags["arm_disabled"] = true
		enemy["atk"] = max(4, enemy["atk"] - 2)
		_log("The sword-arm cracks. Enemy attacks are weaker and slower.")
	_log("Your strike hits the %s for %d damage." % [target_names[target_index].to_lower(), damage])
	_after_player_action()

func _after_player_action() -> void:
	if enemy["hp"] <= 0:
		_finish_battle("killed")
		return
	dodge_time = 4.6
	spawn_time = 0.0
	bullets.clear()
	heart_pos = ARENA.get_center()
	mode = "enemy_turn"
	_log("Dodge the oath-shards!")

func _spare_ready() -> bool:
	return flags["knight_talked"] and flags["arm_disabled"]

func _finish_battle(outcome: String) -> void:
	bullets.clear()
	if outcome == "defeat":
		player["hp"] = player["max_hp"]
		player["mana"] = player["max_mana"]
		player_pos = Vector2(182, 458)
		_show_result("DEFEAT", "The depths reject your carelessness.\nYou awaken near the cold shrine.")
	elif outcome == "spared":
		flags["knight_state"] = "spared"
		player["exp"] += 4
		_show_result("MERCY", "The knight kneels and the eastern seal exhales.\nGained 4 Insight EXP.")
	else:
		flags["knight_state"] = "dead"
		player["exp"] += 12
		_show_result("VICTORY", "The oathkeeper collapses into ash.\nGained 12 EXP. The room feels colder.")

func _show_result(title: String, body: String) -> void:
	dialog_lines = [title, body]
	mode = "result"

func _show_dialog(lines: Array[String], hint: String) -> void:
	dialog_lines = lines
	dialog_hint = hint
	return_mode = "explore"
	mode = "dialog"

func _save_game() -> void:
	flags["saved_once"] = true
	var data := {"player": player, "flags": flags, "player_pos": [player_pos.x, player_pos.y]}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
	_notify("The cold shrine remembers you. Progress saved.")

func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_notify("No shrine memory exists yet.")
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		_notify("The shrine memory is unreadable.")
		return
	player.merge(data.get("player", {}), true)
	flags.merge(data.get("flags", {}), true)
	var saved_pos = data.get("player_pos", [182.0, 458.0])
	player_pos = Vector2(saved_pos[0], saved_pos[1])
	_notify("The shrine restores an earlier memory.")

func _notify(text: String) -> void:
	notice = text
	notice_timer = 3.4

func _log(text: String) -> void:
	combat_log.push_front(text)
	if combat_log.size() > 4:
		combat_log.pop_back()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color("#090b10"))
	_draw_header()
	if mode == "explore" or mode == "dialog" or mode == "result":
		_draw_room()
	else:
		_draw_battle()
	if mode == "dialog":
		_draw_dialog()
	elif mode == "result":
		_draw_result()

func _draw_header() -> void:
	draw_rect(Rect2(0, 0, 1152, 58), Color("#121722"))
	draw_line(Vector2(0, 58), Vector2(1152, 58), Color("#7a6245"), 2.0)
	_text(Vector2(28, 37), "ASHEN DEPTHS", 24, Color("#dfc596"))
	_text(Vector2(868, 34), "HP %d/%d   MP %d/%d   LV %d   EXP %d" % [player["hp"], player["max_hp"], player["mana"], player["max_mana"], player["level"], player["exp"]], 16, Color("#d8dce8"))

func _draw_room() -> void:
	draw_rect(ROOM, Color("#111722"), true)
	for x in range(70, 1100, 52):
		draw_line(Vector2(x, ROOM.position.y), Vector2(x - 36, ROOM.end.y), Color("#182333"), 1.0)
	for y in range(116, 586, 48):
		draw_line(Vector2(ROOM.position.x, y), Vector2(ROOM.end.x, y), Color("#192535"), 1.0)
	draw_rect(ROOM, Color("#39465a"), false, 3.0)
	draw_rect(Rect2(exit_pos - Vector2(31, 49), Vector2(62, 98)), Color("#18202c"), true)
	draw_rect(Rect2(exit_pos - Vector2(31, 49), Vector2(62, 98)), Color("#7a6245"), false, 3.0)
	_text(exit_pos + Vector2(-43, 72), "EASTERN SEAL", 13, Color("#b9996b"))
	_draw_shrine()
	if flags["knight_state"] != "dead":
		_draw_knight()
	_draw_player()
	_text(Vector2(72, 620), "Move: WASD / Arrows    Interact: E / Enter    Load shrine save: R", 15, Color("#aab4c6"))
	if notice_timer > 0.0:
		draw_rect(Rect2(310, 75, 532, 40), Color("#0b1018e8"), true)
		_text(Vector2(331, 101), notice, 16, Color("#d8dce8"))

func _draw_shrine() -> void:
	draw_circle(shrine_pos, 42.0, Color("#152f39"))
	draw_circle(shrine_pos, 26.0, Color("#245563"))
	draw_circle(shrine_pos, 11.0, Color("#7de0d2"))
	draw_line(shrine_pos + Vector2(0, -53), shrine_pos + Vector2(0, 48), Color("#90f2e1"), 3.0)
	_text(shrine_pos + Vector2(-48, 76), "COLD SHRINE", 14, Color("#7de0d2"))

func _draw_knight() -> void:
	var tint := Color("#9b876f") if flags["knight_state"] == "alive" else Color("#6f8e83")
	draw_circle(enemy_pos + Vector2(0, -34), 24.0, Color("#202733"))
	draw_rect(Rect2(enemy_pos + Vector2(-24, -12), Vector2(48, 72)), tint, true)
	draw_line(enemy_pos + Vector2(20, 0), enemy_pos + Vector2(60, 58), Color("#d4c09a"), 5.0)
	draw_circle(enemy_pos + Vector2(-8, -36), 3.0, Color("#e47754"))
	draw_circle(enemy_pos + Vector2(8, -36), 3.0, Color("#e47754"))
	var label := "HOLLOW KNIGHT" if flags["knight_state"] == "alive" else "OATHKEEPER (SPARED)"
	_text(enemy_pos + Vector2(-80, 92), label, 14, tint)

func _draw_player() -> void:
	draw_circle(player_pos, 16.0, Color("#d7c1a0"))
	draw_circle(player_pos + Vector2(-5, -3), 2.0, Color("#17202c"))
	draw_circle(player_pos + Vector2(5, -3), 2.0, Color("#17202c"))
	draw_line(player_pos + Vector2(-13, 16), player_pos + Vector2(-18, 30), Color("#d7c1a0"), 4.0)
	draw_line(player_pos + Vector2(13, 16), player_pos + Vector2(18, 30), Color("#d7c1a0"), 4.0)

func _draw_battle() -> void:
	_text(Vector2(56, 111), "ENCOUNTER", 16, Color("#b9996b"))
	_text(Vector2(56, 150), enemy["name"], 29, Color("#e2cba2"))
	_text(Vector2(56, 181), "HP  %d / %d" % [enemy["hp"], enemy["max_hp"]], 17, Color("#d6dae4"))
	draw_rect(Rect2(56, 196, 414, 14), Color("#2b313d"), true)
	draw_rect(Rect2(56, 196, 414.0 * float(enemy["hp"]) / float(enemy["max_hp"]), 14), Color("#a75c50"), true)
	_draw_battle_knight()
	draw_rect(ARENA, Color("#0d1119"), true)
	draw_rect(ARENA, Color("#8791a5"), false, 3.0)
	if mode == "enemy_turn":
		for bullet in bullets:
			draw_circle(bullet["pos"], 7.0, Color("#db745d"))
			draw_circle(bullet["pos"], 3.0, Color("#f0c28e"))
		var heart_color := Color("#ffffff") if heart_invulnerability > 0.0 else Color("#e25264")
		draw_circle(heart_pos, 9.0, heart_color)
		_text(Vector2(650, 496), "DODGE  %.1f" % dodge_time, 18, Color("#e8b08a"))
	else:
		_text(Vector2(687, 316), "Your resolve steadies.", 20, Color("#6d7b91"))
	_draw_log()
	_draw_battle_controls()

func _draw_battle_knight() -> void:
	var center := Vector2(265, 316)
	draw_circle(center + Vector2(0, -80), 43.0, Color("#323846"))
	draw_rect(Rect2(center + Vector2(-56, -36), Vector2(112, 155)), Color("#766b64"), true)
	draw_line(center + Vector2(42, -10), center + Vector2(118, 106), Color("#dac39e"), 10.0)
	draw_circle(center + Vector2(-16, -83), 5.0, Color("#e46f55"))
	draw_circle(center + Vector2(16, -83), 5.0, Color("#e46f55"))
	if flags["arm_disabled"]:
		draw_line(center + Vector2(39, -2), center + Vector2(75, 57), Color("#d65f55"), 4.0)
		_text(Vector2(178, 477), "SWORD ARM: BROKEN", 16, Color("#da7568"))

func _draw_log() -> void:
	draw_rect(Rect2(54, 500, 1008, 72), Color("#111722"), true)
	draw_rect(Rect2(54, 500, 1008, 72), Color("#39465a"), false, 2.0)
	for i in range(combat_log.size()):
		_text(Vector2(70, 525 + i * 16), combat_log[i], 14, Color("#c8d0dd") if i > 0 else Color("#f0d4a3"))

func _draw_battle_controls() -> void:
	if mode == "battle_menu":
		var actions := ["STRIKE", "ARC BOLT", "TALK", "TONIC", "SPARE", "DEFEND"]
		for i in range(actions.size()):
			var rect := Rect2(56 + i * 176, 594, 158, 38)
			draw_rect(rect, Color("#263142") if i == menu_index else Color("#151d29"), true)
			draw_rect(rect, Color("#d1ae78") if i == menu_index else Color("#45536a"), false, 2.0)
			_text(rect.position + Vector2(18, 25), actions[i], 15, Color("#f4d69e") if i == menu_index else Color("#bec7d5"))
	elif mode == "target_select":
		draw_rect(Rect2(632, 138, 446, 366), Color("#111722ee"), true)
		_text(Vector2(658, 173), "CHOOSE ANATOMY TARGET", 19, Color("#e2cba2"))
		for i in range(target_names.size()):
			var color := Color("#f1d299") if i == target_index else Color("#b9c2ce")
			_text(Vector2(672, 216 + i * 48), ("> " if i == target_index else "  ") + target_names[i], 18, color)
		_text(Vector2(658, 430), target_notes[target_index], 15, Color("#9faabc"))
		_text(Vector2(658, 470), "Enter: commit    Esc: back", 14, Color("#718097"))
	elif mode == "attack_timing":
		_text(Vector2(650, 151), "STRIKE: stop the marker near the center", 17, Color("#e2cba2"))
		draw_rect(Rect2(680, 300, 350, 24), Color("#202735"), true)
		draw_rect(Rect2(840, 296, 30, 32), Color("#6e9d78"), true)
		draw_line(Vector2(680 + timing_cursor * 350.0, 286), Vector2(680 + timing_cursor * 350.0, 338), Color("#f6c77d"), 4.0)
		_text(Vector2(758, 371), "Press Enter / Space", 17, Color("#d7dce5"))

func _draw_dialog() -> void:
	draw_rect(Rect2(116, 392, 920, 190), Color("#0b1018f4"), true)
	draw_rect(Rect2(116, 392, 920, 190), Color("#b9996b"), false, 3.0)
	for i in range(dialog_lines.size()):
		_text(Vector2(145, 434 + i * 31), dialog_lines[i], 19 if i == 0 else 17, Color("#f0d4a3") if i == 0 else Color("#d5dce7"))
	_text(Vector2(145, 561), dialog_hint, 14, Color("#8fa0b8"))

func _draw_result() -> void:
	draw_rect(Rect2(238, 202, 676, 220), Color("#0b1018f7"), true)
	draw_rect(Rect2(238, 202, 676, 220), Color("#b9996b"), false, 3.0)
	_text(Vector2(286, 260), dialog_lines[0], 34, Color("#efcc92"))
	var body_parts := dialog_lines[1].split("\n")
	for i in range(body_parts.size()):
		_text(Vector2(286, 310 + i * 30), body_parts[i], 19, Color("#d7dce5"))
	_text(Vector2(286, 392), "Press Enter to continue", 15, Color("#8392a8"))

func _text(pos: Vector2, value: String, size: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
