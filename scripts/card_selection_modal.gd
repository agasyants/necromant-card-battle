class_name CardSelectionModal
extends PanelContainer

signal selection_confirmed(mode: String, selected_items: Array)
signal selection_cancelled

const CARD_VIEW_SCENE = preload("res://scenes/card_view.tscn")

var _title_lbl: Label
var _subtitle_lbl: Label
var _grid: GridContainer
var _status_lbl: Label
var _confirm_btn: Button
var _cancel_btn: Button

var _mode: String = ""
var _min_select: int = 1
var _max_select: int = 1
var _items: Array = [] # [{ "data": Dictionary, "payload": Variant }]
var _selected_indices: Array[int] = []
var _buttons: Array[Button] = []

func _ready() -> void:
	visible = false
	z_index = 150
	custom_minimum_size = Vector2(960, 560)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -480.0
	offset_top = -280.0
	offset_right = 480.0
	offset_bottom = 280.0

	var st := StyleBoxFlat.new()
	st.content_margin_left = 22
	st.content_margin_top = 18
	st.content_margin_right = 22
	st.content_margin_bottom = 18
	st.bg_color = Color(0.065, 0.062, 0.06, 0.98)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = Color(0.65, 0.58, 0.45, 1.0)
	st.corner_radius_top_left = 3
	st.corner_radius_top_right = 3
	st.corner_radius_bottom_left = 3
	st.corner_radius_bottom_right = 3
	add_theme_stylebox_override("panel", st)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 19)
	_title_lbl.add_theme_color_override("font_color", Color("#ebe5dc"))
	vbox.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 13)
	_subtitle_lbl.add_theme_color_override("font_color", Color("#c7bca9"))
	vbox.add_child(_subtitle_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(_grid)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color("#ffd43b"))
	vbox.add_child(_status_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	_confirm_btn = Button.new()
	_confirm_btn.custom_minimum_size = Vector2(210, 40)
	_confirm_btn.text = "Подтвердить"
	_confirm_btn.pressed.connect(_on_confirm_pressed)
	btn_row.add_child(_confirm_btn)

	_cancel_btn = Button.new()
	_cancel_btn.custom_minimum_size = Vector2(150, 40)
	_cancel_btn.text = "Отмена"
	_cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		visible = false
		selection_cancelled.emit()
	)
	btn_row.add_child(_cancel_btn)

func open_choice(mode: String, title: String, subtitle: String, items: Array, min_sel: int, max_sel: int) -> void:
	_mode = mode
	_items = items
	_min_select = min_sel
	_max_select = max_sel
	_selected_indices.clear()
	_buttons.clear()

	_title_lbl.text = title
	_subtitle_lbl.text = subtitle

	for child in _grid.get_children():
		child.queue_free()

	for i in range(items.size()):
		var item = items[i]
		var wrapper := PanelContainer.new()
		wrapper.custom_minimum_size = Vector2(216, 332)
		_apply_item_style(wrapper, false)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		wrapper.add_child(vb)

		var cv := CARD_VIEW_SCENE.instantiate() as CardView
		cv.use_fan_hover = false
		cv.is_preview_mode = true
		cv._pending_preview_data = item.data
		vb.add_child(cv)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(0, 32)
		pick_btn.text = "Выбрать"
		pick_btn.pressed.connect(_on_item_toggled.bind(i, wrapper))
		vb.add_child(pick_btn)

		_grid.add_child(wrapper)
		_buttons.append(pick_btn)

	_refresh_status()
	visible = true

func _apply_item_style(wrapper: PanelContainer, selected: bool) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#242014", 0.96) if selected else Color("#121110", 0.85)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = Color("#ffd43b") if selected else Color("#3c3732")
	st.corner_radius_top_left = 3
	st.corner_radius_top_right = 3
	st.corner_radius_bottom_left = 3
	st.corner_radius_bottom_right = 3
	st.content_margin_left = 4
	st.content_margin_top = 4
	st.content_margin_right = 4
	st.content_margin_bottom = 4
	wrapper.add_theme_stylebox_override("panel", st)

func _on_item_toggled(idx: int, wrapper: PanelContainer) -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	if _selected_indices.has(idx):
		_selected_indices.erase(idx)
		_apply_item_style(wrapper, false)
		_buttons[idx].text = "Выбрать"
	else:
		if _max_select == 1 and not _selected_indices.is_empty():
			var prev = _selected_indices[0]
			_selected_indices.clear()
			var prev_wrap = _grid.get_child(prev) as PanelContainer
			if prev_wrap:
				_apply_item_style(prev_wrap, false)
			_buttons[prev].text = "Выбрать"
		if _selected_indices.size() < _max_select:
			_selected_indices.append(idx)
			_apply_item_style(wrapper, true)
			_buttons[idx].text = "Выбрано ✓"
	_refresh_status()

func _refresh_status() -> void:
	var cnt := _selected_indices.size()
	_confirm_btn.disabled = cnt < _min_select
	if _mode == "HAND_SACRIFICE":
		var dmg := int(cnt * (cnt + 1) / 2.0)
		_status_lbl.text = "Выбрано карт: %d  |  Урон по врагу: %d" % [cnt, dmg]
	elif _mode == "RESURRECT_ZOMBIE":
		_status_lbl.text = "Выбрано зомби: %d  |  Стоимость: %d душ" % [cnt, cnt * 2]
	elif _mode == "BOARD_SACRIFICE":
		var cards_gain := int(floor(float(cnt) * 1.5))
		_status_lbl.text = "Жертвуем: %d существ  |  Награда: +%d душ и +%d карт" % [cnt, cnt * 2, cards_gain]
	else:
		_status_lbl.text = "Выбрано: %d из %d" % [cnt, _max_select]

func _on_confirm_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	var payloads: Array = []
	for idx in _selected_indices:
		payloads.append(_items[idx].payload)
	visible = false
	selection_confirmed.emit(_mode, payloads)
