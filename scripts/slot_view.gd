class_name SlotView
extends PanelContainer

signal slot_selected(slot_idx: int)
signal sacrifice_clicked(slot_idx: int)
signal card_dropped(slot_idx: int, card_data: Dictionary)

@onready var margin_box: MarginContainer = $Margin
@onready var title_label: Label = $Margin/VBox/TitleLabel
@onready var art_texture: TextureRect = $Margin/VBox/ArtTexture
@onready var stats_row: HBoxContainer = $Margin/VBox/StatsRow
@onready var atk_label: Label = $Margin/VBox/StatsRow/AtkGroup/AtkLabel
@onready var hp_label: Label = $Margin/VBox/StatsRow/HpGroup/HpLabel
@onready var action_btn: Button = $Margin/VBox/ActionButton

const ICON_SOUL = preload("res://assets/icons/soul.png")
const ROMAN = ["I", "II", "III", "IV", "V"]

var slot_index: int = 0
var is_player_slot: bool = true
var creature_data: Variant = null
var _tooltip_eff_stats: Dictionary = {}
var slot_effect: String = ""
var _is_targeting_spell: bool = false
var _is_drag_highlighted: bool = false
var _is_drag_hovered: bool = false
var _is_sacrificing: bool = false
var _sacrificing_inst_id: int = -1
var _anim_tween: Tween = null

var empty_style: StyleBoxFlat
var occupied_style: StyleBoxFlat
var opponent_style: StyleBoxFlat
var combat_focus_style: StyleBoxFlat
var summon_focus_style: StyleBoxFlat
var sacrifice_focus_style: StyleBoxFlat
var drop_target_style: StyleBoxFlat
var drop_hover_style: StyleBoxFlat
var cursed_empty_style: StyleBoxFlat
var blessed_empty_style: StyleBoxFlat

func _ready() -> void:
	custom_minimum_size = Vector2(204, 286)
	_set_children_mouse_ignore($Margin)
	action_btn.pressed.connect(_on_action_pressed)
	_setup_styles()
	_style_action_btn()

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

func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = 1
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_color = border
	s.corner_radius_top_left = 2
	s.corner_radius_top_right = 2
	s.corner_radius_bottom_left = 2
	s.corner_radius_bottom_right = 2
	return s

func _style_action_btn() -> void:
	action_btn.add_theme_stylebox_override("normal", _make_btn_style(Color("#1b1717"), Color("#4d3b3b")))
	action_btn.add_theme_stylebox_override("hover", _make_btn_style(Color("#291e1e"), Color("#875959")))
	action_btn.add_theme_stylebox_override("pressed", _make_btn_style(Color("#141010"), Color("#a86565")))

func _make_custom_tooltip(_for_text: String) -> Object:
	if creature_data == null:
		return null
	var info := (creature_data as Dictionary).duplicate()
	info["attack"] = _tooltip_eff_stats.get("atk", info.get("base_atk", 0))
	info["health"] = _tooltip_eff_stats.get("hp", info.get("current_hp", 1))
	return CardView.build_card_tooltip(info)

func _setup_styles() -> void:
	empty_style = StyleBoxFlat.new()
	empty_style.bg_color = Color("#0f0e0d", 0.68)
	empty_style.border_width_left = 1
	empty_style.border_width_top = 1
	empty_style.border_width_right = 1
	empty_style.border_width_bottom = 1
	empty_style.border_color = Color("#3c3732", 0.92)
	empty_style.corner_radius_top_left = 2
	empty_style.corner_radius_top_right = 2
	empty_style.corner_radius_bottom_left = 2
	empty_style.corner_radius_bottom_right = 2

	occupied_style = empty_style.duplicate()
	occupied_style.bg_color = Color("#141311", 0.96)
	occupied_style.border_color = Color("#736b60")
	occupied_style.border_width_left = 2
	occupied_style.border_width_top = 2
	occupied_style.border_width_right = 2
	occupied_style.border_width_bottom = 2

	opponent_style = empty_style.duplicate()
	opponent_style.bg_color = Color("#171212", 0.96)
	opponent_style.border_color = Color("#633b3b")
	opponent_style.border_width_left = 2
	opponent_style.border_width_top = 2
	opponent_style.border_width_right = 2
	opponent_style.border_width_bottom = 2

	combat_focus_style = occupied_style.duplicate()
	combat_focus_style.border_color = Color("#d9ceb8")
	combat_focus_style.border_width_left = 3
	combat_focus_style.border_width_top = 3
	combat_focus_style.border_width_right = 3
	combat_focus_style.border_width_bottom = 3

	summon_focus_style = occupied_style.duplicate()
	summon_focus_style.bg_color = Color("#1d1b18")
	summon_focus_style.border_color = Color("#d4cab8")
	summon_focus_style.border_width_left = 3
	summon_focus_style.border_width_top = 3
	summon_focus_style.border_width_right = 3
	summon_focus_style.border_width_bottom = 3

	sacrifice_focus_style = occupied_style.duplicate()
	sacrifice_focus_style.bg_color = Color("#241414")
	sacrifice_focus_style.border_color = Color("#a84a4a")
	sacrifice_focus_style.border_width_left = 3
	sacrifice_focus_style.border_width_top = 3
	sacrifice_focus_style.border_width_right = 3
	sacrifice_focus_style.border_width_bottom = 3

	drop_target_style = empty_style.duplicate()
	drop_target_style.bg_color = Color("#1a1815", 0.88)
	drop_target_style.border_color = Color("#b0a490")
	drop_target_style.border_width_left = 2
	drop_target_style.border_width_top = 2
	drop_target_style.border_width_right = 2
	drop_target_style.border_width_bottom = 2

	drop_hover_style = empty_style.duplicate()
	drop_hover_style.bg_color = Color("#24211c", 0.96)
	drop_hover_style.border_color = Color("#e8dfd1")
	drop_hover_style.border_width_left = 3
	drop_hover_style.border_width_top = 3
	drop_hover_style.border_width_right = 3
	drop_hover_style.border_width_bottom = 3

	cursed_empty_style = empty_style.duplicate()
	cursed_empty_style.bg_color = Color("#1e1010", 0.78)
	cursed_empty_style.border_color = Color("#a84646", 0.95)

	blessed_empty_style = empty_style.duplicate()
	blessed_empty_style.bg_color = Color("#1b1910", 0.78)
	blessed_empty_style.border_color = Color("#c7aa58", 0.95)

	add_theme_stylebox_override("panel", empty_style)

func setup(idx: int, for_player: bool) -> void:
	slot_index = idx
	is_player_slot = for_player

func is_valid_card_target(card_data: Dictionary) -> bool:
	if card_data.is_empty():
		return false
	if card_data.get("card_type", "UNIT") == "SPELL":
		var st = card_data.get("spell_target", "NONE")
		if st in ["NONE", "GRIMOIRE_PAGE", "GRIMOIRE_FULL", "RESURRECT_ZOMBIE", "HAND_SACRIFICE", "SOUL_SPLIT"]:
			return is_player_slot
		elif st in ["ALLY_SLOT", "CASTLING", "TELEPORT", "BOARD_SACRIFICE"]:
			return is_player_slot and creature_data != null
		elif st == "ENEMY_EMPTY":
			return not is_player_slot and creature_data == null
		elif st == "ENEMY_CREATURE":
			if is_player_slot or creature_data == null:
				return false
			if card_data.get("id", card_data.get("card_id", "")) == "steal_weak":
				var hp = int(_tooltip_eff_stats.get("hp", creature_data.get("current_hp", 1)))
				return hp <= 1
			return true
		return false
	return is_player_slot and creature_data == null

func set_drag_highlight(active: bool, card_data: Dictionary = {}) -> void:
	_is_drag_highlighted = active and is_valid_card_target(card_data)
	if not active:
		_is_drag_hovered = false
	_refresh_empty_style()

func _refresh_empty_style() -> void:
	if _is_drag_hovered:
		add_theme_stylebox_override("panel", drop_hover_style)
	elif _is_drag_highlighted:
		add_theme_stylebox_override("panel", drop_target_style)
	elif creature_data != null:
		add_theme_stylebox_override("panel", occupied_style if is_player_slot else opponent_style)
	elif slot_effect == "CURSED":
		add_theme_stylebox_override("panel", cursed_empty_style)
	elif slot_effect == "BLESSED":
		add_theme_stylebox_override("panel", blessed_empty_style)
	else:
		add_theme_stylebox_override("panel", empty_style)

func _reset_visual_transform() -> void:
	if _anim_tween and _anim_tween.is_valid():
		_anim_tween.kill()
		_anim_tween = null
	scale = Vector2.ONE
	modulate = Color.WHITE
	if margin_box:
		margin_box.scale = Vector2.ONE
		margin_box.modulate = Color.WHITE
	z_index = 0

func update_creature(creature: Variant, eff_stats: Dictionary, is_my_turn: bool, is_targeting: bool, eff_tag: String = "", targeting_label: String = "Поставить") -> void:
	creature_data = creature
	slot_effect = eff_tag
	_is_targeting_spell = is_targeting

	if creature == null:
		_is_sacrificing = false
		_sacrificing_inst_id = -1
		_reset_visual_transform()
		tooltip_text = ""
		var numeral = ROMAN[slot_index] if slot_index >= 0 and slot_index < ROMAN.size() else str(slot_index + 1)
		if eff_tag == "CURSED":
			title_label.text = numeral + "\n[ПРОКЛЯТА]"
			title_label.modulate = Color("#c96b6b")
			title_label.add_theme_font_size_override("font_size", 14)
		elif eff_tag == "BLESSED":
			title_label.text = numeral + "\n[БЛАГОСЛ.]"
			title_label.modulate = Color("#e0c46c")
			title_label.add_theme_font_size_override("font_size", 14)
		else:
			title_label.text = numeral
			title_label.modulate = Color("#70695f")
			title_label.add_theme_font_size_override("font_size", 20)
		title_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art_texture.visible = false
		art_texture.texture = null
		stats_row.visible = false
		_refresh_empty_style()

		if is_targeting:
			action_btn.visible = true
			action_btn.icon = null
			action_btn.text = targeting_label
			action_btn.modulate = Color("#e8dfd1")
			action_btn.disabled = false
		else:
			action_btn.visible = false
	else:
		var incoming_id = int(creature.get("inst_id", -1))
		if _is_sacrificing and incoming_id != _sacrificing_inst_id:
			_is_sacrificing = false
			_sacrificing_inst_id = -1
		if not _is_sacrificing:
			_reset_visual_transform()
		_is_drag_highlighted = false
		_is_drag_hovered = false
		title_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		title_label.add_theme_font_size_override("font_size", 14)
		title_label.text = creature.name
		title_label.modulate = Color("#ebe5dc")
		tooltip_text = "%s (%s)\n%s" % [creature.name, creature.get("category", ""), creature.get("desc", "")]

		var cid = str(creature.get("card_id", creature.get("id", "")))
		var tex = CardView._load_art_texture("res://assets/cards/%s.png" % cid) if cid != "" else null
		if tex:
			art_texture.texture = tex
			art_texture.visible = true
		else:
			art_texture.texture = null
			art_texture.visible = false

		var atk = eff_stats.get("atk", creature.base_atk)
		var hp = eff_stats.get("hp", creature.current_hp)
		_tooltip_eff_stats = {"atk": atk, "hp": hp}
		stats_row.visible = true
		atk_label.text = str(atk)
		hp_label.text = str(hp)
		atk_label.modulate = Color("#e0cf9b") if atk > creature.base_atk else Color("#ebe5dc")
		var is_poisoned := int(creature.get("poison", 0)) > 0
		hp_label.modulate = Color("#69db7c") if is_poisoned else (Color("#e0cf9b") if hp > creature.current_hp else Color("#ebe5dc"))
		if is_poisoned:
			title_label.text = "%s [ЯД]" % creature.name

		_refresh_empty_style()
		if is_targeting:
			action_btn.visible = true
			action_btn.icon = null
			action_btn.text = targeting_label
			action_btn.modulate = Color("#ffd43b")
			action_btn.disabled = false
		elif is_player_slot:
			if is_my_turn and not _is_sacrificing:
				action_btn.visible = true
				action_btn.icon = ICON_SOUL
				action_btn.text = "В жертву"
				action_btn.modulate = Color.WHITE
				action_btn.disabled = false
			else:
				action_btn.visible = false
		else:
			action_btn.visible = false

func play_summon_anim() -> void:
	_is_sacrificing = false
	_reset_visual_transform()
	pivot_offset = size * 0.5
	z_index = 20
	add_theme_stylebox_override("panel", summon_focus_style)

	scale = Vector2(1.18, 1.18)
	modulate = Color(1.2, 1.18, 1.12, 0.35)

	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(self, "modulate", Color.WHITE, 0.28)
	_anim_tween.chain().tween_callback(func():
		z_index = 0
		if creature_data != null:
			add_theme_stylebox_override("panel", occupied_style if is_player_slot else opponent_style)
	)

func play_sacrifice_anim() -> void:
	_reset_visual_transform()
	_is_sacrificing = true
	_sacrificing_inst_id = int(creature_data.get("inst_id", -1)) if typeof(creature_data) == TYPE_DICTIONARY else -1
	action_btn.disabled = true
	pivot_offset = size * 0.5
	if margin_box:
		margin_box.pivot_offset = margin_box.size * 0.5
	z_index = 25
	add_theme_stylebox_override("panel", sacrifice_focus_style)

	# Анимируем внутренности слота ($Margin), чтобы сам каменный слот никогда не исчезал в пустую дыру
	var target: Control = self
	if margin_box:
		target = margin_box
	_anim_tween = create_tween()
	_anim_tween.tween_property(target, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(target, "modulate", Color(1.25, 0.5, 0.5, 1.0), 0.14)
	_anim_tween.tween_property(target, "scale", Vector2(0.95, 0.95), 0.14)
	_anim_tween.tween_property(target, "scale", Vector2(1.03, 1.03), 0.12)
	_anim_tween.tween_property(target, "scale", Vector2(0.65, 0.65), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.parallel().tween_property(target, "modulate", Color(0.7, 0.25, 0.25, 0.0), 0.42)
	_anim_tween.chain().tween_callback(func():
		_is_sacrificing = false
		_sacrificing_inst_id = -1
		_reset_visual_transform()
	)

func set_combat_focus(active: bool) -> void:
	if _is_sacrificing:
		return
	if active:
		add_theme_stylebox_override("panel", combat_focus_style)
		z_index = 10
	else:
		z_index = 0
		if creature_data != null:
			add_theme_stylebox_override("panel", occupied_style if is_player_slot else opponent_style)
		else:
			_refresh_empty_style()

func play_attack_anim(upward: bool) -> void:
	var orig_pos = position
	var offset_y = -24.0 if upward else 24.0
	var tw = create_tween()
	tw.tween_property(self, "position:y", orig_pos.y + offset_y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", orig_pos.y, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func play_hit_anim() -> void:
	var orig_mod = modulate
	var tw = create_tween()
	tw.tween_property(self, "modulate", Color(1.4, 0.55, 0.55, 1.0), 0.08)
	tw.tween_property(self, "modulate", orig_mod, 0.25)

func _on_action_pressed() -> void:
	if _is_targeting_spell or creature_data == null:
		slot_selected.emit(slot_index)
	else:
		sacrifice_clicked.emit(slot_index)

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or data.get("type") != "hand_card":
		return false
	var cdata = data.get("card_data", {})
	var ok = is_valid_card_target(cdata)
	if ok:
		_is_drag_hovered = true
		_refresh_empty_style()
	return ok

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_is_drag_hovered = false
	_refresh_empty_style()
	if typeof(data) == TYPE_DICTIONARY and data.get("type") == "hand_card":
		card_dropped.emit(slot_index, data.get("card_data", {}))
