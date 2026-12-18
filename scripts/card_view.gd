class_name CardView
extends PanelContainer

signal card_clicked(card_data: Dictionary)
signal discard_toggled(card_inst_id: int, selected: bool)
signal drag_started(card_data: Dictionary)
signal drag_ended()

@onready var title_label: Label = $Margin/VBox/Header/TitleLabel
@onready var free_label: Label = $Margin/VBox/Header/CostBox/FreeLabel
@onready var mana_cost_label: Label = $Margin/VBox/Header/CostBox/ManaCostLabel
@onready var mana_icon: TextureRect = $Margin/VBox/Header/CostBox/ManaIcon
@onready var sep_label: Label = $Margin/VBox/Header/CostBox/SepLabel
@onready var soul_cost_label: Label = $Margin/VBox/Header/CostBox/SoulCostLabel
@onready var soul_icon: TextureRect = $Margin/VBox/Header/CostBox/SoulIcon

@onready var art_texture: TextureRect = $Margin/VBox/ArtFrame/ArtTexture
@onready var art_placeholder: CenterContainer = $Margin/VBox/ArtFrame/ArtPlaceholder
@onready var icon_texture: TextureRect = $Margin/VBox/ArtFrame/ArtPlaceholder/IconTexture
@onready var discard_badge: PanelContainer = $Margin/VBox/ArtFrame/DiscardBadge
@onready var category_label: Label = $Margin/VBox/CategoryRibbon/CategoryLabel
@onready var desc_label: Label = $Margin/VBox/DescLabel
@onready var footer_box: HBoxContainer = $Margin/VBox/Footer
@onready var atk_label: Label = $Margin/VBox/Footer/AtkBadge/HBox/AtkLabel
@onready var hp_label: Label = $Margin/VBox/Footer/HpBadge/HBox/HpLabel

const CARD_PREVIEW_SCENE = preload("res://scenes/card_view.tscn")
const ICON_SKULL = preload("res://assets/icons/skull.png")
const ICON_SOUL = preload("res://assets/icons/soul.png")
const ICON_MANA = preload("res://assets/icons/mana.png")
const ICON_CROWN = preload("res://assets/icons/crown.png")
const ICON_CRYPT = preload("res://assets/icons/crypt.png")
const ICON_DECK = preload("res://assets/icons/deck.png")

static var _art_cache: Dictionary = {}

var card_data: Dictionary = {}
var is_playable: bool = false
var is_affordable: bool = true
var is_discard_mode: bool = false
var is_selected_for_discard: bool = false
var is_preview_mode: bool = false
var use_fan_hover: bool = true

var rest_pos: Vector2 = Vector2.ZERO
var rest_rot: float = 0.0
var rest_z: int = 0
var _hover_tween: Tween = null

var _pending_preview_data: Dictionary = {}
var _is_dragging: bool = false
var _is_hovered: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _is_pressed: bool = false

var base_color: Color = Color("#adb5bd")
var default_style: StyleBoxFlat
var unplayable_style: StyleBoxFlat
var hover_style: StyleBoxFlat
var playable_style: StyleBoxFlat
var discard_selected_style: StyleBoxFlat

func _ready() -> void:
	custom_minimum_size = Vector2(204, 286)
	size = Vector2(204, 286)
	pivot_offset = Vector2(102, 143)
	_set_children_mouse_ignore($Margin)
	if is_preview_mode:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not _pending_preview_data.is_empty():
			setup(_pending_preview_data, true, false, false, true)
		return
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _set_children_mouse_ignore(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_children_mouse_ignore(child)

func set_fan_pose(pos: Vector2, rot_deg: float, z: int) -> void:
	rest_pos = pos
	rest_rot = rot_deg
	rest_z = z
	if not _is_hovered and not _is_dragging:
		position = rest_pos
		rotation_degrees = rest_rot
		scale = Vector2.ONE
		z_index = rest_z

func _setup_styles_for_category(cat_color: Color) -> void:
	base_color = cat_color

	default_style = StyleBoxFlat.new()
	default_style.bg_color = Color("#151412", 0.98)
	default_style.border_width_left = 1
	default_style.border_width_top = 3
	default_style.border_width_right = 1
	default_style.border_width_bottom = 1
	default_style.border_color = Color("#4a453e")
	default_style.corner_radius_top_left = 2
	default_style.corner_radius_top_right = 2
	default_style.corner_radius_bottom_left = 2
	default_style.corner_radius_bottom_right = 2

	unplayable_style = default_style.duplicate()
	unplayable_style.bg_color = Color("#11100e", 0.94)
	unplayable_style.border_color = Color("#302d28")
	unplayable_style.border_width_top = 2

	playable_style = default_style.duplicate()
	playable_style.bg_color = Color("#181613", 0.99)
	playable_style.border_width_left = 2
	playable_style.border_width_top = 3
	playable_style.border_width_right = 2
	playable_style.border_width_bottom = 2
	playable_style.border_color = Color("#968b78")

	hover_style = playable_style.duplicate()
	hover_style.bg_color = Color("#211e1a")
	hover_style.border_width_left = 2
	hover_style.border_width_top = 3
	hover_style.border_width_right = 2
	hover_style.border_width_bottom = 2
	hover_style.border_color = Color("#e3dacb")
	hover_style.shadow_size = 10
	hover_style.shadow_color = Color(0, 0, 0, 0.6)

	discard_selected_style = playable_style.duplicate()
	discard_selected_style.border_width_left = 2
	discard_selected_style.border_width_top = 3
	discard_selected_style.border_width_right = 2
	discard_selected_style.border_width_bottom = 2
	discard_selected_style.border_color = Color("#a84a4a")
	discard_selected_style.bg_color = Color("#211515")

func setup(data: Dictionary, can_play: bool, in_discard_mode: bool = false, is_discarded: bool = false, affordable_flag: bool = true) -> void:
	card_data = data
	is_playable = can_play
	is_affordable = affordable_flag
	is_discard_mode = in_discard_mode
	is_selected_for_discard = is_discarded
	
	var cat_color = data.get("color", Color("#adb5bd"))
	_setup_styles_for_category(cat_color)
	
	title_label.text = data.get("name", "Карта")
	
	var cat_name = data.get("category", "")
	category_label.text = cat_name
	category_label.modulate = Color("#8f877b")
	
	_setup_cost_display(data.get("pay_mode", "MANA"), data.get("mana_cost", 0), data.get("soul_cost", 0))
	desc_label.text = data.get("desc", "")
	
	var is_spell: bool = (data.get("card_type", "UNIT") == "SPELL")
	footer_box.visible = not is_spell
	atk_label.text = str(data.get("attack", 0))
	hp_label.text = str(data.get("health", 1))
	
	_setup_card_art(data)
	_apply_visual_state()
	if not is_preview_mode:
		tooltip_text = "%s (%s)" % [data.get("name", "Карта"), cat_name]

func _setup_cost_display(pay_mode: String, m: int, s: int) -> void:
	free_label.visible = false
	mana_cost_label.visible = false
	mana_icon.visible = false
	sep_label.visible = false
	soul_cost_label.visible = false
	soul_icon.visible = false
	
	var mana_col = Color("#ebe5dc") if is_affordable else Color("#b85c5c")
	var soul_col = Color("#ebe5dc") if is_affordable else Color("#b85c5c")
	
	if pay_mode == "MANA":
		if m == 0:
			free_label.visible = true
		else:
			mana_cost_label.visible = true
			mana_icon.visible = true
			mana_cost_label.text = str(m)
			mana_cost_label.modulate = mana_col
	elif pay_mode == "SOULS":
		soul_cost_label.visible = true
		soul_icon.visible = true
		soul_cost_label.text = str(s)
		soul_cost_label.modulate = soul_col
	elif pay_mode == "OR" or pay_mode == "AND":
		mana_cost_label.visible = true
		mana_icon.visible = true
		sep_label.visible = true
		soul_cost_label.visible = true
		soul_icon.visible = true
		mana_cost_label.text = str(m)
		soul_cost_label.text = str(s)
		sep_label.text = "/" if pay_mode == "OR" else "+"
		mana_cost_label.modulate = mana_col
		soul_cost_label.modulate = soul_col

func _apply_visual_state() -> void:
	if is_discard_mode:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		discard_badge.visible = is_selected_for_discard
		modulate = Color.WHITE
		add_theme_stylebox_override("panel", discard_selected_style if is_selected_for_discard else default_style)
	else:
		discard_badge.visible = false
		if is_playable:
			mouse_default_cursor_shape = Control.CURSOR_DRAG
			modulate = Color.WHITE
			add_theme_stylebox_override("panel", hover_style if _is_hovered else playable_style)
		else:
			mouse_default_cursor_shape = Control.CURSOR_ARROW
			modulate = Color(0.95, 0.95, 0.98, 1.0) if _is_hovered else Color(0.72, 0.72, 0.78, 0.94)
			add_theme_stylebox_override("panel", hover_style if _is_hovered else unplayable_style)

static func build_card_tooltip(info: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#12100e", 0.97)
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = Color("#a8945c", 0.9)
	st.corner_radius_top_left = 3
	st.corner_radius_top_right = 3
	st.corner_radius_bottom_left = 3
	st.corner_radius_bottom_right = 3
	st.content_margin_left = 12
	st.content_margin_top = 9
	st.content_margin_right = 12
	st.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", st)

	var rtl := RichTextLabel.new()
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.custom_minimum_size = Vector2(310, 0)

	var c_name := str(info.get("name", "Существо"))
	var c_race := str(info.get("category", ""))
	var is_spell: bool = (info.get("card_type", "UNIT") == "SPELL")
	var atk := int(info.get("attack", info.get("base_atk", 0)))
	var hp := int(info.get("health", info.get("current_hp", 1)))
	var poison := int(info.get("poison", 0))
	var desc := str(info.get("desc", ""))

	var lines := "[b][color=#ebe5dc]%s[/color][/b]\n" % c_name
	if is_spell:
		lines += "[color=#b8afa0]Тип: Заклинание[/color]\n"
	elif not c_race.is_empty():
		lines += "[color=#b8afa0]Раса: %s  |  Атака: %d  |  Здоровье: %d[/color]\n" % [c_race, atk, hp]
	else:
		lines += "[color=#b8afa0]Атака: %d  |  Здоровье: %d[/color]\n" % [atk, hp]
	if poison > 0:
		lines += "[color=#69db7c]Отравлено: -%d HP в конце хода[/color]\n" % poison
	if not desc.is_empty():
		lines += "[color=#ffd43b]%s[/color]" % desc
	rtl.text = lines
	panel.add_child(rtl)
	return panel

func _make_custom_tooltip(_for_text: String) -> Object:
	if card_data.is_empty():
		return null
	return CardView.build_card_tooltip(card_data)

static func _load_art_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _art_cache.has(path):
		return _art_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var abs_path = ProjectSettings.globalize_path(path)
		var img = Image.load_from_file(abs_path)
		if img and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex != null:
		_art_cache[path] = tex
	return tex

func _setup_card_art(data: Dictionary) -> void:
	var candidates: Array[String] = []
	var explicit_art = str(data.get("art", ""))
	if explicit_art != "":
		candidates.append(explicit_art)
	var cid = str(data.get("id", data.get("card_id", "")))
	if cid != "":
		candidates.append("res://assets/cards/%s.png" % cid)
	
	for path in candidates:
		var tex = _load_art_texture(path)
		if tex:
			art_texture.texture = tex
			art_texture.visible = true
			art_placeholder.visible = false
			return
			
	if data.has("art_texture") and data["art_texture"] is Texture2D:
		art_texture.texture = data["art_texture"]
		art_texture.visible = true
		art_placeholder.visible = false
		return
		
	art_texture.texture = null
	art_texture.visible = false
	art_placeholder.visible = true
	
	var cat = data.get("category", "")
	if cat in ["Скелет", "Зомби", "Проклятая тварь"]:
		icon_texture.texture = ICON_SKULL
	elif cat in ["Призрак", "Культист", "Вампир"]:
		icon_texture.texture = ICON_SOUL
	elif cat in ["Элита", "Лич"]:
		icon_texture.texture = ICON_CROWN
	elif cat in ["Реликвия", "Заклинание"]:
		icon_texture.texture = ICON_MANA
	elif cat == "Плоть":
		icon_texture.texture = ICON_CRYPT
	else:
		icon_texture.texture = ICON_DECK

func set_art_texture(texture: Texture2D) -> void:
	if texture:
		art_texture.texture = texture
		art_texture.visible = true
		art_placeholder.visible = false
	else:
		art_texture.texture = null
		art_texture.visible = false
		art_placeholder.visible = true

# --- ПЕРЕТАСКИВАНИЕ (DRAG AND DROP) ---
func _get_drag_data(_at_position: Vector2) -> Variant:
	if is_preview_mode or is_discard_mode or not is_playable:
		return null
	
	_is_pressed = false
	_is_dragging = true
	_is_hovered = false
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	
	var wrapper = Control.new()
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var preview = CARD_PREVIEW_SCENE.instantiate() as CardView
	preview.is_preview_mode = true
	preview._pending_preview_data = card_data
	wrapper.add_child(preview)
	preview.size = Vector2(204, 286)
	preview.position = Vector2(-102, -143)
	preview.rotation_degrees = -4.0
	preview.modulate = Color(1.06, 1.06, 1.06, 0.94)
	set_drag_preview(wrapper)
	
	rotation_degrees = rest_rot
	scale = Vector2.ONE
	position = rest_pos
	z_index = rest_z
	modulate = Color(1, 1, 1, 0.25)
	AudioManager.play_sfx("card_select", 0.04, 0.0, 40)
	drag_started.emit(card_data)
	return { "type": "hand_card", "card_data": card_data }

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _is_dragging:
		_is_dragging = false
		_apply_visual_state()
		drag_ended.emit()

func _gui_input(event: InputEvent) -> void:
	if is_preview_mode:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_is_pressed = true
			_press_pos = event.position
		elif _is_pressed:
			_is_pressed = false
			if not _is_dragging and event.position.distance_to(_press_pos) < 10.0:
				_on_card_activated()

func _on_card_activated() -> void:
	if is_discard_mode:
		is_selected_for_discard = not is_selected_for_discard
		AudioManager.play_sfx("card_select", 0.04, 0.0, 40)
		discard_toggled.emit(card_data.inst_id, is_selected_for_discard)
		_apply_visual_state()
	elif is_playable:
		AudioManager.play_sfx("card_select", 0.04, 0.0, 40)
		card_clicked.emit(card_data)

func _on_mouse_entered() -> void:
	if _is_dragging:
		return
	_is_hovered = true
	_apply_visual_state()
	if not use_fan_hover:
		return
	AudioManager.play_sfx("card_hover", 0.06, -4.0, 65)
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	z_index = 50
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.tween_property(self, "position", rest_pos + Vector2(0, -34.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(self, "rotation_degrees", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(self, "scale", Vector2(1.12, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_mouse_exited() -> void:
	_is_pressed = false
	if _is_dragging:
		return
	_is_hovered = false
	_apply_visual_state()
	if not use_fan_hover:
		return
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	z_index = rest_z
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.tween_property(self, "position", rest_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(self, "rotation_degrees", rest_rot, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
