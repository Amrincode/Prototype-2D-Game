extends SceneTree

var game: Node

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame

	var world: Node = game.get_node("WorldRoom")
	var dialog: Control = game.get_node("UILayer/DialogBox")
	var battle: Node2D = game.get_node("BattleManager")
	var state: Node = root.get_node("GameState")

	world.player.global_position = world.enemy.global_position + Vector2(-100, 0)
	world._on_player_interacted()
	await process_frame

	assert(dialog.visible, "Treant interaction should open the dialogue box.")
	assert(dialog.body.text.contains("Treant"), "Treant dialogue should be rendered in the dialogue box.")
	assert(not world.interactions_enabled, "Dialogue should lock exploration interactions.")

	var first_dialogue: String = dialog.body.text
	world._on_player_interacted()
	await process_frame
	assert(dialog.body.text == first_dialogue, "Repeated interact input should be ignored while dialogue is open.")

	var engage_click := InputEventMouseButton.new()
	engage_click.button_index = MOUSE_BUTTON_LEFT
	engage_click.pressed = true
	engage_click.global_position = dialog.engage.get_global_rect().get_center()
	dialog._gui_input(engage_click)
	await process_frame

	assert(not dialog.visible, "Dialogue should close when combat begins.")
	assert(battle.visible, "Choosing engage should reveal the battle scene.")
	assert(not world.visible, "Exploration room should hide during combat.")

	var battle_click := InputEventMouseButton.new()
	battle_click.button_index = MOUSE_BUTTON_LEFT
	battle_click.pressed = true
	battle_click.position = battle._command_rect(2).get_center()
	battle._handle_mouse_input(battle_click)
	battle._process_dodge(4.7)
	assert(battle.current_enemy.talked, "Talk should update the enemy memory.")

	battle_click.position = battle._command_rect(0).get_center()
	battle._handle_mouse_input(battle_click)
	battle_click.position = battle._target_rect(1).get_center()
	battle._handle_mouse_input(battle_click)
	battle.timing_cursor = 0.5
	battle_click.position = battle._timing_rect().get_center()
	battle._handle_mouse_input(battle_click)
	battle._process_dodge(4.7)
	assert(battle.current_enemy.arm_disabled, "Sword-root strike should update anatomy state.")

	battle.menu_index = 4
	battle._choose_action()
	await process_frame
	assert(world.visible, "Exploration room should return after mercy.")
	assert(world.enemy.state == "spared", "Mercy should persist the spared treant state.")

	dialog.hide_dialog()
	world.set_player_enabled(true)
	world.player.global_position = world.SHRINE_POS
	world._on_player_interacted()
	state.world_flags["treant_state"] = "alive"
	assert(state.load_game(), "Shrine save should be loadable.")
	assert(state.world_flags["treant_state"] == "spared", "Shrine load should restore route state.")

	print("SMOKE TEST PASSED: dialogue, battle, anatomy, dodge, mercy, and save/load are playable.")
	quit()
