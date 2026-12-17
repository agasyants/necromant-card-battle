class_name MainMenu
extends Control

signal play_ai_selected(player_name: String)
signal multiplayer_selected(player_name: String)
signal deck_browser_selected

@onready var name_input: LineEdit = $Panel/VBox/NameInput
@onready var btn_ai: Button = $Panel/VBox/BtnAI
@onready var btn_multiplayer: Button = $Panel/VBox/BtnMultiplayer
@onready var btn_deck: Button = $Panel/VBox/BtnDeck
@onready var btn_exit: Button = $Panel/VBox/BtnExit

var _audio_modal: AudioControlsModal

func _ready() -> void:
	btn_ai.pressed.connect(_on_ai_pressed)
	btn_multiplayer.pressed.connect(_on_multiplayer_pressed)
	btn_deck.pressed.connect(_on_deck_pressed)
	btn_exit.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		get_tree().quit()
	)
	
	_audio_modal = AudioControlsModal.new()
	add_child(_audio_modal)
	
	var audio_btn := Button.new()
	audio_btn.text = "Звук"
	audio_btn.custom_minimum_size = Vector2(104, 36)
	audio_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	audio_btn.offset_left = -128.0
	audio_btn.offset_top = 20.0
	audio_btn.offset_right = -24.0
	audio_btn.offset_bottom = 56.0
	audio_btn.add_theme_font_size_override("font_size", 13)
	audio_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		_audio_modal.open_modal()
	)
	add_child(audio_btn)
	
	if OS.get_cmdline_args().has("--client"):
		name_input.text = "Некромант 2"
	else:
		name_input.text = "Некромант 1"

func _get_name() -> String:
	var n = name_input.text.strip_edges()
	return n if not n.is_empty() else "Некромант"

func _on_ai_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	play_ai_selected.emit(_get_name())

func _on_multiplayer_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	multiplayer_selected.emit(_get_name())

func _on_deck_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	deck_browser_selected.emit()
