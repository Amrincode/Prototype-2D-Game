extends Node2D

signal dialogue_requested(lines: Array, hint: String, enemy: Node)
signal notice_requested(text: String)
signal prototype_complete(route: String)
signal player_nearby_changed(text: String)

@onready var player: CharacterBody2D = $Player
@onready var enemy: Area2D = $HollowTreant

const SHRINE_POS := Vector2(226, 212)
const EXIT_POS := Vector2(1030, 328)
const TREANT_INTERACT_RADIUS := 70
const UI_FONT: Font = preload("res://asset/dungeonmode/font/dungeon-mode.ttf")

var last_hint := ""
var interactions_enabled := true

func _ready() -> void:
	enemy.dialogue_requested.connect(_on_enemy_dialogue)
	sync_from_state()
	queue_redraw()

func _process(_delta: float) -> void:
	var hint := ""
	if player.global_position.distance_to(SHRINE_POS) < 78.0:
		hint = "[E] Commune with the cold shrine"
	elif enemy.visible and player.global_position.distance_to(enemy.global_position) < TREANT_INTERACT_RADIUS:
		hint = "[E] Speak with the hollow treant"
	elif player.global_position.distance_to(EXIT_POS) < 82.0:
		hint = "[E] Touch the eastern seal"
	if hint != last_hint:
		last_hint = hint
		player_nearby_changed.emit(hint)

func _unhandled_key_input(event: InputEvent) -> void:
	if not interactions_enabled:
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_R:
		if GameState.load_game():
			sync_from_state()
			notice_requested.emit("The shrine restores an earlier memory.")
		else:
			notice_requested.emit("No shrine memory answers your call.")
	elif event.keycode == KEY_E or event.keycode == KEY_ENTER:
		_on_player_interacted()

func _on_player_interacted() -> void:
	if not interactions_enabled:
		return
	if player.global_position.distance_to(SHRINE_POS) < 78.0:
		_interact_with_shrine()
	elif enemy.visible and player.global_position.distance_to(enemy.global_position) < TREANT_INTERACT_RADIUS:
		_interact_with_enemy()
	elif player.global_position.distance_to(EXIT_POS) < 82.0:
		_interact_with_exit()
	else:
		notice_requested.emit("Only the slow drip of water answers.")

func _interact_with_shrine() -> void:
	enemy.sync_to_state()
	GameState.player_pos = player.global_position
	if GameState.save_game():
		notice_requested.emit("The cold shrine remembers you. Progress saved.")
	else:
		notice_requested.emit("The shrine cannot hold this memory.")

func _interact_with_enemy() -> void:
	enemy.interact(player)

func _interact_with_exit() -> void:
	if enemy.state == "alive":
		notice_requested.emit("The eastern seal is held shut by a rootbound oath.")
	else:
		prototype_complete.emit("Merciful" if enemy.state == "spared" else "Violent")

func _on_enemy_dialogue(lines: Array, hint: String) -> void:
	enemy.sync_to_state()
	dialogue_requested.emit(lines, hint, enemy)

func set_player_enabled(enabled: bool) -> void:
	player.can_move = enabled
	interactions_enabled = enabled

func sync_from_state() -> void:
	player.global_position = GameState.player_pos
	enemy.sync_from_state()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1152, 648), Color("#070b11"))
	draw_rect(Rect2(58, 94, 1036, 474), Color("#111c25"))
	draw_rect(Rect2(58, 94, 1036, 474), Color("#3d5364"), false, 3.0)
	for x in range(82, 1090, 48):
		draw_line(Vector2(x, 118), Vector2(x - 28, 548), Color("#172935"), 1.0)
	for y in range(118, 552, 42):
		draw_line(Vector2(74, y), Vector2(1080, y), Color("#1a2c38"), 1.0)
	_draw_pool()
	_draw_shrine()
	_draw_seal()
	_draw_stones()

func _draw_pool() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(390, 402), Vector2(625, 378), Vector2(774, 426),
		Vector2(740, 535), Vector2(452, 540), Vector2(348, 482)
	]), Color("#102e39"))
	for y in range(424, 530, 23):
		draw_line(Vector2(400, y), Vector2(730, y - 12), Color("#245161"), 2.0)
	_text(Vector2(442, 520), "BLACKWATER RUNOFF", 13, Color("#4d8591"))

func _draw_shrine() -> void:
	draw_circle(SHRINE_POS, 46.0, Color("#102d37"))
	draw_circle(SHRINE_POS, 30.0, Color("#1b5863"))
	draw_circle(SHRINE_POS, 13.0, Color("#82e4d3"))
	draw_line(SHRINE_POS + Vector2(0, -62), SHRINE_POS + Vector2(0, 54), Color("#82e4d3"), 3.0)
	draw_arc(SHRINE_POS, 58.0, 0.2, 2.9, 24, Color("#397f84"), 2.0)
	_text(SHRINE_POS + Vector2(-52, 82), "COLD SHRINE", 15, Color("#82e4d3"))

func _draw_seal() -> void:
	draw_rect(Rect2(EXIT_POS - Vector2(34, 72), Vector2(68, 144)), Color("#111824"), true)
	draw_rect(Rect2(EXIT_POS - Vector2(34, 72), Vector2(68, 144)), Color("#a27b4d"), false, 3.0)
	draw_circle(EXIT_POS, 17.0, Color("#46392c"))
	draw_line(EXIT_POS + Vector2(0, -68), EXIT_POS + Vector2(0, 68), Color("#6d5539"), 2.0)
	_text(EXIT_POS + Vector2(-58, 99), "EASTERN SEAL", 14, Color("#d0ad73"))

func _draw_stones() -> void:
	for pos in [Vector2(112, 164), Vector2(330, 180), Vector2(790, 150), Vector2(920, 506), Vector2(148, 506), Vector2(850, 422)]:
		draw_circle(pos, 18.0, Color("#26343d"))
		draw_circle(pos + Vector2(-5, -4), 9.0, Color("#33444b"))

func _text(pos: Vector2, value: String, size: int, color: Color) -> void:
	draw_string(UI_FONT, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
