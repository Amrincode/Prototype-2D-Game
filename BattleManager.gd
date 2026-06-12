extends Node2D

signal battle_finished(outcome: String)

enum BattleMode { MENU, TARGET_SELECT, ATTACK_TIMING, ENEMY_TURN }

const ARENA := Rect2(636, 174, 454, 288)
const HEART_SPEED := 250.0
const ACTIONS := ["STRIKE", "ARC BOLT", "TALK", "TONIC", "SPARE", "DEFEND"]
const ACTION_ICONS := ["01", "02", "03", "04", "05", "06"]
const UI_FONT: Font = preload("res://asset/dungeonmode/font/dungeon-mode.ttf")
const TREANT_TEXTURE: Texture2D = preload("res://asset/Assets/PNG/spritesheets/treant/idle/treant-idle-front.png")
const TREANT_FRAME := Rect2(0, 0, 31, 35)

var mode := BattleMode.MENU
var current_enemy: Node = null
var menu_index := 0
var target_index := 0
var combat_log: Array[String] = []
var timing_cursor := 0.0
var timing_direction := 1.0
var defend_active := false
var dodge_time := 0.0
var spawn_time := 0.0
var bullets: Array[Dictionary] = []
var heart_pos := ARENA.get_center()
var heart_invulnerability := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	visible = false

func start_battle(enemy: Node) -> void:
	current_enemy = enemy
	current_enemy.reset_for_battle()
	visible = true
	menu_index = 0
	target_index = 0
	mode = BattleMode.MENU
	combat_log.clear()
	bullets.clear()
	_log("The %s tears its roots from the stone." % current_enemy.get_battle_name())
	_log("Observe, adapt, and decide what kind of survivor you are.")
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	if mode == BattleMode.ATTACK_TIMING:
		timing_cursor += timing_direction * delta * 1.55
		if timing_cursor >= 1.0 or timing_cursor <= 0.0:
			timing_cursor = clamp(timing_cursor, 0.0, 1.0)
			timing_direction *= -1.0
	elif mode == BattleMode.ENEMY_TURN:
		_process_dodge(delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		_handle_mouse_input(event)
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match mode:
		BattleMode.MENU:
			if event.keycode == KEY_LEFT or event.keycode == KEY_A:
				menu_index = wrapi(menu_index - 1, 0, ACTIONS.size())
			elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
				menu_index = wrapi(menu_index + 1, 0, ACTIONS.size())
			elif event.keycode == KEY_ENTER or event.keycode == KEY_E:
				_choose_action()
		BattleMode.TARGET_SELECT:
			if event.keycode == KEY_UP or event.keycode == KEY_W:
				target_index = wrapi(target_index - 1, 0, current_enemy.get_target_count())
			elif event.keycode == KEY_DOWN or event.keycode == KEY_S:
				target_index = wrapi(target_index + 1, 0, current_enemy.get_target_count())
			elif event.keycode == KEY_ENTER or event.keycode == KEY_E:
				_start_attack_timing()
			elif event.keycode == KEY_ESCAPE:
				mode = BattleMode.MENU
		BattleMode.ATTACK_TIMING:
			if event.keycode == KEY_ENTER or event.keycode == KEY_E or event.keycode == KEY_SPACE:
				_resolve_strike()

func _handle_mouse_input(event: InputEventMouseButton) -> void:
	if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	match mode:
		BattleMode.MENU:
			for i in range(ACTIONS.size()):
				if _command_rect(i).has_point(event.position):
					menu_index = i
					_choose_action()
					return
		BattleMode.TARGET_SELECT:
			for i in range(current_enemy.get_target_count()):
				if _target_rect(i).has_point(event.position):
					target_index = i
					_start_attack_timing()
					return
		BattleMode.ATTACK_TIMING:
			if _timing_rect().has_point(event.position):
				_resolve_strike()

func _start_attack_timing() -> void:
	timing_cursor = 0.0
	timing_direction = 1.0
	mode = BattleMode.ATTACK_TIMING

func _command_rect(index: int) -> Rect2:
	return Rect2(46 + index * 177, 582, 160, 48)

func _target_rect(index: int) -> Rect2:
	return Rect2(676, 246 + index * 36, 398, 34)

func _timing_rect() -> Rect2:
	return Rect2(690, 288, 348, 56)

func _choose_action() -> void:
	match menu_index:
		0:
			mode = BattleMode.TARGET_SELECT
		1:
			_cast_arc_bolt()
		2:
			_log(current_enemy.talk_in_battle())
			_after_player_action()
		3:
			var before: int = GameState.player["hp"]
			GameState.player["hp"] = min(GameState.player["max_hp"], GameState.player["hp"] + 12)
			_log("You drink a bitter tonic and recover %d HP." % (GameState.player["hp"] - before))
			_after_player_action()
		4:
			if current_enemy.can_spare():
				current_enemy.spare()
				GameState.player["exp"] += current_enemy.get_exp_reward_for_spare()
				_finish_battle("spared")
			else:
				_log("Mercy is refused. Learn what binds the creature first.")
		5:
			defend_active = true
			GameState.player["mana"] = min(GameState.player["max_mana"], GameState.player["mana"] + 2)
			_log("You brace yourself and recover 2 mana.")
			_after_player_action()

func _cast_arc_bolt() -> void:
	if GameState.player["mana"] < 4:
		_log("Not enough mana for Arc Bolt.")
		return
	GameState.player["mana"] -= 4
	_log(current_enemy.apply_magic_damage(15))
	_after_player_action()

func _resolve_strike() -> void:
	var precision: float = 1.0 - abs(timing_cursor - 0.5) * 2.0
	var timing_multiplier: float = lerp(0.65, 1.55, precision)
	var anatomy_multiplier: float = current_enemy.get_target_multiplier(target_index)
	var damage: int = max(1, int(round(GameState.player["atk"] * anatomy_multiplier * timing_multiplier)))
	for line in current_enemy.take_damage(damage, target_index):
		_log(line)
	_after_player_action()

func _after_player_action() -> void:
	if current_enemy.is_defeated():
		current_enemy.kill()
		GameState.player["exp"] += current_enemy.get_exp_reward_for_kill()
		_finish_battle("killed")
		return
	dodge_time = 4.6
	spawn_time = 0.0
	heart_pos = ARENA.get_center()
	heart_invulnerability = 0.0
	bullets.clear()
	mode = BattleMode.ENEMY_TURN
	_log("Oath-shards flood the arena. Move!")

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
		spawn_time = 0.54 if not current_enemy.arm_disabled else 0.72
	for bullet in bullets:
		bullet["pos"] += bullet["vel"] * delta
		if heart_invulnerability <= 0.0 and bullet["pos"].distance_to(heart_pos) < 13.0:
			var damage: int = max(1, current_enemy.get_atk() - int(GameState.player["def"]))
			if defend_active:
				damage = max(1, int(ceil(damage * 0.45)))
			GameState.player["hp"] = max(0, GameState.player["hp"] - damage)
			heart_invulnerability = 0.72
			_log("A thorn-shard hits you for %d damage." % damage)
	bullets = bullets.filter(func(bullet: Dictionary) -> bool:
		return ARENA.grow(32.0).has_point(bullet["pos"])
	)
	if GameState.player["hp"] <= 0:
		_finish_battle("defeat")
	elif dodge_time <= 0.0:
		bullets.clear()
		defend_active = false
		mode = BattleMode.MENU
		_log("The pattern recedes. Choose your answer.")

func _spawn_pattern() -> void:
	var speed := 192.0 if not current_enemy.arm_disabled else 148.0
	if fmod(4.6 - dodge_time, 1.8) < 0.9:
		var y := rng.randf_range(ARENA.position.y + 18.0, ARENA.end.y - 18.0)
		bullets.append({"pos": Vector2(ARENA.position.x - 16.0, y), "vel": Vector2(speed, rng.randf_range(-20.0, 20.0))})
		bullets.append({"pos": Vector2(ARENA.end.x + 16.0, ARENA.end.y - (y - ARENA.position.y)), "vel": Vector2(-speed, rng.randf_range(-20.0, 20.0))})
	else:
		var x := rng.randf_range(ARENA.position.x + 18.0, ARENA.end.x - 18.0)
		bullets.append({"pos": Vector2(x, ARENA.position.y - 16.0), "vel": Vector2(rng.randf_range(-24.0, 24.0), speed)})
		bullets.append({"pos": Vector2(ARENA.end.x - (x - ARENA.position.x), ARENA.end.y + 16.0), "vel": Vector2(rng.randf_range(-24.0, 24.0), -speed)})

func _finish_battle(outcome: String) -> void:
	bullets.clear()
	visible = false
	battle_finished.emit(outcome)

func _log(text: String) -> void:
	combat_log.push_front(text)
	if combat_log.size() > 4:
		combat_log.pop_back()

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(0, 0, 1152, 648), Color("#070b12"))
	draw_rect(Rect2(0, 0, 1152, 68), Color("#101927"))
	draw_line(Vector2(0, 68), Vector2(1152, 68), Color("#b38a55"), 2.0)
	_text(Vector2(34, 42), "ASHEN GROTTO  /  ENCOUNTER", 23, Color("#e2c38f"))
	_text(Vector2(828, 41), "HP %d/%d    MP %d/%d" % [GameState.player["hp"], GameState.player["max_hp"], GameState.player["mana"], GameState.player["max_mana"]], 17, Color("#dce7ef"))
	_draw_enemy_card()
	_draw_arena()
	_draw_log_panel()
	_draw_commands()

func _draw_enemy_card() -> void:
	draw_rect(Rect2(46, 102, 520, 350), Color("#111a26"), true)
	draw_rect(Rect2(46, 102, 520, 350), Color("#42536b"), false, 2.0)
	_text(Vector2(72, 139), "OATHBOUND CREATURE", 14, Color("#9fb0c4"))
	_text(Vector2(72, 179), current_enemy.get_battle_name().to_upper(), 30, Color("#e6c891"))
	_text(Vector2(72, 210), "Ancient guardian  /  Rootbound", 15, Color("#7ed3c4"))
	draw_rect(Rect2(72, 237, 458, 16), Color("#2b3543"), true)
	draw_rect(Rect2(72, 237, 458.0 * current_enemy.get_hp() / current_enemy.get_max_hp(), 16), Color("#b65e53"), true)
	_text(Vector2(72, 278), "VITALITY  %d / %d" % [current_enemy.get_hp(), current_enemy.get_max_hp()], 16, Color("#dbe3ec"))
	_text(Vector2(72, 310), "KNOWN CONDITIONS", 14, Color("#9fb0c4"))
	_text(Vector2(72, 343), "Sword-root: " + ("SEVERED" if current_enemy.arm_disabled else "INTACT"), 17, Color("#e78a76") if current_enemy.arm_disabled else Color("#c3ceda"))
	_text(Vector2(72, 375), "Mercy: " + ("AVAILABLE" if current_enemy.can_spare() else "LOCKED"), 17, Color("#7ed3c4") if current_enemy.can_spare() else Color("#8795a8"))
	_draw_treant_sprite(Vector2(455, 336), 4.6)

func _draw_arena() -> void:
	draw_rect(ARENA, Color("#0a111a"), true)
	draw_rect(ARENA, Color("#6f829b"), false, 3.0)
	for x in range(int(ARENA.position.x) + 18, int(ARENA.end.x), 36):
		draw_line(Vector2(x, ARENA.position.y), Vector2(x, ARENA.end.y), Color("#142234"), 1.0)
	for y in range(int(ARENA.position.y) + 18, int(ARENA.end.y), 36):
		draw_line(Vector2(ARENA.position.x, y), Vector2(ARENA.end.x, y), Color("#142234"), 1.0)
	if mode == BattleMode.ENEMY_TURN:
		for bullet in bullets:
			draw_circle(bullet["pos"], 8.0, Color("#cf685b"))
			draw_circle(bullet["pos"], 3.0, Color("#f6c582"))
		draw_circle(heart_pos, 10.0, Color("#f4f6f8") if heart_invulnerability > 0.0 else Color("#e4546b"))
		_text(Vector2(636, 496), "DODGE PHASE   %.1fs" % dodge_time, 18, Color("#efb17c"))
	elif mode == BattleMode.TARGET_SELECT:
		_draw_target_panel()
	elif mode == BattleMode.ATTACK_TIMING:
		_draw_timing_bar()
	else:
		_centered_text(Vector2(ARENA.position.x, 315), "Your resolve steadies.", ARENA.size.x, 22, Color("#7e91aa"))
		_centered_text(Vector2(ARENA.position.x, 348), "Choose a command below.", ARENA.size.x, 16, Color("#586a82"))
		
func _draw_target_panel() -> void:
	draw_rect(Rect2(652, 190, 422, 256), Color("#101a28ee"), true)
	_text(Vector2(676, 225), "CHOOSE ANATOMY TARGET", 19, Color("#e2c38f"))
	for i in range(current_enemy.get_target_count()):
		_text(Vector2(690, 268 + i * 36), ("> " if i == target_index else "  ") + current_enemy.get_target_name(i), 18, Color("#f2cf94") if i == target_index else Color("#bdc9d7"))
	_text(Vector2(676, 424), current_enemy.get_target_note(target_index), 14, Color("#8fa1b8"))

func _draw_timing_bar() -> void:
	_text(Vector2(696, 244), "STOP THE MARKER IN THE CENTER", 18, Color("#e2c38f"))
	draw_rect(Rect2(690, 304, 348, 24), Color("#243244"), true)
	draw_rect(Rect2(848, 298, 32, 36), Color("#69a47d"), true)
	draw_line(Vector2(690 + timing_cursor * 348.0, 288), Vector2(690 + timing_cursor * 348.0, 344), Color("#f5c56f"), 4.0)
	_text(Vector2(735, 382), "CLICK OR ENTER / SPACE", 17, Color("#cad6e3"))

func _draw_log_panel() -> void:
	draw_rect(Rect2(46, 474, 1044, 90), Color("#101824"), true)
	draw_rect(Rect2(46, 474, 1044, 90), Color("#42536b"), false, 2.0)
	for i in range(combat_log.size()):
		_text(Vector2(66, 504 + i * 17), combat_log[i], 14, Color("#f0d299") if i == 0 else Color("#b7c4d3"))

func _draw_commands() -> void:
	if mode != BattleMode.MENU:
		_text(Vector2(52, 618), "WASD / ARROWS  Navigate or dodge       CLICK / ENTER  Confirm       ESC  Back", 15, Color("#8797aa"))
		return
	for i in range(ACTIONS.size()):
		var rect := _command_rect(i)
		draw_rect(rect, Color("#25354a") if i == menu_index else Color("#121d2b"), true)
		draw_rect(rect, Color("#e0b06b") if i == menu_index else Color("#42536b"), false, 2.0)
		_text(rect.position + Vector2(13, 20), ACTION_ICONS[i], 12, Color("#7ed3c4"))
		_text(rect.position + Vector2(40, 31), ACTIONS[i], 16, Color("#f3d296") if i == menu_index else Color("#bdc9d7"))

func _draw_treant_sprite(center: Vector2, scale_value: float) -> void:
	var size := TREANT_FRAME.size * scale_value
	var destination := Rect2(center - size * 0.5, size)
	draw_texture_rect_region(TREANT_TEXTURE, destination, TREANT_FRAME)

func _text(pos: Vector2, value: String, size: int, color: Color) -> void:
	draw_string(UI_FONT, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _centered_text(pos: Vector2, value: String, width: float, size: int, color: Color) -> void:
	draw_string(UI_FONT, pos, value, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)
