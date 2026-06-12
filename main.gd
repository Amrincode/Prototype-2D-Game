extends Node

@onready var world_room: Node2D = $WorldRoom
@onready var battle_manager: Node2D = $BattleManager
@onready var hud: Control = $UILayer/HUD
@onready var dialog_box: Control = $UILayer/DialogBox

var pending_enemy: Node = null

func _ready() -> void:
	world_room.dialogue_requested.connect(_on_dialogue_requested)
	world_room.notice_requested.connect(hud.show_notice)
	world_room.prototype_complete.connect(_on_prototype_complete)
	world_room.player_nearby_changed.connect(hud.set_context_hint)
	battle_manager.battle_finished.connect(_on_battle_finished)
	dialog_box.dismissed.connect(_on_dialog_dismissed)
	dialog_box.battle_chosen.connect(_on_dialog_battle_chosen)
	hud.refresh()
	hud.show_notice("Find a way through the Ashen Grotto.")

func _on_dialogue_requested(lines: Array, hint: String, enemy: Node) -> void:
	pending_enemy = enemy
	world_room.set_player_enabled(false)
	dialog_box.show_dialog(lines, hint, enemy != null and enemy.state == "alive")

func _on_dialog_battle_chosen() -> void:
	if pending_enemy == null or pending_enemy.state != "alive":
		return
	dialog_box.hide_dialog()
	world_room.visible = false
	world_room.set_player_enabled(false)
	hud.visible = false
	battle_manager.start_battle(pending_enemy)
func _on_dialog_dismissed() -> void:
	if battle_manager.visible:
		return
	world_room.set_player_enabled(true)
	pending_enemy = null

func _on_battle_finished(outcome: String) -> void:
	world_room.visible = true
	world_room.sync_from_state()
	hud.visible = true
	hud.refresh()
	var lines: Array[String] = []
	if outcome == "spared":
		lines = [
			"MERCY",
			"The treant eases its roots from the eastern seal.",
			"Gained 4 Insight EXP. The grotto feels less hostile."
		]
	elif outcome == "killed":
		lines = [
			"VICTORY",
			"The oathbound treant fractures into drifting ash.",
			"Gained 12 EXP. The room feels colder."
		]
	else:
		GameState.reset_after_defeat()
		world_room.sync_from_state()
		lines = [
			"DEFEAT",
			"The depths reject your carelessness.",
			"You awaken beside the cold shrine."
		]
	world_room.set_player_enabled(false)
	dialog_box.show_dialog(lines, "Press Enter to continue.", false)

func _on_prototype_complete(route: String) -> void:
	world_room.set_player_enabled(false)
	dialog_box.show_dialog([
		"PROTOTYPE COMPLETE",
		"The eastern passage opens into deeper darkness.",
		"Route recorded: %s." % route,
		"The next area waits beyond the seal."
	], "Press Enter to return.", false)
