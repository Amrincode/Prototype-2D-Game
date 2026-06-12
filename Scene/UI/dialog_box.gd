extends Control

signal dismissed
signal battle_chosen

@onready var body: Label = $Panel/Body
@onready var hint: Label = $Panel/Hint
@onready var engage: Label = $Panel/Engage
@onready var panel: Panel = $Panel

var allow_battle := false
var opened_frame := -1

func _ready() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_STOP
	panel.mouse_filter = MOUSE_FILTER_PASS
	hint.clip_text = true

func show_dialog(lines: Array, hint_text: String, can_battle: bool) -> void:
	body.text = "\n".join(lines)
	hint.text = hint_text
	allow_battle = can_battle
	engage.visible = can_battle
	visible = true
	opened_frame = Engine.get_process_frames()

func hide_dialog() -> void:
	visible = false

func _input(event: InputEvent) -> void:
	_handle_key_input(event)

func _unhandled_key_input(event: InputEvent) -> void:
	_handle_key_input(event)

func _handle_key_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if Engine.get_process_frames() <= opened_frame:
		return
	var pressed_key: int = event.keycode
	var physical_key: int = event.physical_keycode
	if allow_battle and (pressed_key == KEY_F or physical_key == KEY_F):
		_choose_battle()
	elif pressed_key == KEY_ENTER or pressed_key == KEY_KP_ENTER or pressed_key == KEY_E or pressed_key == KEY_ESCAPE or physical_key == KEY_ENTER or physical_key == KEY_KP_ENTER or physical_key == KEY_E or physical_key == KEY_ESCAPE:
		_dismiss()
	get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if not visible or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if Engine.get_process_frames() <= opened_frame:
		return
	if allow_battle and engage.get_global_rect().has_point(event.global_position):
		_choose_battle()

func _choose_battle() -> void:
	battle_chosen.emit()

func _dismiss() -> void:
	hide_dialog()
	dismissed.emit()
