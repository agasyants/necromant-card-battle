class_name GameTable
extends Control

signal leave_to_lobby_requested

# Кнопки помощи и меню (внизу правой панели)
@onready var rules_btn: Button = $RightPanel/VBox/ActionBox/ToolsRow/RulesBtn
@onready var menu_btn: Button = $RightPanel/VBox/ActionBox/ToolsRow/MenuBtn
@onready var rules_modal: PanelContainer = $RulesModal
@onready var close_rules_btn: Button = $RulesModal/VBox/CloseRulesBtn

# Верхняя шкала перевеса и очков (ScaleHUD)
@onready var opp_name_label: Label = $CenterArena/ScaleHUD/HBox/OppSide/TopRow/NameLabel
@onready var opp_score_label: Label = $CenterArena/ScaleHUD/HBox/OppSide/TopRow/ScoreLabel
@onready var opp_progress: ProgressBar = $CenterArena/ScaleHUD/HBox/OppSide/OppProgress
@onready var opp_mana_label: Label = $CenterArena/ScaleHUD/HBox/OppSide/ResRow/ManaGroup/ManaLabel
@onready var opp_souls_label: Label = $CenterArena/ScaleHUD/HBox/OppSide/ResRow/SoulGroup/SoulsLabel
@onready var opp_hand_label: Label = $CenterArena/ScaleHUD/HBox/OppSide/ResRow/HandGroup/HandCountLabel

@onready var scale_segments_box: HBoxContainer = $CenterArena/ScaleHUD/HBox/ScaleCenter/ScaleSegments
@onready var balance_label: Label = $CenterArena/ScaleHUD/HBox/ScaleCenter/BalanceLabel

@onready var my_name_label: Label = $CenterArena/ScaleHUD/HBox/MySide/TopRow/NameLabel
@onready var my_score_label: Label = $CenterArena/ScaleHUD/HBox/MySide/TopRow/ScoreLabel
@onready var my_progress: ProgressBar = $CenterArena/ScaleHUD/HBox/MySide/MyProgress

# Игровое поле
@onready var opp_graveyard_count: Label = $CenterArena/OpponentBoardArea/OppGraveyard/VBox/CountLabel
@onready var opp_deck_icon: TextureRect = $CenterArena/OpponentBoardArea/OppDeck/VBox/Icon
@onready var opp_deck_count: Label = $CenterArena/OpponentBoardArea/OppDeck/VBox/CountLabel
@onready var opp_slots_container: HBoxContainer = $CenterArena/OpponentBoardArea/OppSlotsContainer

@onready var turn_banner: Label = $CenterArena/CombatDividerArea/CenterCol/TurnBanner
@onready var action_banner: Label = $CenterArena/CombatDividerArea/CenterCol/ActionBanner
@onready var target_hint_label: Label = $CenterArena/CombatDividerArea/CenterCol/TargetHintLabel

@onready var player_graveyard_count: Label = $CenterArena/PlayerBoardArea/PlayerGraveyard/VBox/CountLabel
@onready var player_deck_icon: TextureRect = $CenterArena/PlayerBoardArea/PlayerDeck/VBox/Icon
@onready var player_deck_count: Label = $CenterArena/PlayerBoardArea/PlayerDeck/VBox/CountLabel
@onready var player_slots_container: HBoxContainer = $CenterArena/PlayerBoardArea/PlayerSlotsContainer

# Крупная панель ресурсов игрока
@onready var mana_box: PanelContainer = $CenterArena/CombatDividerArea/ManaBox
@onready var my_mana_label: Label = $CenterArena/CombatDividerArea/ManaBox/HBox/ManaLabel
@onready var souls_box: PanelContainer = $CenterArena/CombatDividerArea/SoulsBox
@onready var my_souls_label: Label = $CenterArena/CombatDividerArea/SoulsBox/HBox/SoulsLabel

@onready var hand_container: Control = $CenterArena/HandContainer

# Правая панель (Очередность ходов и таймлайн)
@onready var round_title_label: Label = $RightPanel/VBox/RoundHeader/RoundTitle
@onready var countdown_value_label: Label = $RightPanel/VBox/CombatCountdownCard/VBox/CountdownValue
@onready var cycle_progress_label: Label = $RightPanel/VBox/CombatCountdownCard/VBox/CycleProgressLabel

@onready var step1_panel: PanelContainer = $RightPanel/VBox/TurnQueueBox/Step1
@onready var step1_title: Label = $RightPanel/VBox/TurnQueueBox/Step1/VBox/Title
@onready var step1_status: Label = $RightPanel/VBox/TurnQueueBox/Step1/VBox/Status

@onready var step2_panel: PanelContainer = $RightPanel/VBox/TurnQueueBox/Step2
@onready var step2_title: Label = $RightPanel/VBox/TurnQueueBox/Step2/VBox/Title
@onready var step2_status: Label = $RightPanel/VBox/TurnQueueBox/Step2/VBox/Status

@onready var step3_panel: PanelContainer = $RightPanel/VBox/TurnQueueBox/Step3
@onready var step3_title: Label = $RightPanel/VBox/TurnQueueBox/Step3/VBox/Title
@onready var step3_status: Label = $RightPanel/VBox/TurnQueueBox/Step3/VBox/Status

@onready var combat_step_box: PanelContainer = $RightPanel/VBox/TurnQueueBox/CombatStep

@onready var end_turn_btn: Button = $RightPanel/VBox/ActionBox/EndTurnButton
@onready var discard_mode_btn: Button = $RightPanel/VBox/ActionBox/DiscardModeButton

@onready var discard_bar: VBoxContainer = $RightPanel/VBox/ActionBox/DiscardBar
@onready var discard_info_label: Label = $RightPanel/VBox/ActionBox/DiscardBar/DiscardInfoLabel
@onready var confirm_discard_btn: Button = $RightPanel/VBox/ActionBox/DiscardBar/HBox/ConfirmDiscardBtn
@onready var cancel_discard_btn: Button = $RightPanel/VBox/ActionBox/DiscardBar/HBox/CancelDiscardBtn

# Диалоговые окна
@onready var pay_dialog: PanelContainer = $PaymentDialog
@onready var pay_dialog_label: Label = $PaymentDialog/VBox/Label
@onready var pay_mana_btn: Button = $PaymentDialog/VBox/Buttons/PayManaBtn
@onready var pay_souls_btn: Button = $PaymentDialog/VBox/Buttons/PaySoulsBtn
@onready var pay_cancel_btn: Button = $PaymentDialog/VBox/Buttons/PayCancelBtn

@onready var game_over_panel: PanelContainer = $GameOverDialog
@onready var game_over_title: Label = $GameOverDialog/VBox/TitleLabel
@onready var game_over_details: Label = $GameOverDialog/VBox/DetailsLabel
@onready var restart_btn: Button = $GameOverDialog/VBox/Buttons/RestartBtn
@onready var exit_to_lobby_btn: Button = $GameOverDialog/VBox/Buttons/ExitBtn

const SLOT_VIEW_SCENE = preload("res://scenes/slot_view.tscn")
const CARD_VIEW_SCENE = preload("res://scenes/card_view.tscn")
const FLOATING_TEXT_SCENE = preload("res://scenes/floating_text.tscn")
const ICON_MANA = preload("res://assets/icons/mana.png")
const ICON_SKULL = preload("res://assets/icons/skull.png")
const ICON_BALANCE = preload("res://assets/icons/balance.png")
const ICON_CROWN = preload("res://assets/icons/crown.png")

var local_player_id: int = 1
var selected_card_for_play: Dictionary = {}
var selected_payment_mode: String = ""
var is_targeting_slot: bool = false
var pending_drop_slot_idx: int = -1

var is_in_discard_mode: bool = false
var selected_discard_ids: Array = []

var opp_slot_views: Array[SlotView] = []
var player_slot_views: Array[SlotView] = []
var hand_card_views: Array[CardView] = []

# Сегменты шкалы (-6 .. 0 .. +6)
var scale_cells: Array[PanelContainer] = []
var _scale_style_off: StyleBoxFlat
var _scale_style_zero: StyleBoxFlat
var _scale_style_my: StyleBoxFlat
var _scale_style_opp: StyleBoxFlat
var _scale_style_pointer: StyleBoxFlat

var _last_mana: int = -1
var _last_souls: int = -1
var _last_music_phase: String = ""
var _combat_count: int = 0
var _audio_btn: Button
var _audio_modal: AudioControlsModal
var _card_modal: CardSelectionModal
var _pending_spell_first_slot: int = -1
var _pending_spell_payload: Dictionary = {}

# Стили для шагов таймлайна
var step_active_style: StyleBoxFlat
var step_done_style: StyleBoxFlat
var step_wait_style: StyleBoxFlat
var step_combat_active_style: StyleBoxFlat
var step_combat_wait_style: StyleBoxFlat

func _ready() -> void:
	local_player_id = multiplayer.get_unique_id()
	if local_player_id == 0 or (local_player_id == 1 and not NetworkManager.is_host):
		local_player_id = 1
	
	_audio_modal = AudioControlsModal.new()
	add_child(_audio_modal)
	_card_modal = CardSelectionModal.new()
	add_child(_card_modal)
	_card_modal.selection_confirmed.connect(_on_modal_selection_confirmed)
	_card_modal.selection_cancelled.connect(_cancel_selection)
	
	_audio_btn = Button.new()
	_audio_btn.text = "Звук"
	_audio_btn.custom_minimum_size = Vector2(0, 38)
	_audio_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_audio_btn.add_theme_font_size_override("font_size", 12)
	var tools_row := $RightPanel/VBox/ActionBox/ToolsRow
	tools_row.add_child(_audio_btn)
	tools_row.move_child(_audio_btn, 1)
	
	_setup_timeline_styles()
	_setup_scale_widget()
	_setup_progress_bars()
	_setup_button_styles()
	
	rules_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		rules_modal.visible = not rules_modal.visible
	)
	_audio_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		_audio_modal.open_modal()
	)
	close_rules_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		rules_modal.visible = false
	)
	menu_btn.pressed.connect(_on_exit_to_lobby_pressed)
	
	end_turn_btn.pressed.connect(_on_end_turn_pressed)
	discard_mode_btn.pressed.connect(_on_discard_mode_pressed)
	confirm_discard_btn.pressed.connect(_on_confirm_discard_pressed)
	cancel_discard_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		_exit_discard_mode()
	)
	
	pay_mana_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		_confirm_payment("MANA")
	)
	pay_souls_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		_confirm_payment("SOULS")
	)
	pay_cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.03)
		_cancel_selection()
	)
	
	restart_btn.pressed.connect(_on_restart_pressed)
	exit_to_lobby_btn.pressed.connect(_on_exit_to_lobby_pressed)
	
	hand_container.resized.connect(_layout_hand_fan)
	
	rules_modal.visible = false
	pay_dialog.visible = false
	game_over_panel.visible = false
	target_hint_label.visible = false
	discard_bar.visible = false
	
	_create_slots()
	_apply_deck_back_art()
	
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if gm:
		gm.state_updated.connect(_on_game_state_updated)
		gm.combat_fx_requested.connect(_on_combat_fx_requested)
		gm.draw_card_fx_requested.connect(_on_draw_card_fx_requested)
		gm.summon_fx_requested.connect(_on_summon_fx_requested)
		gm.sacrifice_fx_requested.connect(_on_sacrifice_fx_requested)
		gm.action_banner_requested.connect(_on_action_banner_requested)
		_on_game_state_updated(gm.game_state)

func _apply_deck_back_art() -> void:
	var back_tex = CardView._load_art_texture("res://assets/ui/card_back.png")
	if back_tex != null:
		opp_deck_icon.texture = back_tex
		player_deck_icon.texture = back_tex

func _make_flat_btn_style(bg: Color, border: Color, border_w: int = 1) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.content_margin_left = 10
	s.content_margin_top = 6
	s.content_margin_right = 10
	s.content_margin_bottom = 6
	s.bg_color = bg
	s.border_width_left = border_w
	s.border_width_top = border_w
	s.border_width_right = border_w
	s.border_width_bottom = border_w
	s.border_color = border
	s.corner_radius_top_left = 2
	s.corner_radius_top_right = 2
	s.corner_radius_bottom_left = 2
	s.corner_radius_bottom_right = 2
	return s

func _apply_btn_palette(btn: Button, bg: Color, border: Color, hover_bg: Color, hover_border: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_flat_btn_style(bg, border))
	btn.add_theme_stylebox_override("hover", _make_flat_btn_style(hover_bg, hover_border))
	btn.add_theme_stylebox_override("pressed", _make_flat_btn_style(bg.darkened(0.25), hover_border))
	btn.add_theme_stylebox_override("disabled", _make_flat_btn_style(Color("#100f0e"), Color("#262421")))

func _setup_button_styles() -> void:
	var std_bg = Color("#181614")
	var std_border = Color("#4a453e")
	var std_hover = Color("#24211d")
	var std_hborder = Color("#877e71")
	for btn in [rules_btn, _audio_btn, menu_btn, close_rules_btn, discard_mode_btn, confirm_discard_btn, cancel_discard_btn, pay_mana_btn, pay_souls_btn, pay_cancel_btn, restart_btn, exit_to_lobby_btn]:
		_apply_btn_palette(btn, std_bg, std_border, std_hover, std_hborder)
	_apply_btn_palette(end_turn_btn, Color("#24211c"), Color("#877d6d"), Color("#302c25"), Color("#cfc4b0"))

func _setup_progress_bars() -> void:
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color("#100f0e")
	bg.corner_radius_top_left = 1
	bg.corner_radius_top_right = 1
	bg.corner_radius_bottom_left = 1
	bg.corner_radius_bottom_right = 1
	
	var opp_fill = StyleBoxFlat.new()
	opp_fill.bg_color = Color("#7d3838")
	opp_fill.corner_radius_top_left = 1
	opp_fill.corner_radius_top_right = 1
	opp_fill.corner_radius_bottom_left = 1
	opp_fill.corner_radius_bottom_right = 1
	
	var my_fill = StyleBoxFlat.new()
	my_fill.bg_color = Color("#a89d8a")
	my_fill.corner_radius_top_left = 1
	my_fill.corner_radius_top_right = 1
	my_fill.corner_radius_bottom_left = 1
	my_fill.corner_radius_bottom_right = 1
	
	opp_progress.add_theme_stylebox_override("background", bg)
	opp_progress.add_theme_stylebox_override("fill", opp_fill)
	my_progress.add_theme_stylebox_override("background", bg)
	my_progress.add_theme_stylebox_override("fill", my_fill)

func _setup_scale_widget() -> void:
	_scale_style_off = StyleBoxFlat.new()
	_scale_style_off.bg_color = Color("#141311")
	_scale_style_off.border_width_left = 1
	_scale_style_off.border_width_top = 1
	_scale_style_off.border_width_right = 1
	_scale_style_off.border_width_bottom = 1
	_scale_style_off.border_color = Color("#36322d")
	_scale_style_off.corner_radius_top_left = 2
	_scale_style_off.corner_radius_top_right = 2
	_scale_style_off.corner_radius_bottom_left = 2
	_scale_style_off.corner_radius_bottom_right = 2
	
	_scale_style_zero = _scale_style_off.duplicate()
	_scale_style_zero.bg_color = Color("#211f1c")
	_scale_style_zero.border_color = Color("#615a50")
	
	_scale_style_opp = _scale_style_off.duplicate()
	_scale_style_opp.bg_color = Color("#452020")
	_scale_style_opp.border_color = Color("#874444")
	
	_scale_style_my = _scale_style_off.duplicate()
	_scale_style_my.bg_color = Color("#38342c")
	_scale_style_my.border_color = Color("#968c7a")
	
	_scale_style_pointer = _scale_style_off.duplicate()
	_scale_style_pointer.bg_color = Color("#b5a78e")
	_scale_style_pointer.border_width_left = 2
	_scale_style_pointer.border_width_top = 2
	_scale_style_pointer.border_width_right = 2
	_scale_style_pointer.border_width_bottom = 2
	_scale_style_pointer.border_color = Color("#f0e8da")
	
	for child in scale_segments_box.get_children():
		child.queue_free()
	scale_cells.clear()
	
	for val in range(-10, 11):
		var cell = PanelContainer.new()
		cell.custom_minimum_size = Vector2(28 if val == 0 or absi(val) == 10 else 22, 28)
		cell.add_theme_stylebox_override("panel", _scale_style_zero if val == 0 else _scale_style_off)
		
		if val == -10 or val == 0 or val == 10:
			var icon_rect = TextureRect.new()
			icon_rect.custom_minimum_size = Vector2(20, 20)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if val == -10:
				icon_rect.texture = ICON_SKULL
			elif val == 10:
				icon_rect.texture = ICON_CROWN
			else:
				icon_rect.texture = ICON_BALANCE
			cell.add_child(icon_rect)
		else:
			var lbl = Label.new()
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.text = str(absi(val))
			cell.add_child(lbl)
		scale_segments_box.add_child(cell)
		scale_cells.append(cell)

func _update_scale_widget(my_score: int, opp_score: int) -> void:
	# >0 значит преимущество игрока, <0 значит преимущество врага
	var diff = my_score - opp_score
	var clamped = clampi(diff, -10, 10)
	
	for idx in range(scale_cells.size()):
		var val = idx - 10
		var cell = scale_cells[idx]
		var child = cell.get_child(0) as Control
		if val == clamped:
			cell.add_theme_stylebox_override("panel", _scale_style_pointer)
			child.modulate = Color("#111111") if child is Label else Color.WHITE
		elif val == 0:
			cell.add_theme_stylebox_override("panel", _scale_style_zero)
			child.modulate = Color.WHITE
		elif val < 0 and clamped <= val:
			cell.add_theme_stylebox_override("panel", _scale_style_opp)
			child.modulate = Color.WHITE
		elif val > 0 and clamped >= val:
			cell.add_theme_stylebox_override("panel", _scale_style_my)
			child.modulate = Color.WHITE
		else:
			cell.add_theme_stylebox_override("panel", _scale_style_off)
			child.modulate = Color(0.6, 0.6, 0.7, 1.0)
	
	if diff == 0:
		balance_label.text = "Равновесие (0)  |  Победа: перевес 10 или 40 очков"
		balance_label.modulate = Color("#c4bcb0")
	elif diff > 0:
		var need = maxi(0, 10 - diff)
		if need == 0:
			balance_label.text = "ПОБЕДНЫЙ ПЕРЕВЕС (+%d)!" % diff
		else:
			balance_label.text = "Вы ведёте +%d (до перевеса 10: ещё %d)" % [diff, need]
		balance_label.modulate = Color("#ebe4d8")
	else:
		var lead = -diff
		var need = maxi(0, 10 - lead)
		if need == 0:
			balance_label.text = "ВРАГ ПЕРЕВЕСИЛ (-%d)!" % lead
		else:
			balance_label.text = "Враг впереди на %d (до поражения: %d)" % [lead, need]
		balance_label.modulate = Color("#b86b6b")

func _setup_timeline_styles() -> void:
	step_wait_style = StyleBoxFlat.new()
	step_wait_style.content_margin_left = 10
	step_wait_style.content_margin_top = 9
	step_wait_style.content_margin_right = 10
	step_wait_style.content_margin_bottom = 9
	step_wait_style.bg_color = Color("#131210", 0.92)
	step_wait_style.border_width_left = 1
	step_wait_style.border_width_top = 1
	step_wait_style.border_width_right = 1
	step_wait_style.border_width_bottom = 1
	step_wait_style.border_color = Color("#36322d")
	step_wait_style.corner_radius_top_left = 2
	step_wait_style.corner_radius_top_right = 2
	step_wait_style.corner_radius_bottom_left = 2
	step_wait_style.corner_radius_bottom_right = 2

	step_active_style = step_wait_style.duplicate()
	step_active_style.bg_color = Color("#1f1d19")
	step_active_style.border_width_left = 2
	step_active_style.border_width_top = 2
	step_active_style.border_width_right = 2
	step_active_style.border_width_bottom = 2
	step_active_style.border_color = Color("#d9ceb8")

	step_done_style = step_wait_style.duplicate()
	step_done_style.bg_color = Color("#0f0e0d", 0.65)
	step_done_style.border_color = Color("#24221e")

	step_combat_wait_style = step_wait_style.duplicate()
	step_combat_wait_style.bg_color = Color("#171111", 0.92)
	step_combat_wait_style.border_color = Color("#4a2d2d")

	step_combat_active_style = step_combat_wait_style.duplicate()
	step_combat_active_style.bg_color = Color("#261414")
	step_combat_active_style.border_width_left = 2
	step_combat_active_style.border_width_top = 2
	step_combat_active_style.border_width_right = 2
	step_combat_active_style.border_width_bottom = 2
	step_combat_active_style.border_color = Color("#a84a4a")
	step_combat_active_style.shadow_size = 6
	step_combat_active_style.shadow_color = Color("#ff6b6b", 0.4)

func _create_slots() -> void:
	for c in opp_slots_container.get_children():
		c.queue_free()
	for c in player_slots_container.get_children():
		c.queue_free()
	opp_slot_views.clear()
	player_slot_views.clear()
	
	for i in range(5):
		var sv = SLOT_VIEW_SCENE.instantiate() as SlotView
		opp_slots_container.add_child(sv)
		sv.setup(i, false)
		sv.slot_selected.connect(_on_slot_selected)
		sv.card_dropped.connect(_on_card_dropped_on_opp_slot)
		opp_slot_views.append(sv)
		
	for i in range(5):
		var sv = SLOT_VIEW_SCENE.instantiate() as SlotView
		player_slots_container.add_child(sv)
		sv.setup(i, true)
		sv.slot_selected.connect(_on_slot_selected)
		sv.sacrifice_clicked.connect(_on_sacrifice_clicked)
		sv.card_dropped.connect(_on_card_dropped_on_slot)
		player_slot_views.append(sv)

func _pop_resource_box(box: Control) -> void:
	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(1.12, 1.12)
	var tw = create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_game_state_updated(state: Dictionary) -> void:
	if not state.has("players"):
		return
	if not state.players.has(local_player_id):
		local_player_id = multiplayer.get_unique_id()
	if not state.players.has(local_player_id):
		local_player_id = 1
	if not state.players.has(local_player_id):
		return
	
	var my_data = state.players[local_player_id]
	var opp_id = _get_opponent_id(state, local_player_id)
	var opp_data = state.players.get(opp_id, {})
	
	var is_my_turn = (state.phase == "PLANNING" and state.active_player_id == local_player_id)
	var turn_in_cycle = state.get("turn_in_cycle", 1)
	var round_num = state.get("round", 1)
	
	if not is_my_turn and is_in_discard_mode:
		_exit_discard_mode()
	
	var my_score = my_data.get("score", 0)
	var opp_score = opp_data.get("score", 0)
	
	# 1. Верхняя шкала и оппонент
	if not opp_data.is_empty():
		opp_name_label.text = opp_data.get("name", "Оппонент")
		opp_score_label.text = "%d / 40" % opp_score
		opp_progress.max_value = 40
		opp_progress.value = clampi(opp_score, 0, 40)
		opp_mana_label.text = "Мана: %d" % opp_data.get("mana", 0)
		opp_souls_label.text = "Души: %d" % opp_data.get("souls", 0)
		opp_hand_label.text = "Рука: %d" % opp_data.get("hand", []).size()
		opp_deck_count.text = str(opp_data.get("deck", []).size())
		opp_graveyard_count.text = str(opp_data.get("graveyard_count", 0))
	
	my_name_label.text = my_data.get("name", "Вы")
	my_score_label.text = "%d / 40" % my_score
	my_progress.max_value = 40
	my_progress.value = clampi(my_score, 0, 40)
	_update_scale_widget(my_score, opp_score)
	
	# 2. Крупные ресурсы игрока (мана накапливается без лимита)
	var cur_mana = my_data.get("mana", 0)
	var cur_souls = my_data.get("souls", 0)
	
	my_mana_label.text = str(cur_mana)
	my_souls_label.text = str(cur_souls)
	
	if _last_mana != -1 and cur_mana > _last_mana:
		_pop_resource_box(mana_box)
	if _last_souls != -1 and cur_souls > _last_souls:
		_pop_resource_box(souls_box)
	_last_mana = cur_mana
	_last_souls = cur_souls
	
	player_deck_count.text = str(my_data.get("deck", []).size())
	player_graveyard_count.text = str(my_data.get("graveyard_count", 0))
	
	# 3. Правая панель: Таймлайн и обратный отсчет до боя
	round_title_label.text = "ЦИКЛ БОЯ #%d" % round_num
	
	var turns_left = 3 - turn_in_cycle
	if state.phase == "GAME_OVER":
		countdown_value_label.text = "МАТЧ ЗАВЕРШЁН"
		countdown_value_label.modulate = Color("#d4c8b0")
	elif state.phase == "BATTLE":
		countdown_value_label.text = "ИДЁТ СРАЖЕНИЕ!"
		countdown_value_label.modulate = Color("#b86b6b")
	elif turns_left > 1:
		countdown_value_label.text = "Осталось: %d хода до боя" % turns_left
		countdown_value_label.modulate = Color("#d6cfc4")
	elif turns_left == 1:
		countdown_value_label.text = "Остался: 1 ход до боя!"
		countdown_value_label.modulate = Color("#e8dfd1")
	else:
		countdown_value_label.text = "СЛЕДУЮЩИЙ ШАГ — БОЙ!"
		countdown_value_label.modulate = Color("#b86b6b")

	var d1 = "X" if turn_in_cycle >= 1 else " "
	var d2 = "X" if turn_in_cycle >= 2 else " "
	var d3 = "X" if turn_in_cycle >= 3 else " "
	cycle_progress_label.text = "[%s 1] -> [%s 2] -> [%s 3] -> БОЙ" % [d1, d2, d3]
	
	_update_turn_queue(state, turn_in_cycle)
	
	var has_discarded = my_data.get("has_discarded_this_turn", false)
	if not is_in_discard_mode:
		discard_mode_btn.disabled = not is_my_turn or has_discarded or my_data.get("hand", []).is_empty()
		if has_discarded:
			discard_mode_btn.text = "Заменено"
			discard_mode_btn.modulate = Color("#868e96")
		else:
			discard_mode_btn.text = "Замена карт (1 раз в ход)"
			discard_mode_btn.modulate = Color("#ced4da")
	
	if state.phase != "GAME_OVER":
		game_over_panel.visible = false
	if state.phase == "PLANNING":
		if _last_music_phase != "PLANNING":
			_last_music_phase = "PLANNING"
			AudioManager.play_music("battle", 1.0)
		if is_my_turn:
			turn_banner.text = "ВАШ ХОД (Ход %d из 3)" % turn_in_cycle
			turn_banner.modulate = Color("#ebe5dc")
			end_turn_btn.disabled = false
			end_turn_btn.text = "Завершить ход >>"
			end_turn_btn.modulate = Color("#ebe5dc")
		else:
			var opp_name = opp_data.get("name", "Оппонент")
			turn_banner.text = "Ход оппонента (%s) | %d из 3" % [opp_name, turn_in_cycle]
			turn_banner.modulate = Color("#8f877b")
			end_turn_btn.disabled = true
			end_turn_btn.text = "Ожидание хода..."
			end_turn_btn.modulate = Color("#6e675e")
	elif state.phase == "BATTLE":
		if _last_music_phase != "BATTLE":
			_last_music_phase = "BATTLE"
			_combat_count += 1
			AudioManager.play_sfx("combat_start", 0.02)
			if _combat_count % 3 == 0:
				AudioManager.next_music_track(1.4)
			else:
				AudioManager.play_music("combat", 0.6, true, "battle")
		turn_banner.text = "ФАЗА БОЯ! РАЗРЕШЕНИЕ СХВАТКИ"
		turn_banner.modulate = Color("#c97a7a")
		end_turn_btn.disabled = true
		end_turn_btn.text = "Идёт сражение..."
		end_turn_btn.modulate = Color("#a86565")
	elif state.phase == "GAME_OVER":
		if _last_music_phase != "GAME_OVER":
			_last_music_phase = "GAME_OVER"
			var winner_id = state.get("winner_id", 0)
			if winner_id == local_player_id:
				AudioManager.play_music("victory", 0.5, false)
			else:
				AudioManager.play_music("defeat", 0.5, false)
		turn_banner.text = "МАТЧ ОКОНЧЕН"
		turn_banner.modulate = Color("#f03e3e")
		end_turn_btn.disabled = true
		end_turn_btn.text = "Матч окончен"
		end_turn_btn.modulate = Color("#868e96")
		_show_game_over(state)
	
	# 4. Обновление существ на поле
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	var is_spell_targeting = is_targeting_slot and selected_card_for_play.get("card_type", "UNIT") == "SPELL"
	var st_mode = selected_card_for_play.get("spell_target", "NONE") if is_spell_targeting else ""
	var target_lbl = "Применить" if is_spell_targeting else "Поставить"

	if not opp_data.is_empty():
		var opp_board = opp_data.get("board", [])
		var opp_effs = opp_data.get("slot_effects", [])
		for i in range(5):
			var creature = opp_board[i] if i < opp_board.size() else null
			var eff_stats = gm.get_effective_stats(opp_id, i) if gm else {}
			var eff_tag = opp_effs[i] if i < opp_effs.size() else ""
			var opp_can_target = false
			if is_spell_targeting:
				if st_mode == "ENEMY_EMPTY" and creature == null:
					opp_can_target = true
				elif (st_mode == "ENEMY_CREATURE" or st_mode == "HAND_SACRIFICE") and creature != null:
					if selected_card_for_play.get("id", "") != "steal_weak" or eff_stats.get("hp", 99) <= 1:
						opp_can_target = true
			opp_slot_views[i].update_creature(creature, eff_stats, false, opp_can_target, eff_tag, target_lbl)
			
	var my_board = my_data.get("board", [])
	var my_effs = my_data.get("slot_effects", [])
	for i in range(5):
		var creature = my_board[i] if i < my_board.size() else null
		var eff_stats = gm.get_effective_stats(local_player_id, i) if gm else {}
		var eff_tag = my_effs[i] if i < my_effs.size() else ""
		var ally_can_target = false
		if is_targeting_slot:
			if not is_spell_targeting and creature == null:
				ally_can_target = true
			elif is_spell_targeting:
				if st_mode == "ALLY_SLOT" and creature != null:
					ally_can_target = true
				elif st_mode == "CASTLING" and creature != null and i != _pending_spell_first_slot:
					ally_can_target = true
				elif st_mode == "TELEPORT":
					if _pending_spell_first_slot == -1 and creature != null:
						ally_can_target = true
					elif _pending_spell_first_slot != -1 and creature == null:
						ally_can_target = true
		player_slot_views[i].update_creature(creature, eff_stats, is_my_turn and not is_in_discard_mode, ally_can_target, eff_tag, target_lbl)
		
	# 5. Обновление веера карт в руке
	_update_hand(my_data.get("hand", []), cur_mana, cur_souls, is_my_turn)

func _update_turn_queue(state: Dictionary, cur_turn: int) -> void:
	var starter_id = state.get("cycle_starter_id", state.get("p1_id", 1))
	var second_id = _get_opponent_id(state, starter_id)
	
	var starter_name = state.players.get(starter_id, {}).get("name", "Игрок 1")
	var second_name = state.players.get(second_id, {}).get("name", "Игрок 2")
	
	if starter_id == local_player_id:
		starter_name += " (Вы)"
	if second_id == local_player_id:
		second_name += " (Вы)"
		
	step1_title.text = "1. Ход: %s" % starter_name
	step2_title.text = "2. Ход: %s" % second_name
	step3_title.text = "3. Ход: %s" % starter_name
	
	var is_battle = (state.phase == "BATTLE")
	
	if is_battle or cur_turn > 1:
		step1_status.text = "Завершён"
		step1_status.modulate = Color("#6e675e")
		step1_panel.add_theme_stylebox_override("panel", step_done_style)
	elif cur_turn == 1:
		step1_status.text = "АКТИВЕН СЕЙЧАС"
		step1_status.modulate = Color("#ebe5dc")
		step1_panel.add_theme_stylebox_override("panel", step_active_style)
	else:
		step1_status.text = "Ожидание..."
		step1_status.modulate = Color("#8f877b")
		step1_panel.add_theme_stylebox_override("panel", step_wait_style)

	if is_battle or cur_turn > 2:
		step2_status.text = "Завершён"
		step2_status.modulate = Color("#6e675e")
		step2_panel.add_theme_stylebox_override("panel", step_done_style)
	elif cur_turn == 2:
		step2_status.text = "АКТИВЕН СЕЙЧАС"
		step2_status.modulate = Color("#ebe5dc")
		step2_panel.add_theme_stylebox_override("panel", step_active_style)
	else:
		step2_status.text = "Ожидание..."
		step2_status.modulate = Color("#8f877b")
		step2_panel.add_theme_stylebox_override("panel", step_wait_style)

	if is_battle:
		step3_status.text = "Завершён"
		step3_status.modulate = Color("#6e675e")
		step3_panel.add_theme_stylebox_override("panel", step_done_style)
	elif cur_turn == 3:
		step3_status.text = "АКТИВЕН СЕЙЧАС"
		step3_status.modulate = Color("#ebe5dc")
		step3_panel.add_theme_stylebox_override("panel", step_active_style)
	else:
		step3_status.text = "Ожидание..."
		step3_status.modulate = Color("#8f877b")
		step3_panel.add_theme_stylebox_override("panel", step_wait_style)

	if is_battle:
		combat_step_box.add_theme_stylebox_override("panel", step_combat_active_style)
	else:
		combat_step_box.add_theme_stylebox_override("panel", step_combat_wait_style)

# --- ВЕЕР КАРТ В РУКЕ ---
func _update_hand(hand_cards: Array, cur_mana: int, cur_souls: int, is_my_turn: bool) -> void:
	for c in hand_container.get_children():
		c.queue_free()
	hand_card_views.clear()
		
	for card in hand_cards:
		var affordable = _can_afford(card, cur_mana, cur_souls)
		var can_play = is_my_turn and not is_in_discard_mode and affordable
		var is_selected_discard = selected_discard_ids.has(card.inst_id)
		
		var cv = CARD_VIEW_SCENE.instantiate() as CardView
		cv.use_fan_hover = true
		hand_container.add_child(cv)
		cv.setup(card, can_play, is_in_discard_mode, is_selected_discard, affordable)
		cv.card_clicked.connect(_on_card_clicked)
		cv.discard_toggled.connect(_on_card_discard_toggled)
		cv.drag_started.connect(_on_card_drag_started)
		cv.drag_ended.connect(_on_card_drag_ended)
		hand_card_views.append(cv)
	
	_layout_hand_fan()
	_layout_hand_fan.call_deferred()

func _layout_hand_fan() -> void:
	var count = hand_card_views.size()
	if count == 0:
		return
	
	var area_w = hand_container.size.x
	var area_h = hand_container.size.y
	if area_w <= 10.0:
		area_w = 1480.0
	if area_h <= 10.0:
		area_h = 335.0
	
	var card_w = 204.0
	var card_h = 286.0
	
	var max_step = 210.0
	var step_x = max_step
	if count > 1:
		step_x = minf(max_step, (area_w - card_w - 40.0) / float(count - 1))
	
	var center_x = area_w * 0.5
	var max_t = maxf(1.0, float(maxi(0, count - 1)) * 0.5)
	var sag_scale = minf(3.0, 28.0 / (max_t * max_t))
	var max_sag = max_t * max_t * sag_scale if count > 1 else 0.0
	var base_y = clampf(area_h - card_h - max_sag - 14.0, 6.0, maxf(10.0, area_h - card_h - 14.0))
	var rot_step = minf(2.2, 11.0 / max_t)
	
	for i in range(count):
		var cv = hand_card_views[i]
		if not is_instance_valid(cv):
			continue
		var t = float(i) - float(count - 1) * 0.5
		var pos_x = center_x + t * step_x - card_w * 0.5
		var playable_lift = -10.0 if cv.is_playable else 0.0
		var pos_y = base_y + absf(t) * absf(t) * sag_scale + playable_lift
		var rot_deg = t * rot_step
		cv.set_fan_pose(Vector2(pos_x, pos_y), rot_deg, i)

# Пошаговая визуализация ударов и урона
func _on_combat_fx_requested(slot_idx: int, clash_data: Dictionary) -> void:
	if slot_idx < 0 or slot_idx >= 5:
		return
	
	var p_slot = player_slot_views[slot_idx]
	var o_slot = opp_slot_views[slot_idx]
	
	p_slot.set_combat_focus(true)
	o_slot.set_combat_focus(true)
	
	var is_p1 = (local_player_id == 1)
	
	if clash_data.has_c1 and clash_data.has_c2:
		AudioManager.play_sfx("attack", 0.06)
		AudioManager.play_sfx("hit", 0.08)
		p_slot.play_attack_anim(true)
		o_slot.play_attack_anim(false)
		p_slot.play_hit_anim()
		o_slot.play_hit_anim()
		
		var my_dmg = clash_data.c1_dmg if is_p1 else clash_data.c2_dmg
		var opp_dmg = clash_data.c2_dmg if is_p1 else clash_data.c1_dmg
		
		_spawn_floating_text("-%d" % opp_dmg, Color("#ff6b6b"), o_slot.global_position + Vector2(92, 36))
		_spawn_floating_text("-%d" % my_dmg, Color("#ff6b6b"), p_slot.global_position + Vector2(92, 36))
		
		var my_died = clash_data.c1_died if is_p1 else clash_data.c2_died
		var opp_died = clash_data.c2_died if is_p1 else clash_data.c1_died
		if my_died or opp_died:
			AudioManager.play_sfx("death", 0.06)
		
		if my_died:
			_spawn_floating_text("ПАЛ! (+1 Душа)", Color("#38d9a9"), p_slot.global_position + Vector2(92, 95))
		if opp_died:
			_spawn_floating_text("ПАЛ! (+1 Душа)", Color("#38d9a9"), o_slot.global_position + Vector2(92, 95))
			
	elif (is_p1 and clash_data.direct_p1_dmg > 0) or (not is_p1 and clash_data.direct_p2_dmg > 0):
		var dmg = clash_data.direct_p1_dmg if is_p1 else clash_data.direct_p2_dmg
		AudioManager.play_sfx("attack", 0.06)
		AudioManager.play_sfx("direct_hit", 0.05, 0.0, 0, "hit")
		p_slot.play_attack_anim(true)
		_spawn_floating_text("+%d Шкала (Прямой удар)!" % dmg, Color("#ffd43b"), my_score_label.global_position + Vector2(20, 20), 1.35)
		
	elif (is_p1 and clash_data.direct_p2_dmg > 0) or (not is_p1 and clash_data.direct_p1_dmg > 0):
		var dmg = clash_data.direct_p2_dmg if is_p1 else clash_data.direct_p1_dmg
		AudioManager.play_sfx("attack", 0.06)
		AudioManager.play_sfx("direct_hit", 0.05, 0.0, 0, "hit")
		o_slot.play_attack_anim(false)
		_spawn_floating_text("+%d Враг бьёт по вам!" % dmg, Color("#ff6b6b"), opp_score_label.global_position + Vector2(-20, 20), 1.35)
	
	await get_tree().create_timer(0.75).timeout
	p_slot.set_combat_focus(false)
	o_slot.set_combat_focus(false)

func _on_draw_card_fx_requested(player_id: int, card_name: String) -> void:
	AudioManager.play_sfx("card_draw", 0.05, 0.0, 50)
	if player_id == local_player_id:
		var deck_pos = $CenterArena/PlayerBoardArea/PlayerDeck.global_position + Vector2(58, 30)
		_spawn_floating_text("+1 карта: %s" % card_name, Color("#4dabf7"), deck_pos)
	else:
		var deck_pos = $CenterArena/OpponentBoardArea/OppDeck.global_position + Vector2(58, 30)
		_spawn_floating_text("+1 карта: Оппонент", Color("#ffd43b"), deck_pos, 1.25)

func _on_summon_fx_requested(player_id: int, slot_idx: int, card_name: String, extra_text: String) -> void:
	if slot_idx < 0 or slot_idx >= 5:
		return
	AudioManager.play_sfx("summon", 0.05)
	var is_mine = (player_id == local_player_id)
	var slot = player_slot_views[slot_idx] if is_mine else opp_slot_views[slot_idx]
	slot.play_summon_anim()
	
	var prefix = "Призыв: " if is_mine else "Выставлен: "
	var col = Color("#38d9a9") if is_mine else Color("#ffd43b")
	var label_txt = prefix + card_name
	if extra_text != "":
		label_txt += " (%s)" % extra_text
	_spawn_floating_text(label_txt, col, slot.global_position + Vector2(102, 24), 1.35)
	
	if extra_text.begins_with("-2 "):
		AudioManager.play_sfx("hit", 0.08)
		var target_slot = opp_slot_views[slot_idx] if is_mine else player_slot_views[slot_idx]
		target_slot.play_hit_anim()
		_spawn_floating_text("-2", Color("#ff6b6b"), target_slot.global_position + Vector2(102, 50), 1.1)

func _on_sacrifice_fx_requested(player_id: int, slot_idx: int, card_name: String, souls_gain: int) -> void:
	if slot_idx < 0 or slot_idx >= 5:
		return
	AudioManager.play_sfx("sacrifice", 0.05)
	var is_mine = (player_id == local_player_id)
	var slot = player_slot_views[slot_idx] if is_mine else opp_slot_views[slot_idx]
	var souls_lbl = my_souls_label if is_mine else opp_souls_label
	
	slot.play_sacrifice_anim()
	_spawn_floating_text("ЖЕРТВА: %s!" % card_name, Color("#ff4d6d"), slot.global_position + Vector2(102, 58), 1.35)
	_spawn_floating_text("+%d душ!" % souls_gain, Color("#b197fc"), souls_lbl.global_position + Vector2(20, -10), 1.35)

func _on_action_banner_requested(_player_id: int, txt: String, accent_color: Color) -> void:
	action_banner.text = txt
	action_banner.modulate = accent_color
	action_banner.pivot_offset = action_banner.size * 0.5
	action_banner.scale = Vector2(1.06, 1.06)
	var tw = create_tween()
	tw.tween_property(action_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _spawn_floating_text(txt: String, color: Color, pos: Vector2, duration: float = 1.15) -> void:
	var ft = FLOATING_TEXT_SCENE.instantiate() as FloatingText
	add_child(ft)
	ft.setup(txt, color, pos, duration)

func _can_afford(card: Dictionary, mana: int, souls: int) -> bool:
	var mode = card.get("pay_mode", "MANA")
	var m = card.get("mana_cost", 0)
	var s = card.get("soul_cost", 0)
	
	if mode == "MANA":
		return mana >= m
	elif mode == "SOULS":
		return souls >= s
	elif mode == "AND":
		return mana >= m and souls >= s
	elif mode == "OR":
		return mana >= m or souls >= s
	return false

# --- РЕЖИМ СБРОСА КАРТ ---
func _on_discard_mode_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	is_in_discard_mode = true
	selected_discard_ids.clear()
	discard_bar.visible = true
	buttons_row_visible(false)
	discard_info_label.text = "Выберите карты для сброса (0)"
	confirm_discard_btn.disabled = true
	
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if gm:
		_on_game_state_updated(gm.game_state)

func _exit_discard_mode() -> void:
	is_in_discard_mode = false
	selected_discard_ids.clear()
	discard_bar.visible = false
	buttons_row_visible(true)
	
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if gm:
		_on_game_state_updated(gm.game_state)

func buttons_row_visible(v: bool) -> void:
	end_turn_btn.visible = v
	discard_mode_btn.visible = v

func _on_card_discard_toggled(card_inst_id: int, is_selected: bool) -> void:
	if is_selected:
		if not selected_discard_ids.has(card_inst_id):
			selected_discard_ids.append(card_inst_id)
	else:
		selected_discard_ids.erase(card_inst_id)
	
	discard_info_label.text = "Выбрано для замены: %d карт" % selected_discard_ids.size()
	confirm_discard_btn.disabled = selected_discard_ids.is_empty()

func _send_gm(method: String, args: Array = []) -> void:
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if not gm:
		return
	if gm.is_ai_mode:
		gm.callv(method, args)
	else:
		match args.size():
			0: gm.rpc_id(1, method)
			1: gm.rpc_id(1, method, args[0])
			2: gm.rpc_id(1, method, args[0], args[1])
			3: gm.rpc_id(1, method, args[0], args[1], args[2])

func _on_confirm_discard_pressed() -> void:
	if selected_discard_ids.is_empty():
		return
	AudioManager.play_sfx("card_discard", 0.05)
	_send_gm("rpc_request_discard_cards", [selected_discard_ids])
	_exit_discard_mode()

# --- ПЕРЕТАСКИВАНИЕ, ВЫБОР И РОЗЫГРЫШ КАРТЫ ---
func _on_card_drag_started(card_data: Dictionary) -> void:
	if is_targeting_slot:
		is_targeting_slot = false
		target_hint_label.visible = false
	pay_dialog.visible = false
	pending_drop_slot_idx = -1
	for sv in player_slot_views:
		sv.set_drag_highlight(true, card_data)
	for sv in opp_slot_views:
		sv.set_drag_highlight(true, card_data)

func _on_card_drag_ended() -> void:
	for sv in player_slot_views:
		sv.set_drag_highlight(false)
	for sv in opp_slot_views:
		sv.set_drag_highlight(false)

func _on_card_dropped_on_slot(slot_idx: int, card_data: Dictionary) -> void:
	_handle_slot_drop(slot_idx, card_data, player_slot_views)

func _on_card_dropped_on_opp_slot(slot_idx: int, card_data: Dictionary) -> void:
	_handle_slot_drop(slot_idx, card_data, opp_slot_views)

func _handle_slot_drop(slot_idx: int, card_data: Dictionary, slot_list: Array[SlotView]) -> void:
	_on_card_drag_ended()
	if is_in_discard_mode:
		return
	
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if not gm or not gm.game_state.players.has(local_player_id):
		return
	var state = gm.game_state
	if state.get("phase") != "PLANNING" or state.get("active_player_id") != local_player_id:
		return
	
	if slot_idx < 0 or slot_idx >= slot_list.size() or not slot_list[slot_idx].is_valid_card_target(card_data):
		return
	var p = state.players[local_player_id]
	if not _can_afford(card_data, p.mana, p.souls):
		return
	
	selected_card_for_play = card_data
	pending_drop_slot_idx = slot_idx
	
	var mode = card_data.get("pay_mode", "MANA")
	var m = card_data.get("mana_cost", 0)
	var s = card_data.get("soul_cost", 0)
	
	if mode == "OR":
		var can_mana = p.mana >= m
		var can_souls = p.souls >= s
		if can_mana and can_souls:
			pay_dialog_label.text = "Как оплатить карту «%s»?" % card_data.name
			pay_mana_btn.text = "Маной (%d)" % m
			pay_souls_btn.text = "Душами (%d)" % s
			pay_dialog.visible = true
			return
		elif can_mana:
			_confirm_payment("MANA")
		elif can_souls:
			_confirm_payment("SOULS")
	else:
		_confirm_payment(mode)

func _on_card_clicked(card_data: Dictionary) -> void:
	if is_in_discard_mode:
		return
	
	pending_drop_slot_idx = -1
	selected_card_for_play = card_data
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if not gm or not gm.game_state.players.has(local_player_id):
		return
	
	var p = gm.game_state.players[local_player_id]
	var cur_mana = p.mana
	var cur_souls = p.souls
	var mode = card_data.get("pay_mode", "MANA")
	var m = card_data.get("mana_cost", 0)
	var s = card_data.get("soul_cost", 0)
	
	if mode == "OR":
		var can_mana = cur_mana >= m
		var can_souls = cur_souls >= s
		
		if can_mana and can_souls:
			pay_dialog_label.text = "Как оплатить карту «%s»?" % card_data.name
			pay_mana_btn.text = "Маной (%d)" % m
			pay_souls_btn.text = "Душами (%d)" % s
			pay_dialog.visible = true
			return
		elif can_mana:
			_confirm_payment("MANA")
		elif can_souls:
			_confirm_payment("SOULS")
	else:
		_confirm_payment(mode)

func _confirm_payment(choice: String) -> void:
	pay_dialog.visible = false
	selected_payment_mode = choice
	var st = selected_card_for_play.get("spell_target", "NONE")
	var is_spell = (selected_card_for_play.get("card_type", "UNIT") == "SPELL")
	
	if pending_drop_slot_idx != -1 and not selected_card_for_play.is_empty():
		var card_id = selected_card_for_play.inst_id
		var drop_slot = pending_drop_slot_idx
		pending_drop_slot_idx = -1
		if not is_spell or st in ["ALLY_SLOT", "ENEMY_EMPTY", "ENEMY_CREATURE"]:
			_cancel_selection()
			_send_gm("rpc_request_play_card", [card_id, drop_slot, choice])
			return
		elif st in ["CASTLING", "TELEPORT"]:
			_pending_spell_first_slot = drop_slot
			is_targeting_slot = true
			target_hint_label.text = "Выберите 2-е существо для Рокировки" if st == "CASTLING" else "Выберите пустую ячейку для Телепортации"
			target_hint_label.visible = true
			var gm_d = get_node_or_null("/root/Main/GameManager") as GameManager
			if gm_d:
				_on_game_state_updated(gm_d.game_state)
			return
	
	if is_spell:
		if st == "NONE":
			var cid = selected_card_for_play.inst_id
			_cancel_selection()
			_send_gm("rpc_request_play_card", [cid, 0, choice])
			return
		elif st in ["GRIMOIRE_PAGE", "GRIMOIRE_FULL", "RESURRECT_ZOMBIE", "HAND_SACRIFICE", "BOARD_SACRIFICE", "SOUL_SPLIT"]:
			_open_spell_choice_modal(st)
			return
		elif st in ["CASTLING", "TELEPORT"]:
			is_targeting_slot = true
			_pending_spell_first_slot = -1
			target_hint_label.text = "Выберите 1-е существо для «%s»" % selected_card_for_play.name
			target_hint_label.visible = true
		else:
			is_targeting_slot = true
			if st == "ALLY_SLOT":
				target_hint_label.text = "Выберите ваше существо для «%s»" % selected_card_for_play.name
			elif st == "ENEMY_EMPTY":
				target_hint_label.text = "Выберите пустой слот врага для «%s»" % selected_card_for_play.name
			else:
				target_hint_label.text = "Выберите существо врага для «%s»" % selected_card_for_play.name
			target_hint_label.visible = true
	else:
		is_targeting_slot = true
		target_hint_label.text = "Выберите пустой слот на вашем поле для карты «%s»" % selected_card_for_play.name
		target_hint_label.visible = true
	
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if gm:
		_on_game_state_updated(gm.game_state)

func _open_spell_choice_modal(st: String) -> void:
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if not gm or not gm.game_state.players.has(local_player_id):
		_cancel_selection()
		return
	var p = gm.game_state.players[local_player_id]
	var opp = gm.game_state.players.get(_get_opponent_id(gm.game_state, local_player_id), {})
	var items: Array = []
	
	if st == "GRIMOIRE_PAGE":
		var deck: Array = p.get("deck", [])
		for i in range(mini(5, deck.size())):
			items.append({ "data": CardDatabase.get_card(deck[i]), "payload": i })
		if items.is_empty():
			_on_action_banner_requested(local_player_id, "Колода пуста!", Color("#ff6b6b"))
			_cancel_selection()
			return
		_card_modal.open_choice(st, "СТРАНИЦА ГРИМУАРА", "Выберите до 2 карт из 5 верхних в колоде", items, 1, mini(2, items.size()))
	elif st == "GRIMOIRE_FULL":
		var deck: Array = p.get("deck", [])
		for i in range(deck.size()):
			items.append({ "data": CardDatabase.get_card(deck[i]), "payload": i })
		if items.is_empty():
			_on_action_banner_requested(local_player_id, "Колода пуста!", Color("#ff6b6b"))
			_cancel_selection()
			return
		_card_modal.open_choice(st, "ГРИМУАР ПРИЗЫВА", "Выберите любую 1 карту из вашей колоды", items, 1, 1)
	elif st == "RESURRECT_ZOMBIE":
		var graves: Array = p.get("graveyard_cards", [])
		var max_afford = int(int(p.get("souls", 0)) / 2.0)
		for i in range(graves.size()):
			var tpl = CardDatabase.get_card(graves[i])
			if tpl.get("category", "") == "Зомби":
				items.append({ "data": tpl, "payload": i })
		if items.is_empty() or max_afford <= 0:
			_on_action_banner_requested(local_player_id, "Нет зомби в склепе или не хватает 2 душ!", Color("#ff6b6b"))
			_cancel_selection()
			return
		_card_modal.open_choice(st, "РИТУАЛ ВОСКРЕШЕНИЯ", "Выберите зомби из склепа (2 души за каждого)", items, 1, mini(max_afford, items.size()))
	elif st == "HAND_SACRIFICE":
		var has_enemy = false
		for ec in opp.get("board", []):
			if ec != null:
				has_enemy = true
				break
		if not has_enemy:
			_on_action_banner_requested(local_player_id, "На столе врага нет существ для удара!", Color("#ff6b6b"))
			_cancel_selection()
			return
		for hc in p.get("hand", []):
			if hc.inst_id != selected_card_for_play.inst_id:
				items.append({ "data": hc, "payload": hc.inst_id })
		if items.is_empty():
			_on_action_banner_requested(local_player_id, "В руке нет других карт для жертвы!", Color("#ff6b6b"))
			_cancel_selection()
			return
		_card_modal.open_choice(st, "КРОВАВЫЙ ДАР", "Сбросьте карты из руки для усиления урона (1->1, 2->3, 3->6, 4->10)", items, 1, items.size())
	elif st == "BOARD_SACRIFICE":
		var board: Array = p.get("board", [])
		for i in range(board.size()):
			if board[i] != null:
				items.append({ "data": board[i], "payload": i })
		if items.is_empty():
			_on_action_banner_requested(local_player_id, "На вашем столе нет существ для жертвы!", Color("#ff6b6b"))
			_cancel_selection()
			return
		_card_modal.open_choice(st, "ЖАТВА ДУШ", "Выберите существ на столе (+2 души и +1.5 карты за каждого)", items, 1, items.size())
	elif st == "SOUL_SPLIT":
		for hc in p.get("hand", []):
			if hc.inst_id != selected_card_for_play.inst_id and hc.get("card_type", "UNIT") == "UNIT" and not hc.get("is_split", false):
				items.append({ "data": hc, "payload": hc.inst_id })
		if items.is_empty():
			_on_action_banner_requested(local_player_id, "Нет подходящих существ в руке для разделения!", Color("#ff6b6b"))
			_cancel_selection()
			return
		_card_modal.open_choice(st, "РАЗДЕЛЕНИЕ ДУШИ", "Выберите существо в руке для деления на 2 осколка (статы /2)", items, 1, 1)

func _on_modal_selection_confirmed(mode: String, payloads: Array) -> void:
	if selected_card_for_play.is_empty():
		_cancel_selection()
		return
	var card_id = selected_card_for_play.inst_id
	var pay_choice = selected_payment_mode
	if mode == "HAND_SACRIFICE":
		_pending_spell_payload = { "discard_ids": payloads }
		is_targeting_slot = true
		var dmg = int(payloads.size() * (payloads.size() + 1) / 2)
		target_hint_label.text = "Выберите существо врага для удара на %d урона!" % dmg
		target_hint_label.visible = true
		var gm = get_node_or_null("/root/Main/GameManager") as GameManager
		if gm:
			_on_game_state_updated(gm.game_state)
		return
	var payload := {}
	if mode == "GRIMOIRE_PAGE":
		payload = { "picks": payloads }
	elif mode == "GRIMOIRE_FULL":
		payload = { "pick": payloads[0] }
	elif mode == "RESURRECT_ZOMBIE":
		payload = { "grave_indices": payloads }
	elif mode == "BOARD_SACRIFICE":
		payload = { "slots": payloads }
	elif mode == "SOUL_SPLIT":
		payload = { "hand_inst_id": payloads[0] }
	_cancel_selection()
	_send_gm("rpc_request_play_spell_choice", [card_id, pay_choice, payload])

func _cancel_selection() -> void:
	pay_dialog.visible = false
	if _card_modal:
		_card_modal.visible = false
	selected_card_for_play = {}
	selected_payment_mode = ""
	is_targeting_slot = false
	pending_drop_slot_idx = -1
	_pending_spell_first_slot = -1
	_pending_spell_payload = {}
	target_hint_label.visible = false
	
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	if gm:
		_on_game_state_updated(gm.game_state)

func _on_slot_selected(slot_idx: int) -> void:
	if not is_targeting_slot or selected_card_for_play.is_empty():
		return
	var card_id = selected_card_for_play.inst_id
	var pay_choice = selected_payment_mode
	var st = selected_card_for_play.get("spell_target", "NONE")
	var is_spell = (selected_card_for_play.get("card_type", "UNIT") == "SPELL")
	
	if is_spell and st in ["CASTLING", "TELEPORT"]:
		if _pending_spell_first_slot == -1:
			_pending_spell_first_slot = slot_idx
			target_hint_label.text = "Выберите 2-е существо для Рокировки" if st == "CASTLING" else "Выберите пустую ячейку для Телепортации"
			var gm = get_node_or_null("/root/Main/GameManager") as GameManager
			if gm:
				_on_game_state_updated(gm.game_state)
			return
		var first_slot = _pending_spell_first_slot
		_cancel_selection()
		_send_gm("rpc_request_play_spell_slots", [card_id, [first_slot, slot_idx], pay_choice])
		return
	elif is_spell and st == "HAND_SACRIFICE":
		var payload = _pending_spell_payload.duplicate()
		payload["target_slot"] = slot_idx
		_cancel_selection()
		_send_gm("rpc_request_play_spell_choice", [card_id, pay_choice, payload])
		return
	
	_cancel_selection()
	_send_gm("rpc_request_play_card", [card_id, slot_idx, pay_choice])

func _on_sacrifice_clicked(slot_idx: int) -> void:
	_send_gm("rpc_request_sacrifice", [slot_idx])

func _on_end_turn_pressed() -> void:
	AudioManager.play_sfx("turn_end", 0.03)
	_cancel_selection()
	_exit_discard_mode()
	_send_gm("rpc_request_end_turn", [])

func _show_game_over(state: Dictionary) -> void:
	pay_dialog.visible = false
	if _card_modal:
		_card_modal.visible = false
	selected_card_for_play = {}
	selected_payment_mode = ""
	is_targeting_slot = false
	pending_drop_slot_idx = -1
	_pending_spell_first_slot = -1
	_pending_spell_payload = {}
	target_hint_label.visible = false
	is_in_discard_mode = false
	selected_discard_ids.clear()
	discard_bar.visible = false
	buttons_row_visible(true)
	_on_card_drag_ended()
	
	game_over_panel.visible = true
	var winner_id = state.get("winner_id", 0)
	var win_reason = state.get("win_reason", "")
	var my_score = state.players[local_player_id].score
	var opp_id = _get_opponent_id(state, local_player_id)
	var opp_score = state.players.get(opp_id, {}).get("score", 0)
	
	if winner_id == local_player_id:
		game_over_title.text = "ПОБЕДА НЕКРОМАНТА!"
		game_over_title.modulate = Color("#ffd43b")
		game_over_details.text = "%s\nИтоговый счёт: %d против %d" % [win_reason, my_score, opp_score]
	elif winner_id == -1:
		game_over_title.text = "НИЧЬЯ!"
		game_over_title.modulate = Color("#adb5bd")
		game_over_details.text = "%s\nИтоговый счёт: %d - %d" % [win_reason, my_score, opp_score]
	else:
		game_over_title.text = "ПОРАЖЕНИЕ"
		game_over_title.modulate = Color("#e03131")
		game_over_details.text = "%s\nИтоговый счёт: %d против %d" % [win_reason, my_score, opp_score]
	
	restart_btn.visible = NetworkManager.is_host or gm_is_ai()

func gm_is_ai() -> bool:
	var gm = get_node_or_null("/root/Main/GameManager") as GameManager
	return gm.is_ai_mode if gm else false

func _on_restart_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	game_over_panel.visible = false
	_last_mana = -1
	_last_souls = -1
	_last_music_phase = ""
	_combat_count = 0
	var gm = get_node_or_null("/root/Main/GameManager")
	if gm:
		if gm_is_ai():
			gm.rpc_request_restart()
		else:
			gm.rpc_id(1, "rpc_request_restart")

func _on_exit_to_lobby_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	AudioManager.play_music("menu", 1.0)
	if not gm_is_ai():
		NetworkManager.disconnect_game()
	leave_to_lobby_requested.emit()

func _get_opponent_id(state: Dictionary, my_id: int) -> int:
	if my_id == state.get("p1_id", 1):
		return state.get("p2_id", 0)
	return state.get("p1_id", 1)
