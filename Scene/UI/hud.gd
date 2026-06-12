extends Control

@onready var hp_label: Label = $TopBar/StatsBox/HP
@onready var mana_label: Label = $TopBar/StatsBox/Mana
@onready var level_label: Label = $TopBar/StatsBox/Level
@onready var notice_label: Label = $Notice
@onready var context_label: Label = $ContextHint

var notice_time := 0.0

func _ready() -> void:
	refresh()

func _process(delta: float) -> void:
	refresh()
	if notice_time > 0.0:
		notice_time -= delta
		if notice_time <= 0.0:
			notice_label.visible = false

func refresh() -> void:
	hp_label.text = "HP %d / %d" % [GameState.player["hp"], GameState.player["max_hp"]]
	mana_label.text = "MP %d / %d" % [GameState.player["mana"], GameState.player["max_mana"]]
	level_label.text = "LV.%d EXP %d" % [GameState.player["level"], GameState.player["exp"]]
	
func show_notice(text: String) -> void:
	notice_label.text = text
	notice_label.visible = true
	notice_time = 3.6

func set_context_hint(text: String) -> void:
	context_label.text = text
	context_label.visible = not text.is_empty()
