# Extending the Prototype

This build keeps the first playable slice intentionally small. The current scene proves the loop before the project grows into a larger RPG.

## Current Flow

`Explore room -> interact with treant -> choose combat actions -> dodge enemy pattern -> spare or kill -> revisit room -> open eastern seal`

The save shrine persists player stats, player position, and route flags in `user://ashen_depths_save.json`.

## Next Refactor Point

The prototype is already split into reusable runtime scenes:

- `Scene/WorldRoom.tscn` and `Scene/world_room.gd`
- `Scene/BattleManager.tscn` and `BattleManager.gd`
- `Scene/UI/HUD.tscn` and `Scene/UI/hud.gd`
- `Scene/UI/DialogBox.tscn` and `Scene/UI/dialog_box.gd`
- `Scene/enemy.tscn` and `Enemy.gd`
- `Scene/GameState.tscn` and `GameState.gd`

When a second enemy is added, move enemy stats, anatomy targets, dialogue conditions, rewards, and bullet-pattern identifiers into data resources. Avoid adding one-off branches for every new enemy.

## Flags Already Proven

- `treant_state`: alive, spared, or dead
- `treant_met`: whether the first interaction occurred
- `treant_talked`: unlocks the clue for mercy
- `treant_arm_disabled`: changes combat difficulty and unlocks mercy with dialogue
- `saved_once`: records shrine use

These are a minimal model for the later reputation, relationships, enemy memory, and world-state systems described in the concept summary.
