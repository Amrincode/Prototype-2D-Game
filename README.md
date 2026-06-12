# RPG-Game: Ashen Depths Prototype

A playable Godot 4 vertical slice based on the high-level game summary. The runtime is split into reusable scenes and uses the bundled `dungeonmode` font pack for its dark dungeon UI.

## Run

1. Install Godot 4.x if needed.
2. Open this folder as a Godot project.
3. Press `F6` or use **Run Project**.

## Controls

- Move: `WASD` or arrow keys
- Interact in the room: `E` or `Enter`
- Confirm dialog and battle choices: `Enter` or left click
- Start the treant encounter from dialogue: `F` or click `Engage`
- Lock the timing strike: `Enter`, `E`, `Space`, or left click
- Return from anatomy selection: `Escape`
- Load the shrine save while exploring: `R`

## Suggested First Playthrough

1. Walk to the cyan Cold Shrine and press `E` to save.
2. Talk to the Hollow Treant and press `F` or click `Engage` to challenge it.
3. Use `TALK`, then use `STRIKE` and target the `Sword Arm`.
4. Survive each real-time dodge phase.
5. Use `SPARE` after the sword arm is broken.
6. Revisit the treant, then walk to the eastern seal.

Try killing the treant on another run to see the alternate consequence and EXP reward.

## Scene Map

```text
Main
|- WorldRoom
|  |- Player
|  `- HollowTreant
|- BattleManager
`- UILayer
   |- HUD
   `- DialogBox
```

- `main.tscn`: assembles the playable game.
- `Scene/WorldRoom.tscn`: exploration room, shrine, eastern seal, and interaction routing.
- `Scene/BattleManager.tscn`: turn menu, timing strike, anatomy targeting, live bullet dodge, rewards, and mercy.
- `Scene/UI/HUD.tscn`: reusable exploration HUD, notices, stats, and nearby interaction prompts.
- `Scene/UI/DialogBox.tscn`: reusable dialogue panel with optional engage action.
- `Scene/GameState.tscn`: autoloaded save and route-state service.
- `asset/dungeonmode/font/dungeon-mode.ttf`: UI typeface used by the HUD, dialogue, world labels, and combat UI.

## Included Systems

- Dungeon-room exploration and interaction
- Reactive dialogue and a persistent story flag
- Turn-based command menu
- Timing-based attacks
- Anatomy targeting with tactical effects
- Magic, healing, defend, mana, HP, ATK, DEF, LV, and EXP
- Real-time bullet-dodge enemy turns
- Mercy route and violent route outcomes
- Save shrine and load support using `user://ashen_depths_save.json`

## Verification

Run the automated gameplay smoke test:

```bash
HOME=/private/tmp/rpg-godot-home godot --headless --path . --script tests/smoke_test.gd
```

It verifies the treant dialogue, battle transition, talk memory, anatomy targeting, dodge phase, mercy route, and shrine save/load flow.
