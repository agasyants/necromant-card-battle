class_name SlotView
extends PanelContainer

signal slot_selected(slot_idx: int)
signal sacrifice_clicked(slot_idx: int)
signal card_dropped(slot_idx: int, card_data: Dictionary)

@onready var title_label: Label = $Margin/VBox/TitleLabel
@onready var art_frame: PanelContainer = $Margin/VBox/ArtFrame
@onready var art_texture: TextureRect = $Margin/VBox/ArtFrame/ArtTexture
@onready var category_label: Label = $Margin/VBox/CategoryLabel
@onready var desc_label: Label = $Margin/VBox/DescLabel
@onready var stats_row: HBoxContainer = $Margin/VBox/StatsRow
@onready var atk_label: Label = $Margin/VBox/StatsRow/AtkLabel
@onready var hp_label: Label = $Margin/VBox/StatsRow/HpLabel
@onready var action_btn: Button = $Margin/VBox/ActionButton

const ICON_SOUL = preload("res://assets/icons/soul.png")

var slot_index: int = 0
var is_player_slot: bool = true
var creature_data: Variant = null
var _is_drag_highlighted: bool = false
var _is_drag_hovered: bool = false
var _is_sacrificing: bool = false
var _anim_tween: Tween = null

var empty_style: StyleBoxFlat
var occupied_style: StyleBoxFlat
var opponent_style: StyleBoxFlat
var combat_focus_style: StyleBoxFlat
var summon_focus_style: StyleBoxFlat
var sacrifice_focus_style: StyleBoxFlat
var drop_target_style: StyleBoxFlat
var drop_hover_style: StyleBoxFlat

func _ready() -> void:
	custom_minimum_size = Vector2(205, 236)
	_set_children_mouse_ignore($Margin)
	action_btn.pressed.connect(_on_action_pressed)
	_setup_styles()

func _set_children_mouse_ignore(node: Node) -> void:
	for child in node.get_children():
		if child == action_btn:
			continue
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_children_mouse_ignore(child)

func _process(_delta: float) -> void:
	if _is_drag_hovered:
		if not get_global_rect().has_point(get_global_mouse_position()):
			_is_drag_hovered = false
			_refresh_empty_style()

func _setup_styles() -> void:
	empty_style = StyleBoxFlat.new()
	empty_style.bg_color = Color("#110e17", 0.7)
	empty_style.border_width_left = 1
	empty_style.border_width_top = 1
	empty_style.border_width_right = 1
	empty_style.border_width_bottom = 1
	empty_style.border_color = Color("#2d243b")
	empty_style.corner_radius_top_left = 6
	empty_style.corner_radius_top_right = 6
	empty_style.corner_radius_bottom_left = 6
	empty_style.corner_radius_bottom_right = 6
	
	occupied_style = empty_style.duplicate()
	occupied_style.bg_color = Color("#1a1526")
	occupied_style.border_color = Color("#5c7cfa")
	occupied_style.border_width_left = 2
	occupied_style.border_width_top = 2
	occupied_style.border_width_right = 2
	occupied_style.border_width_bottom = 2
	
	opponent_style = empty_style.duplicate()
	opponent_style.bg_color = Color("#211417")
	opponent_style.border_color = Color("#e03131")
	opponent_style.border_width_left = 2
	opponent_style.border_width_top = 2
	opponent_style.border_width_right = 2
	opponent_style.border_width_bottom = 2
	
	combat_focus_style = occupied_style.duplicate()
	combat_focus_style.border_color = Color("#ffd43b")
	combat_focus_style.border_width_left = 3
	combat_focus_style.border_width_top = 3
	combat_focus_style.border_width_right = 3
	combat_focus_style.border_width_bottom = 3
	
	summon_focus_style = empty_style.duplicate()
	summon_focus_style.bg_color = Color("#162630")
	summon_focus_style.border_color = Color("#38d9a9")
	summon_focus_style.border_width_left = 3
	summon_focus_style.border_width_top = 3
	summon_focus_style.border_width_right = 3
	summon_focus_style.border_width_bottom = 3
	summon_focus_style.shadow_size = 10
	summon_focus_style.shadow_color = Color("#38d9a9", 0.55)
	
	sacrifice_focus_style = empty_style.duplicate()
	sacrifice_focus_style.bg_color = Color("#36101c")
	sacrifice_focus_style.border_color = Color("#ff4d6d")
	sacrifice_focus_style.border_width_left = 3
	sacrifice_focus_style.border_width_top = 3
	sacrifice_focus_style.border_width_right = 3
	sacrifice_focus_style.border_width_bottom = 3
	sacrifice_focus_style.shadow_size = 12
	sacrifice_focus_style.shadow_color = Color("#ff4d6d", 0.65)
	
	drop_target_style = empty_style.duplicate()
	drop_target_style.bg_color = Color("#102221", 0.88)
	drop_target_style.border_color = Color("#38d9a9")
	drop_target_style.border_width_left = 2
	drop_target_style.border_width_top = 2
	drop_target_style.border_width_right = 2
	drop_target_style.border_width_bottom = 2
	
	drop_hover_style = empty_style.duplicate()
	drop_hover_style.bg_color = Color("#183830", 0.96)
	drop_hover_style.border_color = Color("#ffd43b")
	drop_hover_style.border_width_left = 3
	drop_hover_style.border_width_top = 3
	drop_hover_style.border_width_right = 3
	drop_hover_style.border_width_bottom = 3
	drop_hover_style.shadow_size = 8
	drop_hover_style.shadow_color = Color("#38d9a9", 0.45)
	
	add_theme_stylebox_override("panel", empty_style)

func setup(idx: int, for_player: bool) -> void:
	slot_index = idx
	is_player_slot = for_player

func set_drag_highlight(active: bool) -> void:
	_is_drag_highlighted = active and is_player_slot and creature_data == null
	if not active:
		_is_drag_hovered = false
	if creature_data == null:
		_refresh_empty_style()

func _refresh_empty_style() -> void:
	if creature_data != null:
		return
	if _is_drag_hovered:
		add_theme_stylebox_override("panel", drop_hover_style)
	elif _is_drag_highlighted:
		add_theme_stylebox_override("panel", drop_target_style)
	else:
		add_theme_stylebox_override("panel", empty_style)

func _reset_visual_transform() -> void:
	if _anim_tween and _anim_tween.is_valid():
		_anim_tween.kill()
		_anim_tween = null
	scale = Vector2.ONE
	modulate = Color.WHITE
	z_index = 0

func update_creature(creature: Variant, eff_stats: Dictionary, is_my_turn: bool, is_targeting: bool) -> void:
	creature_data = creature
	
	if creature == null:
		_is_sacrificing = false
		_reset_visual_transform()
		title_label.text = "Слот %d" % (slot_index + 1)
		title_label.modulate = Color("#6c757d")
		art_frame.visible = false
		art_texture.texture = null
		category_label.text = ""
		desc_label.text = ""
		stats_row.visible = false
		_refresh_empty_style()
		
		if is_player_slot and is_targeting:
			action_btn.visible = true
			action_btn.icon = null
			action_btn.text = "Выбрать слот"
			action_btn.modulate = Color("#38d9a9")
			action_btn.disabled = false
		else:
			action_btn.visible = false
	else:
		if not _is_sacrificing:
			modulate = Color.WHITE
			scale = Vector2.ONE
		_is_drag_highlighted = false
		_is_drag_hovered = false
		title_label.text = creature.name
		title_label.modulate = Color.WHITE
		category_label.text = creature.category
		desc_label.text = creature.desc
		
		var cid = str(creature.get("card_id", creature.get("id", "")))
		var tex = CardView._load_art_texture("res://assets/cards/%s.png" % cid) if cid != "" else null
		if tex:
			art_texture.texture = tex
			art_frame.visible = true
		else:
			art_texture.texture = null
			art_frame.visible = false
		
		var atk = eff_stats.get("atk", creature.base_atk)
		var hp = eff_stats.get("hp", creature.current_hp)
		stats_row.visible = true
		atk_label.text = str(atk)
		hp_label.text = str(hp)
		atk_label.modulate = Color("#51cf66") if atk > creature.base_atk else Color.WHITE
		hp_label.modulate = Color("#51cf66") if hp > creature.current_hp else Color.WHITE
		
		if is_player_slot:
			add_theme_stylebox_override("panel", occupied_style)
			if is_my_turn and not _is_sacrificing:
				action_btn.visible = true
				action_btn.icon = ICON_SOUL
				action_btn.text = "В жертву"
				action_btn.modulate = Color("#ff8787")
				action_btn.disabled = false
			else:
				action_btn.visible = false
		else:
			add_theme_stylebox_override("panel", opponent_style)
			action_btn.visible = false

# --- АНИМАЦИЯ ВЫСТАВЛЕНИЯ (ПРИЗЫВА) КАРТЫ ---
func play_summon_anim() -> void:
	_is_sacrificing = false
	_reset_visual_transform()
	pivot_offset = size * 0.5
	z_index = 20
	add_theme_stylebox_override("panel", summon_focus_style)
	
	scale = Vector2(1.28, 1.28)
	modulate = Color(1.35, 1.75, 1.65, 0.25)
	
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(self, "modulate", Color(1.15, 1.25, 1.2, 1.0), 0.25)
	_anim_tween.chain().tween_interval(0.32)
	_anim_tween.chain().tween_property(self, "modulate", Color.WHITE, 0.25)
	_anim_tween.chain().tween_callback(func():
		z_index = 0
		if creature_data != null:
			add_theme_stylebox_override("panel", occupied_style if is_player_slot else opponent_style)
	)

# --- ДЛИННАЯ И ВЫРАЗИТЕЛЬНАЯ АНИМАЦИЯ ЖЕРТВЫ ---
func play_sacrifice_anim() -> void:
	_reset_visual_transform()
	_is_sacrificing = true
	action_btn.visible = false
	pivot_offset = size * 0.5
	z_index = 25
	add_theme_stylebox_override("panel", sacrifice_focus_style)
	
	var orig_x = position.x
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.tween_property(self, "modulate", Color(2.0, 0.45, 0.55, 1.0), 0.18)
	_anim_tween.tween_property(self, "scale", Vector2(1.14, 1.14), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.chain().tween_property(self, "position:x", orig_x + 7.0, 0.05)
	_anim_tween.chain().tween_property(self, "position:x", orig_x - 7.0, 0.05)
	_anim_tween.chain().tween_property(self, "position:x", orig_x + 5.0, 0.05)
	_anim_tween.chain().tween_property(self, "position:x", orig_x, 0.05)
	_anim_tween.chain().set_parallel(true)
	_anim_tween.tween_property(self, "scale", Vector2(0.7, 0.7), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_anim_tween.tween_property(self, "modulate", Color(0.75, 0.45, 1.35, 0.0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.chain().tween_callback(func():
		_is_sacrificing = false
		z_index = 0
	)

# --- ПЕРЕТАСКИВАНИЕ НА СЛОТ (DROP TARGET) ---
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var valid = is_player_slot and creature_data == null and data is Dictionary and data.get("type", "") == "hand_card"
	if valid and not _is_drag_hovered:
		_is_drag_hovered = true
		_refresh_empty_style()
	return valid

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_is_drag_hovered = false
	_is_drag_highlighted = false
	_refresh_empty_style()
	if data is Dictionary and data.has("card_data"):
		card_dropped.emit(slot_index, data.card_data)

func play_attack_anim(is_upward: bool) -> void:
	var delta_y = -32.0 if is_upward else 32.0
	var orig_y = position.y
	var tween = create_tween()
	tween.tween_property(self, "position:y", orig_y + delta_y, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:y", orig_y, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func play_hit_anim() -> void:
	var orig_pos = position
	var tween = create_tween()
	modulate = Color(2.0, 0.4, 0.4)
	tween.tween_property(self, "position:x", orig_pos.x + 8.0, 0.05)
	tween.tween_property(self, "position:x", orig_pos.x - 8.0, 0.05)
	tween.tween_property(self, "position:x", orig_pos.x, 0.05)
	tween.tween_property(self, "modulate", Color.WHITE, 0.22)

func set_combat_focus(active: bool) -> void:
	if active and creature_data != null:
		add_theme_stylebox_override("panel", combat_focus_style)
	elif creature_data != null:
		if is_player_slot:
			add_theme_stylebox_override("panel", occupied_style)
		else:
			add_theme_stylebox_override("panel", opponent_style)
	else:
		_refresh_empty_style()

func _on_action_pressed() -> void:
	if creature_data == null:
		slot_selected.emit(slot_index)
	else:
		sacrifice_clicked.emit(slot_index)
