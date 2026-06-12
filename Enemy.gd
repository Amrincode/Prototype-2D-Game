extends Area2D

signal dialogue_requested(lines: Array, hint: String)
signal battle_requested(enemy)

var enemy_name := "Hollow Treant"

var state := "alive"
var met := false
var talked := false
var arm_disabled := false

var stats := {
	"hp": 56,
	"max_hp": 56,
	"atk": 7,
	"def": 2
}

var target_names := [
	"stem",
	"roots",
	"branches",
	"Cracked Core"
]

var target_notes := [
	"High damage, but difficult to land.",
	"Lower damage. Weakens the Treant attacks.",
	"Moderate damage. Slows the next bullet pattern.",
	"Strong magic-sensitive damage."
]

var target_multipliers := [
	1.45,
	0.72,
	0.92,
	1.22
]

func interact(_player: Node) -> void:
	if state == "dead":
		return

	met = true

	if state == "spared":
		dialogue_requested.emit([
			"The treant lowers its chipped branch.",
			"\"You chose restraint when violence was simpler.\"",
			"\"The eastern seal is open. Go, before the dark notices.\""
		], "Press Enter to continue.")
		return

	if talked:
		dialogue_requested.emit([
			"The hollow treant studies your stance.",
			"\"Still here? Break the sword-root, and I may believe you seek passage rather than blood.\""
		], "Click Engage or press F. Press Enter to back out.")
	else:
		dialogue_requested.emit([
			"A Treant blocks the eastern seal.",
			"Beneath its bark-mask, a faint ember watches you.",
			"\"Name your purpose, wanderer.\""
		], "Click Engage or press F. Press Enter to back out.")

func request_battle() -> void:
	if state == "alive":
		battle_requested.emit(self)

func get_battle_name() -> String:
	return enemy_name

func get_hp() -> int:
	return stats["hp"]

func get_max_hp() -> int:
	return stats["max_hp"]

func get_atk() -> int:
	return stats["atk"]

func take_damage(amount: int, target_index: int) -> Array[String]:
	var logs: Array[String] = []

	stats["hp"] = max(0, stats["hp"] - amount)

	if target_index == 1 and not arm_disabled:
		arm_disabled = true
		stats["atk"] = max(4, stats["atk"] - 2)
		logs.append("The sword-arm cracks. Enemy attacks are weaker and slower.")

	logs.append("Your strike hits the %s for %d damage." % [target_names[target_index].to_lower(), amount])

	return logs

func apply_magic_damage(amount: int) -> String:
	stats["hp"] = max(0, stats["hp"] - amount)
	return "Arc Bolt pierces the cracked core for %d damage." % amount

func talk_in_battle() -> String:
	talked = true

	if arm_disabled:
		return "\"You disarmed me, yet stayed your hand... I yield.\""
	else:
		return "\"Break the arm that bears my oath. Then ask for mercy.\""

func can_spare() -> bool:
	return talked and arm_disabled

func spare() -> void:
	state = "spared"
	sync_to_state()

func kill() -> void:
	state = "dead"
	sync_to_state()

func is_defeated() -> bool:
	return stats["hp"] <= 0

func get_exp_reward_for_kill() -> int:
	return 12

func get_exp_reward_for_spare() -> int:
	return 4

func get_target_count() -> int:
	return target_names.size()

func get_target_name(index: int) -> String:
	return target_names[index]

func get_target_note(index: int) -> String:
	return target_notes[index]

func get_target_multiplier(index: int) -> float:
	return target_multipliers[index]

func reset_for_battle() -> void:
	stats["hp"] = stats["max_hp"]
	stats["atk"] = 5 if arm_disabled else 7

func sync_from_state() -> void:
	state = GameState.world_flags["treant_state"]
	met = GameState.world_flags["treant_met"]
	talked = GameState.world_flags["treant_talked"]
	arm_disabled = GameState.world_flags["treant_arm_disabled"]
	visible = state != "dead"

func sync_to_state() -> void:
	GameState.world_flags["treant_state"] = state
	GameState.world_flags["treant_met"] = met
	GameState.world_flags["treant_talked"] = talked
	GameState.world_flags["treant_arm_disabled"] = arm_disabled
