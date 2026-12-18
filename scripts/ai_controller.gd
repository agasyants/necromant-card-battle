class_name AIController
extends Node

# ИИ-контроллер для соло-режима против бота («Лич-Архивариус»)

var game_manager: GameManager
var ai_id: int = 2
var is_thinking: bool = false

func setup(gm: GameManager, bot_id: int = 2) -> void:
	game_manager = gm
	ai_id = bot_id
	if not game_manager.state_updated.is_connected(_on_state_updated):
		game_manager.state_updated.connect(_on_state_updated)

func _on_state_updated(state: Dictionary) -> void:
	if not game_manager.is_ai_mode:
		return
	
	if state.get("phase") == "PLANNING" and state.get("active_player_id") == ai_id:
		if not is_thinking:
			_take_turn()

func _take_turn() -> void:
	is_thinking = true
	var gen = game_manager._match_generation
	var ai_name = game_manager.game_state.players.get(ai_id, {}).get("name", "ИИ")
	game_manager.rpc("play_action_banner", ai_id, "%s обдумывает ход..." % ai_name, Color("#ffd43b"))
	await get_tree().create_timer(1.0).timeout
	
	if gen != game_manager._match_generation or not game_manager.is_ai_mode or game_manager.game_state.phase != "PLANNING" or game_manager.game_state.active_player_id != ai_id:
		is_thinking = false
		return
	
	var s = game_manager.game_state
	var ai_data = s.players.get(ai_id, {})
	var opp_id = game_manager._get_opponent_id(ai_id)
	var opp_data = s.players.get(opp_id, {})
	
	if ai_data.is_empty():
		is_thinking = false
		return
	
	# Сброс лишних тяжелых карт, если рука забита
	var hand = ai_data.get("hand", [])
	var cur_mana = ai_data.get("mana", 0)
	var cur_souls = ai_data.get("souls", 0)
	if not ai_data.get("has_discarded_this_turn", false) and hand.size() >= 5:
		var discard_candidates = []
		for card in hand:
			if not _can_afford(card, cur_mana, cur_souls) and card.mana_cost >= 4:
				discard_candidates.append(card.inst_id)
		if not discard_candidates.is_empty():
			game_manager.rpc_request_discard_cards(discard_candidates)
			await get_tree().create_timer(1.1).timeout
			if gen != game_manager._match_generation:
				is_thinking = false
				return
	
	# Цикл розыгрыша карт из руки
	var played_any = true
	var max_iterations = 6
	while played_any and max_iterations > 0:
		max_iterations -= 1
		played_any = false
		
		s = game_manager.game_state
		if s.get("phase") != "PLANNING" or s.get("active_player_id") != ai_id:
			break
		ai_data = s.players.get(ai_id, {})
		hand = ai_data.get("hand", [])
		cur_mana = ai_data.get("mana", 0)
		cur_souls = ai_data.get("souls", 0)
		var board = ai_data.get("board", [])
		var opp_board = opp_data.get("board", [])
		
		var empty_slots: Array[int] = []
		for i in range(5):
			if board[i] == null:
				empty_slots.append(i)
		
		if empty_slots.is_empty() or hand.is_empty():
			break
		
		var opp_id_cur = game_manager._get_opponent_id(ai_id)
		opp_data = s.players.get(opp_id_cur, {})
		opp_board = opp_data.get("board", [])
		
		var playable_moves: Array[Dictionary] = []
		for card in hand:
			if not _can_afford(card, cur_mana, cur_souls):
				continue
			if card.get("card_type", "UNIT") == "SPELL":
				var sp = _evaluate_spell(card, ai_data, board, opp_board, game_manager, opp_id_cur)
				if sp.ok:
					sp["card"] = card
					playable_moves.append(sp)
			elif not empty_slots.is_empty():
				var slot = _choose_best_slot(empty_slots, opp_board, card)
				var sc = _score_unit_card(card, hand.size())
				playable_moves.append({ "card": card, "slot": slot, "score": sc })
		
		if playable_moves.is_empty():
			if _try_sacrifice_for_value(ai_data):
				await get_tree().create_timer(1.3).timeout
				while game_manager._is_animating_sacrifice and gen == game_manager._match_generation:
					await get_tree().create_timer(0.1).timeout
				if gen != game_manager._match_generation:
					is_thinking = false
					return
				played_any = true
				continue
			break
		
		playable_moves.sort_custom(func(a, b): return a.score > b.score)
		var best_move = playable_moves[0]
		var chosen_card = best_move.card
		var target_slot = best_move.get("slot", 0)
		
		var pay_mode = chosen_card.pay_mode
		var pay_choice = "MANA"
		if pay_mode == "SOULS":
			pay_choice = "SOULS"
		elif pay_mode == "AND":
			pay_choice = "AND"
		elif pay_mode == "OR":
			if cur_mana >= chosen_card.mana_cost:
				pay_choice = "MANA"
			else:
				pay_choice = "SOULS"
		
		if chosen_card.get("card_type", "UNIT") == "SPELL":
			var st = chosen_card.get("spell_target", "NONE")
			if st in ["CASTLING", "TELEPORT"]:
				game_manager.rpc_request_play_spell_slots(chosen_card.inst_id, best_move.slots, pay_choice)
			elif st in ["HAND_SACRIFICE", "GRIMOIRE_PAGE", "GRIMOIRE_FULL", "RESURRECT_ZOMBIE", "BOARD_SACRIFICE", "SOUL_SPLIT"]:
				game_manager.rpc_request_play_spell_choice(chosen_card.inst_id, pay_choice, best_move.payload)
			else:
				game_manager.rpc_request_play_card(chosen_card.inst_id, target_slot, pay_choice)
		else:
			game_manager.rpc_request_play_card(chosen_card.inst_id, target_slot, pay_choice)
		played_any = true
		await get_tree().create_timer(1.0).timeout
		if gen != game_manager._match_generation:
			is_thinking = false
			return
	
	await get_tree().create_timer(0.85).timeout
	is_thinking = false
	if gen == game_manager._match_generation and game_manager.game_state.active_player_id == ai_id and game_manager.game_state.phase == "PLANNING":
		game_manager.rpc_request_end_turn()

func _score_unit_card(card: Dictionary, hand_size: int) -> int:
	var cid = card.get("id", "")
	var bonus = 3 if cid in ["mana_obelisk", "bone_alchemist", "flesh_golem", "blood_artist", "zombie_demon"] else (2 if cid in ["mana_wraith", "doom_herald", "lesser_lich", "zombie_dragon", "elder_vampire", "soul_trap"] else 0)
	if cid == "hand_archivist":
		bonus += maxi(0, int(hand_size / 2.0) - 1)
	return int(card.get("attack", 0)) * 2 + int(card.get("health", 1)) + int(card.get("mana_cost", 0)) + int(card.get("soul_cost", 0)) + bonus

func _evaluate_spell(card: Dictionary, ai_data: Dictionary, board: Array, opp_board: Array, gm: GameManager, opp_id: int) -> Dictionary:
	var cid = card.get("id", "")
	var st = card.get("spell_target", "NONE")
	if st == "NONE":
		if cid == "rise_of_the_dead":
			var emp = 0
			for b in board:
				if b == null: emp += 1
			return { "ok": emp >= 2, "slot": 0, "score": emp * 4 }
		elif cid == "blessed_ground":
			for i in range(board.size()):
				if board[i] == null:
					return { "ok": true, "slot": 0, "score": 5 }
			return { "ok": false, "slot": 0, "score": 0 }
		elif cid == "mana_storm":
			var opp_mana_units = 0
			for c in opp_board:
				if c != null and c.get("paid_with_mana", false): opp_mana_units += 1
			return { "ok": opp_mana_units >= 2, "slot": 0, "score": opp_mana_units * 4 }
		elif cid == "phylactery_return":
			return { "ok": false, "slot": 0, "score": 0 }
	elif st == "GRIMOIRE_PAGE":
		var deck: Array = ai_data.get("deck", [])
		if not deck.is_empty():
			var picks: Array[int] = [0]
			if deck.size() >= 2:
				picks.append(1)
			return { "ok": true, "slot": 0, "payload": { "picks": picks }, "score": 7 }
	elif st == "GRIMOIRE_FULL":
		var deck: Array = ai_data.get("deck", [])
		if not deck.is_empty():
			return { "ok": true, "slot": 0, "payload": { "pick": 0 }, "score": 8 }
	elif st == "RESURRECT_ZOMBIE":
		var graves: Array = ai_data.get("graveyard_cards", [])
		if int(ai_data.get("souls", 0)) >= 2:
			for gi in range(graves.size()):
				if CardDatabase.get_card(graves[gi]).get("category", "") == "Зомби":
					return { "ok": true, "slot": 0, "payload": { "grave_indices": [gi] }, "score": 6 }
	elif st == "SOUL_SPLIT":
		for hc in ai_data.get("hand", []):
			if hc.inst_id != card.inst_id and hc.get("card_type", "UNIT") == "UNIT" and not hc.get("is_split", false) and int(hc.get("health", 1)) >= 2:
				return { "ok": true, "slot": 0, "payload": { "hand_inst_id": hc.inst_id }, "score": 6 }
	elif st == "TELEPORT":
		var emp_slot = -1
		for i in range(board.size()):
			if board[i] == null and (i >= opp_board.size() or opp_board[i] == null):
				emp_slot = i
				break
		if emp_slot != -1:
			for i in range(board.size()):
				if board[i] != null and int(board[i].base_atk) >= 3 and i < opp_board.size() and opp_board[i] != null:
					return { "ok": true, "slots": [i, emp_slot], "score": 7 }
	elif st == "CASTLING" or st == "HAND_SACRIFICE" or st == "BOARD_SACRIFICE":
		return { "ok": false, "score": 0 }
	elif st == "ALLY_SLOT":
		var best_i = -1
		var best_atk = -1
		for i in range(board.size()):
			var c = board[i]
			if c != null:
				if cid == "return_to_hand":
					if c.current_hp <= 1 and c.base_atk >= 2:
						return { "ok": true, "slot": i, "score": 5 }
				elif cid == "death_god_curse":
					if i < opp_board.size() and opp_board[i] != null and not c.get("force_atk_100", false):
						return { "ok": true, "slot": i, "score": 12 }
				elif int(c.base_atk) > best_atk:
					best_atk = int(c.base_atk)
					best_i = i
		return { "ok": best_i != -1, "slot": best_i, "score": 6 }
	elif st == "ENEMY_EMPTY":
		for i in range(opp_board.size()):
			if opp_board[i] == null:
				return { "ok": true, "slot": i, "score": 4 }
	elif st == "ENEMY_CREATURE":
		for i in range(opp_board.size()):
			var ec = opp_board[i]
			if ec != null:
				if cid != "steal_weak" or gm.get_effective_stats(opp_id, i).hp <= 1:
					return { "ok": true, "slot": i, "score": 9 }
	return { "ok": false, "slot": 0, "score": 0 }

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

func _choose_best_slot(empty_slots: Array[int], opp_board: Array, chosen_card: Dictionary = {}) -> int:
	var cid = chosen_card.get("id", "")
	if cid == "soul_trap":
		var best_s = empty_slots[0]
		var best_hits = -1
		for slot_idx in empty_slots:
			var hits = 0
			for d in [slot_idx - 1, slot_idx, slot_idx + 1]:
				if d >= 0 and d < opp_board.size() and opp_board[d] != null:
					hits += 1
			if hits > best_hits:
				best_hits = hits
				best_s = slot_idx
		return best_s
	if cid == "blood_artist":
		for slot_idx in empty_slots:
			if slot_idx < opp_board.size() and opp_board[slot_idx] != null:
				return slot_idx
	if cid == "possessed_archer":
		var best_s = empty_slots[0]
		var best_adj = -1
		for slot_idx in empty_slots:
			var adj = 0
			for d in [slot_idx - 1, slot_idx + 1]:
				if d >= 0 and d < opp_board.size() and opp_board[d] != null:
					adj += 1
			if adj > best_adj:
				best_adj = adj
				best_s = slot_idx
		return best_s
	# Смертник Праха охотится на самое сильное вражеское существо
	if cid == "ash_martyr":
		var best_slot = -1
		var best_threat = -1
		for slot_idx in empty_slots:
			if slot_idx < opp_board.size() and opp_board[slot_idx] != null:
				var threat = opp_board[slot_idx].base_atk * 2 + opp_board[slot_idx].current_hp
				if threat > best_threat:
					best_threat = threat
					best_slot = slot_idx
		if best_slot != -1:
			return best_slot

	var card_atk = chosen_card.get("attack", 1)
	if card_atk == 0 or cid in ["cursed_shield", "mithril_skeleton", "cultist_bodyguard"]:
		for slot_idx in empty_slots:
			if slot_idx < opp_board.size() and opp_board[slot_idx] != null:
				return slot_idx
		return empty_slots[0]
	
	for slot_idx in empty_slots:
		if slot_idx < opp_board.size() and opp_board[slot_idx] != null:
			if opp_board[slot_idx].base_atk >= 2:
				return slot_idx
				
	for slot_idx in empty_slots:
		if slot_idx < opp_board.size() and opp_board[slot_idx] == null:
			return slot_idx
			
	return empty_slots[0]

func _try_sacrifice_for_value(ai_data: Dictionary) -> bool:
	var board = ai_data.get("board", [])
	for i in range(board.size()):
		var c = board[i]
		if c != null and c.card_id in ["bone_vessel", "animated_utensil", "bone_servant", "grave_rat"] and ai_data.get("souls", 0) < 3:
			game_manager.rpc_request_sacrifice(i)
			return true
	return false
