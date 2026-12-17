class_name AudioControlsModal
extends PanelContainer

var _master_slider: HSlider
var _master_val: Label
var _music_slider: HSlider
var _music_val: Label
var _sfx_slider: HSlider
var _sfx_val: Label
var _mute_check: CheckButton

func _ready() -> void:
	visible = false
	z_index = 140
	custom_minimum_size = Vector2(420, 290)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -210.0
	offset_top = -145.0
	offset_right = 210.0
	offset_bottom = 145.0

	var panel_style := StyleBoxFlat.new()
	panel_style.content_margin_left = 24
	panel_style.content_margin_top = 20
	panel_style.content_margin_right = 24
	panel_style.content_margin_bottom = 20
	panel_style.bg_color = Color(0.075, 0.07, 0.068, 0.98)
	panel_style.border_width_left = 1
	panel_style.border_width_top = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.45, 0.41, 0.36, 1.0)
	panel_style.corner_radius_top_left = 2
	panel_style.corner_radius_top_right = 2
	panel_style.corner_radius_bottom_left = 2
	panel_style.corner_radius_bottom_right = 2
	add_theme_stylebox_override("panel", panel_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	var title := Label.new()
	title.text = "НАСТРОЙКИ ЗВУКА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#ebe5dc"))
	vbox.add_child(title)

	vbox.add_child(HSeparator.new())

	var master_row := _make_slider_row("Общая громкость", func(v: float): AudioManager.set_master_volume(v))
	vbox.add_child(master_row.row)
	_master_slider = master_row.slider
	_master_val = master_row.val_label

	var music_row := _make_slider_row("Музыка", func(v: float): AudioManager.set_music_volume(v))
	vbox.add_child(music_row.row)
	_music_slider = music_row.slider
	_music_val = music_row.val_label

	var sfx_row := _make_slider_row("Звуки (SFX)", func(v: float): AudioManager.set_sfx_volume(v))
	vbox.add_child(sfx_row.row)
	_sfx_slider = sfx_row.slider
	_sfx_val = sfx_row.val_label

	_mute_check = CheckButton.new()
	_mute_check.text = "Отключить весь звук (Mute)"
	_mute_check.add_theme_font_size_override("font_size", 13)
	_mute_check.toggled.connect(func(on: bool):
		AudioManager.set_muted(on)
		AudioManager.play_sfx("ui_click", 0.03)
	)
	vbox.add_child(_mute_check)

	var close_btn := Button.new()
	close_btn.text = "Закрыть"
	close_btn.custom_minimum_size = Vector2(0, 36)
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		visible = false
	)
	vbox.add_child(close_btn)

	AudioManager.settings_changed.connect(_sync_from_manager)
	_sync_from_manager()

func _make_slider_row(label_text: String, on_changed: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(145, 0)
	lbl.add_theme_font_size_override("font_size", 13)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.02
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(44, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 13)
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%d%%" % int(round(v * 100.0))
		on_changed.call(v)
	)

	return { "row": row, "slider": slider, "val_label": val_lbl }

func _sync_from_manager() -> void:
	if _master_slider == null:
		return
	_master_slider.set_value_no_signal(AudioManager.master_volume)
	_master_val.text = "%d%%" % int(round(AudioManager.master_volume * 100.0))
	_music_slider.set_value_no_signal(AudioManager.music_volume)
	_music_val.text = "%d%%" % int(round(AudioManager.music_volume * 100.0))
	_sfx_slider.set_value_no_signal(AudioManager.sfx_volume)
	_sfx_val.text = "%d%%" % int(round(AudioManager.sfx_volume * 100.0))
	_mute_check.set_pressed_no_signal(AudioManager.is_muted)

func open_modal() -> void:
	_sync_from_manager()
	visible = true
