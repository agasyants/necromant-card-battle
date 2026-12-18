extends Node

# Главный контроллер переключения экранов

@onready var main_menu: MainMenu = $MainMenu
@onready var lobby: Lobby = $Lobby
@onready var deck_browser: DeckBrowser = $DeckBrowser
@onready var game_manager: GameManager = $GameManager

const GAME_TABLE_SCENE = preload("res://scenes/game_table.tscn")
var current_game_table: GameTable = null

func _ready() -> void:
	# Начальное состояние: видно только главное меню
	main_menu.visible = true
	lobby.visible = false
	deck_browser.visible = false
	
	main_menu.play_ai_selected.connect(_on_play_ai_selected)
	main_menu.multiplayer_selected.connect(_on_multiplayer_selected)
	main_menu.deck_browser_selected.connect(_on_deck_browser_selected)
	
	lobby.back_to_menu_requested.connect(_on_back_to_menu)
	lobby.start_game_requested.connect(_on_lobby_start_game_requested)
	
	deck_browser.back_to_menu_requested.connect(_on_back_to_menu)
	
	NetworkManager.peer_disconnected.connect(_on_peer_disconnected)
	NetworkManager.server_disconnected.connect(_on_server_disconnected)
	AudioManager.play_music("menu", 0.8)
	if OS.get_cmdline_user_args().has("--test-ai"):
		call_deferred("_run_headless_ai_smoke_test")
	elif OS.get_cmdline_user_args().has("--test-wraith"):
		call_deferred("_run_headless_wraith_test")
	elif OS.get_cmdline_user_args().has("--test-bugs"):
		call_deferred("_run_headless_bugs_test")
	elif OS.get_cmdline_user_args().has("--test-new6"):
		call_deferred("_run_headless_new6_test")
	elif OS.get_cmdline_user_args().has("--test-new-pack"):
		call_deferred("_run_headless_new_pack_test")
	elif OS.get_cmdline_user_args().has("--test-remaining"):
		call_deferred("_run_headless_remaining_test")

func _run_headless_new6_test() -> void:
	game_manager.start_match(1, "P1", 2, "P2", true)
	var p1 = game_manager.game_state.players[1]
	var p2 = game_manager.game_state.players[2]

	# 1. Архивариус Мглы: урон = половине карт в руке (3 / 2 = 1)
	p1.board[0] = game_manager._create_board_creature("hand_archivist", 1)
	assert(game_manager.get_effective_stats(1, 0).atk == int(p1.hand.size() / 2), "Archivist atk != half hand size")

	# 2. Жнец Туманов: +1 за каждого другого Призрака (hand_archivist + mana_wraith + whisper -> +3 => 1 + 3 = 4)
	p1.board[1] = game_manager._create_board_creature("mist_reaper", 1)
	p1.board[2] = game_manager._create_board_creature("mana_wraith", 1)
	p2.board[1] = game_manager._create_board_creature("whisper_of_darkness", 2)
	assert(game_manager.get_effective_stats(1, 1).atk == 4, "Mist reaper ghost count mismatch")

	# 3. Низший Лич: после смерти возвращается в руку
	p1.board[3] = game_manager._create_board_creature("lesser_lich", 1)
	var hand_before = p1.hand.size()
	game_manager._kill_creature(1, 3, "тест")
	assert(p1.board[3] == null and p1.hand.size() == hand_before + 1 and p1.hand.back().card_id == "lesser_lich", "Lesser lich did not return to hand")

	# 4. Вестник Рока: после смерти даёт +2 карты
	hand_before = p1.hand.size()
	p1.board[3] = game_manager._create_board_creature("doom_herald", 1)
	game_manager._kill_creature(1, 3, "тест")
	assert(p1.hand.size() == hand_before + 2, "Doom herald did not draw 2 cards")

	# 5. Смертник Праха: НЕ убивает при выходе — убивает любого врага напротив и гибнет сам в ФАЗЕ БОЯ
	p1.mana = 10
	p2.board[4] = game_manager._create_board_creature("death_knight", 2)
	var martyr = CardDatabase.get_card("ash_martyr")
	martyr["inst_id"] = 777
	martyr["card_id"] = "ash_martyr"
	p1.hand.append(martyr)
	game_manager.rpc_request_play_card(777, 4, "MANA")
	assert(p2.board[4] != null and p1.board[4] != null, "Ash martyr should stay alive until combat!")
	await game_manager._resolve_combat_phase()
	assert(p2.board[4] == null and p1.board[4] == null, "Ash martyr did not mutually destroy in combat")

	# После _resolve_combat_phase() инициатива переходит к p2, возвращаем ход p1 для теста Падальщика
	game_manager.game_state.active_player_id = 1
	game_manager.game_state.phase = "PLANNING"

	# 6. Падальщик Склепа: убивает всех Скелетов на доске и даёт +2 HP за каждого (2 скелета -> 3 + 4 = 7 HP)
	p1.board[3] = game_manager._create_board_creature("bone_vessel", 1)
	p2.board[3] = game_manager._create_board_creature("bone_servant", 2)
	var dev = CardDatabase.get_card("bone_devourer")
	dev["inst_id"] = 778
	dev["card_id"] = "bone_devourer"
	p1.hand.append(dev)
	game_manager.rpc_request_play_card(778, 4, "MANA")
	assert(p1.board[3] == null and p2.board[3] == null, "Skeletons were not devoured")
	assert(p1.board[4] != null and p1.board[4].current_hp == 7, "Bone devourer HP bonus wrong")

	# 7. Отсутствие ограничения размера руки (> 7 карт)
	while p1.hand.size() < 9 and not p1.deck.is_empty():
		game_manager._draw_card(1)
	assert(p1.hand.size() >= 9, "Hand size should not be capped at 7")

	print("ALL_6_NEW_CARDS_MECHANICS_OK count=", CardDatabase.CARDS.size())
	get_tree().quit(0)

func _run_headless_new_pack_test() -> void:
	game_manager.start_match(1, "P1", 2, "P2", true)
	var p1 = game_manager.game_state.players[1]
	var p2 = game_manager.game_state.players[2]

	# 1. Добор +2 карты за ход
	var h2_before = p2.hand.size()
	game_manager._start_player_turn(2)
	assert(p2.hand.size() == h2_before + 2, "Expected +2 draw per turn")

	# 2. Жертва = 2 души, смерть = 1 душа (для обычного юнита)
	p1.souls = 0
	p1.board[0] = game_manager._create_board_creature("ghoul", 1)
	game_manager._kill_creature(1, 0, "в бою")
	assert(p1.souls == 1, "Death should give 1 soul")
	p1.board[0] = game_manager._create_board_creature("ghoul", 1)
	game_manager._kill_creature(1, 0, "через жертву")
	assert(p1.souls == 3, "Sacrifice should give 2 souls")

	# 3. Костяной Голем считает только смерти ПОСЛЕ призыва
	p1.board[0] = game_manager._create_board_creature("bone_golem", 1, true, p1.graveyard_count)
	assert(game_manager.get_effective_stats(1, 0).atk == 3, "Golem counted old deaths")
	p1.board[1] = game_manager._create_board_creature("grave_rat", 1)
	game_manager._kill_creature(1, 1, "в бою")
	assert(game_manager.get_effective_stats(1, 0).atk == 4, "Golem did not count death after summon")

	# 4. Проклятый Щит режет атаку врага напротив вдвое (вниз) и Мифриловый Скелет не умирает от удара в бою
	p1.board[0] = null
	p1.board[1] = game_manager._create_board_creature("cursed_shield", 1)
	p2.board[1] = game_manager._create_board_creature("death_knight", 2) # 5 -> floor(5/2) = 2
	assert(game_manager.get_effective_stats(2, 1).atk == 2, "Cursed shield halve failed")
	p1.board[2] = game_manager._create_board_creature("mithril_skeleton", 1)
	p2.board[2] = game_manager._create_board_creature("death_knight", 2)

	# 5. Одержимый Лучник бьёт по диагонали
	p1.board[3] = game_manager._create_board_creature("possessed_archer", 1)
	p2.board[4] = game_manager._create_board_creature("ghoul", 2) # 1 HP -> погибнет от диагонали слота 3 -> 4!
	await game_manager._resolve_combat_phase()
	assert(p1.board[2] != null and p1.board[2].card_id == "mithril_skeleton", "Mithril skeleton died to combat hit")
	assert(p2.board[4] == null, "Archer diagonal hit failed")

	# 6. Заклинания: Проклятая земля, Подчинение слабых, Восстание мёртвых
	game_manager.game_state.active_player_id = 1
	game_manager.game_state.phase = "PLANNING"
	p1.mana = 20
	p1.board = [null, null, null, null, null]
	p2.board = [null, null, null, null, null]
	var cg = game_manager._make_hand_card("cursed_ground")
	p1.hand.append(cg)
	game_manager.rpc_request_play_card(cg.inst_id, 0, "MANA")
	assert(p2.slot_effects[0] == "CURSED", "Cursed ground did not mark slot")
	var rat = game_manager._create_board_creature("grave_rat", 2)
	game_manager._place_creature_in_slot(2, 0, rat)
	assert(p2.board[0] == null, "Cursed ground should kill 1 HP rat on summon")

	p2.board[1] = game_manager._create_board_creature("grave_rat", 2)
	var steal = game_manager._make_hand_card("steal_weak")
	p1.hand.append(steal)
	var p1_hand_sz = p1.hand.size()
	game_manager.rpc_request_play_card(steal.inst_id, 1, "MANA")
	assert(p2.board[1] == null and p1.hand.size() == p1_hand_sz, "Steal weak failed")

	var rise = game_manager._make_hand_card("rise_of_the_dead")
	p1.hand.append(rise)
	game_manager.rpc_request_play_card(rise.inst_id, 0, "MANA")
	var z_count = 0
	for c in p1.board:
		if c != null and c.card_id == "zombie_token": z_count += 1
	assert(z_count == 5, "Rise of the dead should fill 5 empty slots")

	# 7. Шёпот Тьмы: только отнимает 1 очко у врага, не прибавляет себе
	p1.score = 1
	p2.score = 1
	p1.souls = 5
	var w1 = game_manager._make_hand_card("whisper_of_darkness")
	var w2 = game_manager._make_hand_card("whisper_of_darkness")
	p1.hand.append(w1)
	p1.hand.append(w2)
	p1.board = [null, null, null, null, null]
	game_manager.rpc_request_play_card(w1.inst_id, 0, "SOULS")
	assert(p1.score == 1 and p2.score == 0, "Whisper should only subtract 1 from enemy and not add to self")
	game_manager.rpc_request_play_card(w2.inst_id, 1, "SOULS")
	assert(p1.score == 1 and p2.score == 0, "Whisper at 0 enemy score should not add to self")

	# 8. Проверка разрешённых категорий (без Элита / Плоть / Зверь / Реликвия)
	var allowed_cats = ["Зомби", "Скелет", "Призрак", "Культист", "Артефакт", "Лич", "Вампир", "Проклятая тварь", "Заклинание"]
	for k in CardDatabase.CARDS.keys():
		assert(allowed_cats.has(CardDatabase.CARDS[k].category), "Disallowed category in %s: %s" % [k, CardDatabase.CARDS[k].category])

	print("NEW_PACK_AND_BALANCE_OK total_cards=", CardDatabase.CARDS.size())
	get_tree().quit(0)

func _run_headless_remaining_test() -> void:
	game_manager.start_match(1, "P1", 2, "P2", true)
	var p1 = game_manager.game_state.players[1]
	var p2 = game_manager.game_state.players[2]
	p1.mana = 30
	p1.souls = 10

	# 1. Перевес ровно 10 и порог 40 очков
	p1.score = 9
	p2.score = 0
	assert(not game_manager._check_win_condition(), "Lead 9 should not win")
	p1.score = 10
	assert(game_manager._check_win_condition() and game_manager.game_state.winner_id == 1, "Lead 10 should win")

	# Перезапускаем для проверки остальных 11 карт
	game_manager.start_match(1, "P1", 2, "P2", true)
	p1 = game_manager.game_state.players[1]
	p2 = game_manager.game_state.players[2]
	p1.mana = 30
	p1.souls = 10

	# 2. Зомби-Демон пожирает слабого зомби (+1/+2 => 5/7)
	p1.board[0] = game_manager._create_board_creature("doom_herald", 1) # 1/2
	var zd = game_manager._make_hand_card("zombie_demon")
	p1.hand.append(zd)
	game_manager.rpc_request_play_card(zd.inst_id, 1, "MANA")
	assert(p1.board[0] == null and p1.board[1].base_atk == 5 and p1.board[1].current_hp == 7, "Zombie demon devour failed")

	# 3. Ловушка Душ забирает призраков и бьёт врага в радиусе 1
	p1.board[1] = null
	p2.board[0] = game_manager._create_board_creature("shadow_assassin", 2) # Призрак 2/1 -> поглощён!
	p2.board[1] = game_manager._create_board_creature("bone_vessel", 2) # 0/1 -> умрёт от 2 урона
	p2.board[2] = game_manager._create_board_creature("wall_of_flesh", 2) # 1/6 -> станет 1/4
	var st = game_manager._make_hand_card("soul_trap")
	p1.hand.append(st)
	var souls_b = p1.souls
	game_manager.rpc_request_play_card(st.inst_id, 1, "MANA")
	assert(p1.souls == souls_b + 1 and p2.board[0] == null and p2.board[1] == null and p2.board[2].current_hp == 4, "Soul trap failed")

	# 4. Кровавый Художник копирует способность врага напротив (Проклятый Щит / Пожиратель Эфира / Голем)
	p1.board[2] = game_manager._create_board_creature("blood_artist", 1)
	p2.board[2] = game_manager._create_board_creature("soul_ripper", 2) # Душегуб -> у Художника АТК += min(6, p2.souls)
	p2.souls = 4
	assert(game_manager.get_effective_stats(1, 2).atk == 2 + 4, "Blood artist failed to copy soul_ripper passive")

	# 5. Рокировка и Телепортация
	p1.board[3] = game_manager._create_board_creature("ghoul", 1)
	var cast = game_manager._make_hand_card("castling")
	p1.hand.append(cast)
	game_manager.rpc_request_play_spell_slots(cast.inst_id, [2, 3], "MANA")
	assert(p1.board[3].card_id == "blood_artist" and p1.board[2].card_id == "ghoul", "Castling failed")

	var tp = game_manager._make_hand_card("teleportation")
	p1.hand.append(tp)
	game_manager.rpc_request_play_spell_slots(tp.inst_id, [3, 4], "MANA")
	assert(p1.board[3] == null and p1.board[4].card_id == "blood_artist", "Teleportation failed")

	# 6. Кровавый Дар (2 карты -> 3 урона), Разделение Души, Страница Гримуара, Гримуар Призыва, Ритуал Воскрешения, Жатва Душ
	p2.board[4] = game_manager._create_board_creature("wall_of_flesh", 2) # 6 HP -> станет 3 HP от 2 карт
	var d1 = game_manager._make_hand_card("bone_vessel")
	var d2 = game_manager._make_hand_card("bone_vessel")
	var hs = game_manager._make_hand_card("hand_sacrifice")
	p1.hand.append(d1); p1.hand.append(d2); p1.hand.append(hs)
	game_manager.rpc_request_play_spell_choice(hs.inst_id, "MANA", { "discard_ids": [d1.inst_id, d2.inst_id], "target_slot": 4 })
	assert(p2.board[4].current_hp == 3, "Hand sacrifice dmg wrong")

	var split_src = game_manager._make_hand_card("flesh_golem") # 5/6 -> 2 копии 2/3
	var ss = game_manager._make_hand_card("soul_split")
	p1.hand.append(split_src); p1.hand.append(ss)
	game_manager.rpc_request_play_spell_choice(ss.inst_id, "MANA", { "hand_inst_id": split_src.inst_id })
	assert(p1.hand[-1].attack == 2 and p1.hand[-1].health == 3 and p1.hand[-2].is_split, "Soul split failed")

	var gp = game_manager._make_hand_card("grimoire_page")
	p1.hand.append(gp)
	var h_sz = p1.hand.size()
	game_manager.rpc_request_play_spell_choice(gp.inst_id, "MANA", { "picks": [0, 1] })
	assert(p1.hand.size() == h_sz + 1, "Grimoire page pick failed")

	var sg = game_manager._make_hand_card("summon_grimoire")
	p1.hand.append(sg)
	var want_id = p1.deck[3]
	game_manager.rpc_request_play_spell_choice(sg.inst_id, "MANA", { "pick": 3 })
	assert(p1.hand.back().card_id == want_id, "Summon grimoire failed")

	p1.graveyard_cards.append("ghoul")
	p1.souls = 4
	var rr = game_manager._make_hand_card("resurrection_ritual")
	p1.hand.append(rr)
	var z_idx = p1.graveyard_cards.size() - 1
	game_manager.rpc_request_play_spell_choice(rr.inst_id, "MANA", { "grave_indices": [z_idx] })
	assert(p1.hand.back().card_id == "ghoul" and p1.souls == 2, "Resurrection ritual failed")

	# Жатва Душ: жертвуем 2 существ (слот 2 и 4) -> +4 души и +3 карты
	var mbs = game_manager._make_hand_card("mass_board_sacrifice")
	p1.hand.append(mbs)
	var h_b = p1.hand.size() - 1
	game_manager.rpc_request_play_spell_choice(mbs.inst_id, "MANA", { "slots": [2, 4] })
	assert(p1.board[2] == null and p1.board[4] == null and p1.hand.size() == h_b + 3, "Mass board sacrifice failed")

	print("ALL_11_REMAINING_AND_LEAD10_OK count=", CardDatabase.CARDS.size())
	get_tree().quit(0)

func _run_headless_bugs_test() -> void:
	# 1. Тест жертвы Кучки Костей (не должна оставлять пустой невидимый слот!)
	_on_play_ai_selected("Тест")
	var p1 = game_manager.game_state.players[1]
	p1.mana = 5
	var heap = CardDatabase.get_card("heap_of_bones")
	heap["inst_id"] = 999
	heap["card_id"] = "heap_of_bones"
	p1.hand.append(heap)
	game_manager._broadcast_state()
	await get_tree().process_frame
	current_game_table._on_card_dropped_on_slot(2, heap)
	await get_tree().process_frame
	assert(p1.board[2] != null and p1.board[2].card_id == "heap_of_bones", "Heap not placed")
	current_game_table._on_sacrifice_clicked(2)
	await get_tree().create_timer(1.25).timeout
	var sv2 = current_game_table.player_slot_views[2]
	assert(p1.board[2] != null and p1.board[2].card_id == "bone_servant", "Servant not spawned")
	assert(sv2.modulate.a > 0.99 and sv2.margin_box.modulate.a > 0.99 and sv2.art_texture.visible, "Slot 2 became invisible!")
	print("BUG1_SACRIFICE_HEAP_VISIBLE_OK servant=", p1.board[2].name)

	# 2. Тест выхода в меню (даже с NetworkManager.disconnect_game + во время хода ИИ!) и повторного входа
	current_game_table._on_end_turn_pressed() # Начался ход ИИ
	await get_tree().create_timer(0.2).timeout
	NetworkManager.disconnect_game() # Симулируем сброс пира как в мультиплеере/меню
	current_game_table._on_exit_to_lobby_pressed()
	await get_tree().process_frame
	_on_play_ai_selected("ТестПовтор")
	await get_tree().process_frame
	var p1_new = game_manager.game_state.players[1]
	var vessel = CardDatabase.get_card("bone_vessel")
	vessel["inst_id"] = 888
	vessel["card_id"] = "bone_vessel"
	p1_new.hand.append(vessel)
	game_manager._broadcast_state()
	await get_tree().process_frame
	current_game_table._on_card_dropped_on_slot(0, vessel)
	await get_tree().process_frame
	assert(p1_new.board[0] != null and p1_new.board[0].card_id == "bone_vessel", "Cannot play card after returning to menu!")
	assert(current_game_table.player_slot_views[0].creature_data != null, "Slot view did not update after re-entry!")
	print("BUG2_MENU_REENTRY_PLAY_OK slot0=", p1_new.board[0].name)
	get_tree().quit(0)

func _run_headless_wraith_test() -> void:
	game_manager.start_match(1, "P1", 2, "P2", true)
	var p1 = game_manager.game_state.players[1]
	var p2 = game_manager.game_state.players[2]
	var start_mana = p1.mana
	p1.board[0] = game_manager._create_board_creature("mana_wraith", 1) # АТК 2
	p2.board[0] = null # Прямой удар (+2 маны)
	p1.board[1] = game_manager._create_board_creature("mana_wraith", 1) # АТК 2
	p2.board[1] = game_manager._create_board_creature("bone_vessel", 2) # Удар по существу (+2 маны)
	await game_manager._resolve_combat_phase()
	# Всего +4 маны с урона, +1 мана с начала следующего цикла (т.к. starter чередуется на P2 -> P1 не ходил, если starter был P1)
	var gained = p1.mana - start_mana
	print("WRAITH_COMBAT_TEST p1_mana_before=%d after=%d gained=%d p1_score=%d" % [start_mana, p1.mana, gained, p1.score])
	assert(gained == 4, "Expected +4 mana from mana_wraith damage!")
	print("WRAITH_COMBAT_OK")
	get_tree().quit(0)

func _run_headless_ai_smoke_test() -> void:
	_on_play_ai_selected("Некромант 1")
	if OS.get_cmdline_user_args().has("--snap-board"):
		var p1 = game_manager.game_state.players[1]
		var p2 = game_manager.game_state.players[2]
		p1.mana = 6
		p1.souls = 3
		p1.board[0] = game_manager._create_board_creature("bone_servant", 1)
		p1.board[1] = game_manager._create_board_creature("wall_of_flesh", 1)
		p1.board[2] = game_manager._create_board_creature("bone_king", 1)
		p2.board[1] = game_manager._create_board_creature("whisper_of_darkness", 2)
		p2.board[2] = game_manager._create_board_creature("mana_wraith", 2)
		game_manager._broadcast_state()
	await get_tree().process_frame
	await get_tree().process_frame
	var gt = current_game_table
	var hc = gt.hand_container
	var min_y := 9999.0
	var max_y := -9999.0
	for cv in gt.hand_card_views:
		min_y = minf(min_y, cv.position.y)
		max_y = maxf(max_y, cv.position.y + cv.size.y)
	print("AI_SMOKE_TEST_OK hand_views=%d slots=%d hand_h=%.1f card_y=%.1f..%.1f" % [gt.hand_card_views.size(), gt.player_slot_views.size(), hc.size.y, min_y, max_y])
	var args = OS.get_cmdline_user_args()
	var snap_idx = args.find("--snap")
	if snap_idx != -1 and snap_idx + 1 < args.size():
		await get_tree().create_timer(0.4).timeout
		var img = get_viewport().get_texture().get_image()
		if img:
			img.save_png(args[snap_idx + 1])
			print("SNAP_SAVED=", args[snap_idx + 1])
	get_tree().quit(0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			var current_mode = DisplayServer.window_get_mode()
			if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or current_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _on_play_ai_selected(player_name: String) -> void:
	main_menu.visible = false
	lobby.visible = false
	deck_browser.visible = false
	
	_load_game_table()
	game_manager.start_match(1, player_name, 2, "Лич-Архивариус", true)

func _on_multiplayer_selected(player_name: String) -> void:
	main_menu.visible = false
	lobby.set_initial_name(player_name)
	lobby.visible = true

func _on_deck_browser_selected() -> void:
	main_menu.visible = false
	deck_browser.visible = true

func _on_back_to_menu() -> void:
	lobby.visible = false
	deck_browser.visible = false
	main_menu.visible = true
	AudioManager.play_music("menu", 1.0)

func _on_lobby_start_game_requested() -> void:
	if NetworkManager.is_host:
		var p1_id = 1
		var p1_name = NetworkManager.players.get(1, {}).get("name", "Некромант 1")
		var p2_id = -1
		var p2_name = "Некромант 2"
		
		for pid in NetworkManager.players.keys():
			if pid != 1:
				p2_id = pid
				p2_name = NetworkManager.players[pid].get("name", "Некромант 2")
				break
				
		if p2_id != -1:
			rpc("load_game_scene")
			game_manager.start_match(p1_id, p1_name, p2_id, p2_name, false)

@rpc("call_local", "reliable")
func load_game_scene() -> void:
	lobby.visible = false
	main_menu.visible = false
	_load_game_table()

func _load_game_table() -> void:
	if current_game_table != null:
		remove_child(current_game_table)
		current_game_table.queue_free()
		current_game_table = null
		
	current_game_table = GAME_TABLE_SCENE.instantiate() as GameTable
	add_child(current_game_table)
	current_game_table.leave_to_lobby_requested.connect(_return_to_menu)
	AudioManager.play_music("battle", 1.0)

func _return_to_menu() -> void:
	game_manager.stop_match()
	if current_game_table != null:
		remove_child(current_game_table)
		current_game_table.queue_free()
		current_game_table = null
	main_menu.visible = true
	AudioManager.play_music("menu", 1.0)

func _on_peer_disconnected(_id: int) -> void:
	if current_game_table != null and not game_manager.is_ai_mode:
		_return_to_menu()
		lobby.status_label.text = "Оппонент отключился от игры."
		lobby.status_label.modulate = Color("#e03131")

func _on_server_disconnected() -> void:
	if current_game_table != null and not game_manager.is_ai_mode:
		_return_to_menu()
		lobby.status_label.text = "Хост закрыл соединение."
		lobby.status_label.modulate = Color("#e03131")
