class_name GameManager
extends Node

# Сервер-авторитетный контроллер игры. Управляет ходами, ресурсами, заклинаниями и боем.

signal state_updated(game_state: Dictionary)
signal log_message_added(msg: String)
signal combat_fx_requested(slot_idx: int, clash_data: Dictionary)
signal draw_card_fx_requested(player_id: int, card_name: String)
signal summon_fx_requested(player_id: int, slot_idx: int, card_name: String, extra_text: String)
signal sacrifice_fx_requested(player_id: int, slot_idx: int, card_name: String, souls_gain: int)
signal action_banner_requested(player_id: int, text: String, accent_color: Color)

const WIN_SCORE = 40
const WIN_LEAD = 10
const SLOTS_COUNT = 5
const TURNS_PER_CYCLE = 3
const STARTING_HAND_SIZE = 3
const DRAW_PER_TURN = 2

var is_ai_mode: bool = false
var ai_controller: AIController = null
var _is_animating_sacrifice: bool = false
var _match_generation: int = 0

var game_state: Dictionary = {
	"phase": "LOBBY",
	"round": 1,
	"turn_in_cycle": 1,
	"cycle_starter_id": 1,
	"active_player_id": 1,
	"p1_id": 1,
	"p2_id": 2,
	"winner_id": 0,
	"win_reason": "",
	"players": {},
	"battle_log": []
}

var next_instance_id: int = 100

func _ready() -> void:
	pass

func stop_match() -> void:
	_match_generation += 1
	_is_animating_sacrifice = false
	is_ai_mode = false
	game_state["phase"] = "LOBBY"
	if ai_controller != null:
		ai_controller.is_thinking = false

func start_match(p1_id: int, p1_name: String, p2_id: int, p2_name: String, vs_ai: bool = false) -> void:
	_match_generation += 1
	is_ai_mode = vs_ai
	_is_animating_sacrifice = false
	next_instance_id = 100
	
	if is_ai_mode:
		if ai_controller == null:
			ai_controller = AIController.new()
			add_child(ai_controller)
		ai_controller.is_thinking = false
		ai_controller.setup(self, p2_id)
	
	game_state = {
		"phase": "PLANNING",
		"round": 1,
		"turn_in_cycle": 1,
		"cycle_starter_id": p1_id,
		"active_player_id": p1_id,
		"p1_id": p1_id,
		"p2_id": p2_id,
		"winner_id": 0,
		"win_reason": "",
		"players": {},
		"battle_log": []
	}
	
	game_state.players[p1_id] = create_player_data(p1_id, p1_name, 1)
	game_state.players[p2_id] = create_player_data(p2_id, p2_name, 0)
	
	for _i in range(STARTING_HAND_SIZE):
		_draw_card_silent(p1_id)
		_draw_card_silent(p2_id)
	
	_add_log("[color=#ffd43b]Матч начался! Победа: перевес 10 очков или 40 очков (+%d карт за ход).[/color]" % DRAW_PER_TURN)
	_add_log("Цикл 1, Ход 1/3. Начинает: %s (Мана: 1)" % p1_name)
	_broadcast_state()

func create_player_data(pid: int, p_name: String, starting_mana: int) -> Dictionary:
	var deck = CardDatabase.create_starter_deck()
	return {
		"id": pid,
		"name": p_name,
		"mana": starting_mana,
		"souls": 0,
		"score": 0,
		"graveyard_count": 0,
		"graveyard_cards": [],
		"turns_taken": 1 if starting_mana > 0 else 0,
		"has_discarded_this_turn": false,
		"totem_used_round": -1,
		"deck": deck,
		"hand": [],
		"board": [null, null, null, null, null],
		"slot_effects": ["", "", "", "", ""]
	}

func _make_hand_card(card_id: String, overrides: Dictionary = {}) -> Dictionary:
	var template = CardDatabase.get_card(card_id)
	if template.is_empty():
		return {}
	template["inst_id"] = next_instance_id
	template["card_id"] = card_id
	template["id"] = card_id
	next_instance_id += 1
	for k in overrides.keys():
		template[k] = overrides[k]
	return template

func _draw_card_silent(player_id: int) -> void:
	var p = game_state.players[player_id]
	if p.deck.is_empty():
		return
	var card_id = p.deck.pop_front()
	var card = _make_hand_card(card_id)
	if not card.is_empty():
		p.hand.append(card)

func _emit_fx(method_name: String, args: Array = []) -> void:
	if is_ai_mode:
		callv(method_name, args)
	else:
		match args.size():
			0: rpc(method_name)
			1: rpc(method_name, args[0])
			2: rpc(method_name, args[0], args[1])
			3: rpc(method_name, args[0], args[1], args[2])
			4: rpc(method_name, args[0], args[1], args[2], args[3])

func _draw_card(player_id: int) -> void:
	var p = game_state.players[player_id]
	if p.deck.is_empty():
		_add_log("[color=#e03131]У игрока %s пуста колода![/color]" % p.name)
		return
	var card_id = p.deck.pop_front()
	var template = _make_hand_card(card_id)
	if template.is_empty():
		return
	p.hand.append(template)
	_add_log("[color=#74c0fc]%s берет карту «%s» (в колоде: %d)[/color]" % [p.name, template.name, p.deck.size()])
	_emit_fx("play_draw_fx", [player_id, template.name])

func play_draw_fx(player_id: int, card_name: String) -> void:
	draw_card_fx_requested.emit(player_id, card_name)

# Эффективный ID способности (Кровавый Художник копирует способность существа напротив)
func _eff_card_id(player_id: int, slot_idx: int) -> String:
	var p = game_state.players.get(player_id, {})
	var board = p.get("board", [])
	if slot_idx < 0 or slot_idx >= board.size():
		return ""
	var c = board[slot_idx]
	if c == null:
		return ""
	if c.card_id != "blood_artist":
		return c.card_id
	var opp_id = _get_opponent_id(player_id)
	var opp_board = game_state.players.get(opp_id, {}).get("board", [])
	if slot_idx < opp_board.size() and opp_board[slot_idx] != null and opp_board[slot_idx].card_id != "blood_artist":
		return opp_board[slot_idx].card_id
	return "blood_artist"

func _get_sender_id() -> int:
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	if is_ai_mode and game_state.active_player_id == 2:
		sender_id = 2
	return sender_id

func _tick_global_turn_effects() -> void:
	for pid in game_state.players.keys():
		var pl = game_state.players[pid]
		for slot_idx in range(SLOTS_COUNT):
			var c = pl.board[slot_idx]
			if c != null and _eff_card_id(pid, slot_idx) == "crystal_ward":
				c["turns_alive"] = int(c.get("turns_alive", 0)) + 1
				if c["turns_alive"] >= 3:
					pl.board[slot_idx] = _create_board_creature("ancient_spirit", pid, true, pl.graveyard_count)
					_add_log("[color=#66d9e8]%s (%s) пробуждается в Древнего Духа (5/4)![/color]" % [c.name, pl.name])
					_emit_fx("play_summon_fx", [pid, slot_idx, "Древний Дух", "пробуждение"])

func _apply_turn_end_effects(ending_player_id: int) -> void:
	var p = game_state.players[ending_player_id]
	var opp_id = _get_opponent_id(ending_player_id)
	var opp = game_state.players[opp_id]
	
	for slot_idx in range(SLOTS_COUNT):
		var c = p.board[slot_idx]
		if c != null and _eff_card_id(ending_player_id, slot_idx) == "possessed":
			var target = opp.board[slot_idx]
			if target != null:
				target.current_hp -= 1
				_add_log("[color=#ff922b]%s (%s) в ярости бьёт %s (-1 HP)![/color]" % [c.name, p.name, target.name])
				if target.current_hp <= 0:
					_kill_creature(opp_id, slot_idx, "от Одержимого")
			else:
				p.score += 1
				_add_log("[color=#ff922b]%s (%s) бьёт напрямую (+1 очко)![/color]" % [c.name, p.name])
			c.current_hp -= 1
			if c.current_hp <= 0:
				_kill_creature(ending_player_id, slot_idx, "от одержимости")
	
	for pid in [ending_player_id, opp_id]:
		var pl = game_state.players[pid]
		for slot_idx in range(SLOTS_COUNT):
			var sc = pl.board[slot_idx]
			if sc != null and int(sc.get("poison", 0)) > 0:
				var pdmg = int(sc.get("poison", 0))
				sc.current_hp -= pdmg
				_add_log("[color=#69db7c]%s теряет %d HP от яда![/color]" % [sc.name, pdmg])
				if sc.current_hp <= 0:
					_kill_creature(pid, slot_idx, "от яда")
	_check_win_condition()

func _start_player_turn(player_id: int) -> void:
	game_state.active_player_id = player_id
	var p = game_state.players[player_id]
	p.turns_taken += 1
	p.mana += 1
	
	_tick_global_turn_effects()
	
	var obelisk_bonus = 0
	for slot_idx in range(SLOTS_COUNT):
		var c = p.board[slot_idx]
		if c != null and _eff_card_id(player_id, slot_idx) == "mana_obelisk":
			obelisk_bonus += 1
	if obelisk_bonus > 0:
		p.mana += obelisk_bonus
		_add_log("[color=#339af0]Обелиск Маны даёт +%d доп. маны игроку %s![/color]" % [obelisk_bonus, p.name])
	
	for slot_idx in range(SLOTS_COUNT):
		var c = p.board[slot_idx]
		if c != null and _eff_card_id(player_id, slot_idx) == "flesh_golem":
			if p.souls > 0:
				p.souls -= 1
				_add_log("[color=#e8590c]%s (%s) поглощает 1 душу.[/color]" % [c.name, p.name])
			else:
				c.current_hp -= 2
				_add_log("[color=#ff6b6b]%s (%s) голодает без душ (-2 HP)![/color]" % [c.name, p.name])
				if c.current_hp <= 0:
					_kill_creature(player_id, slot_idx, "от голода")
	
	p.has_discarded_this_turn = false
	for _d in range(DRAW_PER_TURN):
		_draw_card(player_id)

func _create_board_creature(card_id: String, owner_id: int, paid_mana: bool = true, grave_base: int = 0) -> Dictionary:
	var template = CardDatabase.get_card(card_id)
	var inst = {
		"inst_id": next_instance_id,
		"card_id": card_id,
		"owner_id": owner_id,
		"name": template.name,
		"category": template.category,
		"base_atk": template.attack,
		"base_hp": template.health,
		"current_hp": template.health,
		"desc": template.desc,
		"color": template.color,
		"atk_bonus": 0,
		"poison": 0,
		"summon_graveyard": grave_base,
		"paid_with_mana": paid_mana,
		"force_atk_100": false,
		"no_direct_dmg": false,
		"turns_alive": 0,
		"totem_revives": 0
	}
	next_instance_id += 1
	return inst

func _place_creature_in_slot(player_id: int, slot_idx: int, creature: Dictionary) -> bool:
	var p = game_state.players[player_id]
	p.board[slot_idx] = creature
	var eff = p.slot_effects[slot_idx] if slot_idx < p.slot_effects.size() else ""
	if eff == "BLESSED":
		p.slot_effects[slot_idx] = ""
		creature.base_atk += 1
		creature.base_hp += 1
		creature.current_hp += 1
		_add_log("[color=#ffd43b]Благословенная ячейка %d усиливает %s (+1/+1)![/color]" % [slot_idx + 1, creature.name])
	elif eff == "CURSED":
		p.slot_effects[slot_idx] = ""
		creature.current_hp -= 1
		_add_log("[color=#ff6b6b]Проклятая земля ранит %s (-1 HP)![/color]" % creature.name)
		if creature.current_hp <= 0:
			_kill_creature(player_id, slot_idx, "от проклятой земли")
			return false
	return true

func get_effective_stats(player_id: int, slot_idx: int) -> Dictionary:
	if not game_state.players.has(player_id):
		return { "atk": 0, "hp": 0 }
	var p = game_state.players[player_id]
	if slot_idx < 0 or slot_idx >= p.board.size():
		return { "atk": 0, "hp": 0 }
	var c = p.board[slot_idx]
	if c == null:
		return { "atk": 0, "hp": 0 }
	
	var opp_id = _get_opponent_id(player_id)
	var opp = game_state.players.get(opp_id, {})
	var eff_id = _eff_card_id(player_id, slot_idx)
	var atk = int(c.base_atk) + int(c.get("atk_bonus", 0))
	var hp = int(c.current_hp)
	
	if eff_id == "bone_golem":
		var deaths_since = maxi(0, int(p.graveyard_count) - int(c.get("summon_graveyard", 0)))
		atk += mini(6, deaths_since)
	elif eff_id == "hand_archivist":
		atk += int(p.hand.size() / 2)
	elif eff_id == "mist_reaper":
		for pid in game_state.players.keys():
			var pl = game_state.players[pid]
			for s_idx in range(pl.board.size()):
				var sc = pl.board[s_idx]
				if sc != null and sc.category == "Призрак" and not (pid == player_id and s_idx == slot_idx):
					atk += 1
	elif eff_id == "zombie_horde":
		for sc in p.board:
			if sc != null and sc.category == "Зомби":
				atk += 1
	elif eff_id == "soul_ripper":
		atk += mini(6, int(opp.get("souls", 0)))
	elif eff_id == "cursed_elemental":
		atk += int(ceili(float(p.mana) * 0.5))
	
	var has_king = false
	for k_slot in range(p.board.size()):
		if p.board[k_slot] != null and _eff_card_id(player_id, k_slot) == "bone_king":
			has_king = true
			break
	if has_king and c.category == "Скелет" and c.card_id != "bone_king":
		atk += 1
	
	for n_idx in [slot_idx - 1, slot_idx + 1]:
		if n_idx >= 0 and n_idx < SLOTS_COUNT:
			var neighbor = p.board[n_idx]
			if neighbor != null and _eff_card_id(player_id, n_idx) == "wall_of_flesh":
				atk += 1
				hp += 1
	
	var opp_board = opp.get("board", [])
	if slot_idx < opp_board.size() and opp_board[slot_idx] != null and _eff_card_id(opp_id, slot_idx) == "cursed_shield":
		atk = int(atk / 2.0)
	
	if c.get("force_atk_100", false):
		atk = 100
	
	return { "atk": maxi(0, atk), "hp": hp }

# --- ОПЛАТА И РОЗЫГРЫШ ---

func _find_and_calc_cost(p: Dictionary, card_inst_id: int, payment_choice: String) -> Dictionary:
	for i in range(p.hand.size()):
		var card_data = p.hand[i]
		if card_data.inst_id == card_inst_id:
			var mana_needed = 0
			var souls_needed = 0
			var pay_mode = card_data.get("pay_mode", "MANA")
			if pay_mode == "MANA":
				mana_needed = int(card_data.get("mana_cost", 0))
			elif pay_mode == "SOULS":
				souls_needed = int(card_data.get("soul_cost", 0))
			elif pay_mode == "AND":
				mana_needed = int(card_data.get("mana_cost", 0))
				souls_needed = int(card_data.get("soul_cost", 0))
			elif pay_mode == "OR":
				if payment_choice == "SOULS":
					souls_needed = int(card_data.get("soul_cost", 0))
				else:
					mana_needed = int(card_data.get("mana_cost", 0))
			if p.mana < mana_needed or p.souls < souls_needed:
				return {}
			return { "index": i, "card": card_data, "mana": mana_needed, "souls": souls_needed }
	return {}

@rpc("any_peer", "call_local", "reliable")
func rpc_request_play_card(card_inst_id: int, slot_idx: int, payment_choice: String) -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = _get_sender_id()
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id or _is_animating_sacrifice:
		return
	
	var p = game_state.players[sender_id]
	var opp_id = _get_opponent_id(sender_id)
	var opp = game_state.players[opp_id]
	if slot_idx < 0 or slot_idx >= SLOTS_COUNT:
		return
	
	var res = _find_and_calc_cost(p, card_inst_id, payment_choice)
	if res.is_empty():
		return
	var card_index: int = res.index
	var card_data: Dictionary = res.card
	var mana_needed: int = res.mana
	var souls_needed: int = res.souls
	
	var is_spell = (card_data.get("card_type", "UNIT") == "SPELL")
	var spell_target = card_data.get("spell_target", "NONE")
	var cid = card_data.get("card_id", card_data.get("id", ""))
	
	if not is_spell:
		if p.board[slot_idx] != null:
			return
	else:
		if spell_target == "ALLY_SLOT" and p.board[slot_idx] == null:
			return
		elif spell_target == "ENEMY_EMPTY" and opp.board[slot_idx] != null:
			return
		elif spell_target == "ENEMY_CREATURE":
			if opp.board[slot_idx] == null:
				return
			if cid == "steal_weak" and get_effective_stats(opp_id, slot_idx).hp > 1:
				_add_log("[color=#ff6b6b]Подчинение Слабых действует только на существ с 1 HP![/color]")
				return
	
	p.mana -= mana_needed
	p.souls -= souls_needed
	p.hand.remove_at(card_index)
	
	if is_spell:
		var msg = _cast_spell(sender_id, cid, slot_idx)
		_check_win_condition()
		_broadcast_state()
		var spell_accent = Color("#b197fc") if sender_id == game_state.p1_id else Color("#ff8787")
		_emit_fx("play_action_banner", [sender_id, "%s применяет «%s»%s" % [p.name, card_data.name, (" (%s)" % msg) if msg != "" else ""], spell_accent])
		return
	
	var creature = _create_board_creature(cid, sender_id, mana_needed > 0, p.graveyard_count)
	if int(card_data.get("totem_revives", 0)) > 0:
		creature["totem_revives"] = int(card_data.get("totem_revives", 0))
	if card_data.get("is_split", false):
		creature["base_atk"] = card_data.get("attack", 0)
		creature["base_hp"] = card_data.get("health", 1)
		creature["current_hp"] = card_data.get("health", 1)
	
	_add_log("[color=#4dabf7]%s призывает %s в слот %d.[/color]" % [p.name, creature.name, slot_idx + 1])
	var survived_entry = _place_creature_in_slot(sender_id, slot_idx, creature)
	var extra_fx = _trigger_on_play(sender_id, slot_idx, creature) if survived_entry else "погиб от земли"
	_check_win_condition()
	_broadcast_state()
	_emit_fx("play_summon_fx", [sender_id, slot_idx, creature.name, extra_fx])
	var accent = Color("#4dabf7") if sender_id == game_state.p1_id else Color("#ff8787")
	var banner_msg = "%s выставляет «%s» в слот %d" % [p.name, creature.name, slot_idx + 1]
	if extra_fx != "":
		banner_msg += " (%s)" % extra_fx
	_emit_fx("play_action_banner", [sender_id, banner_msg, accent])

@rpc("any_peer", "call_local", "reliable")
func rpc_request_play_spell_slots(card_inst_id: int, slots: Array, payment_choice: String) -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = _get_sender_id()
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id or _is_animating_sacrifice:
		return
	if slots.size() != 2:
		return
	var s0 = int(slots[0])
	var s1 = int(slots[1])
	if s0 < 0 or s0 >= SLOTS_COUNT or s1 < 0 or s1 >= SLOTS_COUNT or s0 == s1:
		return
	
	var p = game_state.players[sender_id]
	var res = _find_and_calc_cost(p, card_inst_id, payment_choice)
	if res.is_empty():
		return
	var card_data: Dictionary = res.card
	var cid = card_data.get("card_id", card_data.get("id", ""))
	if cid == "castling":
		if p.board[s0] == null or p.board[s1] == null:
			return
	elif cid == "teleportation":
		if p.board[s0] == null or p.board[s1] != null:
			return
	else:
		return
	
	p.mana -= int(res.mana)
	p.souls -= int(res.souls)
	p.hand.remove_at(int(res.index))
	
	var banner_info = ""
	if cid == "castling":
		var tmp = p.board[s0]
		p.board[s0] = p.board[s1]
		p.board[s1] = tmp
		_add_log("[color=#adb5bd]%s применяет Рокировку: слоты %d и %d меняются местами![/color]" % [p.name, s0 + 1, s1 + 1])
		banner_info = "слоты %d <-> %d" % [s0 + 1, s1 + 1]
	elif cid == "teleportation":
		var moved = p.board[s0]
		p.board[s0] = null
		_place_creature_in_slot(sender_id, s1, moved)
		_add_log("[color=#66d9e8]%s телепортирует %s в слот %d![/color]" % [p.name, moved.name, s1 + 1])
		banner_info = "%s -> слот %d" % [moved.name, s1 + 1]
	
	_check_win_condition()
	_broadcast_state()
	var accent = Color("#66d9e8") if sender_id == game_state.p1_id else Color("#ff8787")
	_emit_fx("play_action_banner", [sender_id, "%s применяет «%s» (%s)" % [p.name, card_data.name, banner_info], accent])

@rpc("any_peer", "call_local", "reliable")
func rpc_request_play_spell_choice(card_inst_id: int, payment_choice: String, payload: Dictionary) -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = _get_sender_id()
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id or _is_animating_sacrifice:
		return
	
	var p = game_state.players[sender_id]
	var opp_id = _get_opponent_id(sender_id)
	var opp = game_state.players[opp_id]
	var res = _find_and_calc_cost(p, card_inst_id, payment_choice)
	if res.is_empty():
		return
	var card_data: Dictionary = res.card
	var cid = card_data.get("card_id", card_data.get("id", ""))
	
	var note = ""
	if cid == "hand_sacrifice":
		var discard_ids: Array = payload.get("discard_ids", [])
		var t_slot: int = int(payload.get("target_slot", -1))
		if discard_ids.is_empty() or t_slot < 0 or t_slot >= SLOTS_COUNT or opp.board[t_slot] == null:
			return
		var rem_indices: Array[int] = []
		for i in range(p.hand.size()):
			var hc = p.hand[i]
			if hc.inst_id != card_inst_id and discard_ids.has(hc.inst_id):
				rem_indices.append(i)
		if rem_indices.is_empty():
			return
		p.mana -= int(res.mana)
		p.souls -= int(res.souls)
		# Удаляем и сброшенные карты, и сам спелл (с конца)
		rem_indices.append(int(res.index))
		rem_indices.sort()
		rem_indices.reverse()
		var sac_count = rem_indices.size() - 1
		for idx in rem_indices:
			var removed = p.hand[idx]
			if removed.inst_id != card_inst_id:
				p.graveyard_cards.append(removed.get("card_id", removed.get("id", "")))
				p.graveyard_count += 1
			p.hand.remove_at(idx)
		var dmg = int(sac_count * (sac_count + 1) / 2.0)
		var target_c = opp.board[t_slot]
		target_c.current_hp -= dmg
		_add_log("[color=#e03131]%s сбрасывает %d карт для Кровавого Дара: %d урона по %s![/color]" % [p.name, sac_count, dmg, target_c.name])
		if target_c.current_hp <= 0:
			_kill_creature(opp_id, t_slot, "от Кровавого Дара")
		note = "-%d HP (%d карт)" % [dmg, sac_count]
		
	elif cid == "grimoire_page":
		var picks: Array = payload.get("picks", [])
		var top_n = mini(5, p.deck.size())
		if top_n == 0:
			return
		var unique_picks: Array[int] = []
		for idx_v in picks:
			var iv = int(idx_v)
			if iv >= 0 and iv < top_n and not unique_picks.has(iv) and unique_picks.size() < 2:
				unique_picks.append(iv)
		p.mana -= int(res.mana)
		p.souls -= int(res.souls)
		p.hand.remove_at(int(res.index))
		var top_cards: Array = []
		for _i in range(top_n):
			top_cards.append(p.deck.pop_front())
		for i in range(top_n):
			if unique_picks.has(i):
				p.hand.append(_make_hand_card(top_cards[i]))
			else:
				p.deck.append(top_cards[i])
		_add_log("[color=#74c0fc]%s читает Страницу Гримуара и берёт %d карт из 5![/color]" % [p.name, unique_picks.size()])
		note = "+%d карт" % unique_picks.size()
		
	elif cid == "summon_grimoire":
		if p.deck.is_empty():
			return
		var pick: int = int(payload.get("pick", -1))
		if pick < 0 or pick >= p.deck.size():
			return
		p.mana -= int(res.mana)
		p.souls -= int(res.souls)
		p.hand.remove_at(int(res.index))
		var chosen_id = p.deck[pick]
		p.deck.remove_at(pick)
		p.deck.shuffle()
		var added = _make_hand_card(chosen_id)
		p.hand.append(added)
		_add_log("[color=#9c88ff]%s призывает из Гримуара карту «%s»![/color]" % [p.name, added.name])
		note = added.name
		
	elif cid == "resurrection_ritual":
		var g_indices: Array = payload.get("grave_indices", [])
		var valid_idx: Array[int] = []
		for idx_v in g_indices:
			var iv = int(idx_v)
			if iv >= 0 and iv < p.graveyard_cards.size() and not valid_idx.has(iv):
				var tpl = CardDatabase.get_card(p.graveyard_cards[iv])
				if tpl.get("category", "") == "Зомби":
					valid_idx.append(iv)
		if valid_idx.is_empty():
			return
		var souls_needed_total = int(res.souls) + valid_idx.size() * 2
		if p.souls < souls_needed_total:
			return
		p.mana -= int(res.mana)
		p.souls -= souls_needed_total
		p.hand.remove_at(int(res.index))
		valid_idx.sort()
		valid_idx.reverse()
		for iv in valid_idx:
			var zid = p.graveyard_cards[iv]
			p.graveyard_cards.remove_at(iv)
			p.hand.append(_make_hand_card(zid))
		p.graveyard_count = p.graveyard_cards.size()
		_add_log("[color=#51cf66]%s воскрешает в руку %d зомби (-%d душ)![/color]" % [p.name, valid_idx.size(), valid_idx.size() * 2])
		note = "+%d зомби" % valid_idx.size()
		
	elif cid == "mass_board_sacrifice":
		var s_slots: Array = payload.get("slots", [])
		var valid_slots: Array[int] = []
		for s_v in s_slots:
			var sv = int(s_v)
			if sv >= 0 and sv < SLOTS_COUNT and p.board[sv] != null and not valid_slots.has(sv):
				valid_slots.append(sv)
		if valid_slots.is_empty():
			return
		p.mana -= int(res.mana)
		p.souls -= int(res.souls)
		p.hand.remove_at(int(res.index))
		for sv in valid_slots:
			_kill_creature(sender_id, sv, "через жертву")
		var draw_cnt = int(floor(float(valid_slots.size()) * 1.5))
		for _d in range(draw_cnt):
			_draw_card_silent(sender_id)
		_add_log("[color=#f06595]Жатва Душ (%s): пожертвовано %d существ -> +%d карт![/color]" % [p.name, valid_slots.size(), draw_cnt])
		note = "-%d существ / +%d карт" % [valid_slots.size(), draw_cnt]
		
	elif cid == "soul_split":
		var target_hand_id: int = int(payload.get("hand_inst_id", -1))
		if target_hand_id == card_inst_id:
			return
		var t_idx = -1
		for i in range(p.hand.size()):
			var hc = p.hand[i]
			if hc.inst_id == target_hand_id and hc.get("card_type", "UNIT") == "UNIT" and not hc.get("is_split", false):
				t_idx = i
				break
		if t_idx == -1:
			return
		var orig = p.hand[t_idx]
		var orig_cid = orig.get("card_id", orig.get("id", ""))
		p.mana -= int(res.mana)
		p.souls -= int(res.souls)
		var del_indices = [int(res.index), t_idx]
		del_indices.sort()
		del_indices.reverse()
		for di in del_indices:
			p.hand.remove_at(di)
		var new_atk = int(int(orig.get("attack", 0)) / 2.0)
		var new_hp = maxi(1, int(int(orig.get("health", 1)) / 2.0))
		for _c in range(2):
			p.hand.append(_make_hand_card(orig_cid, {
				"name": "%s (Осколок)" % orig.name,
				"attack": new_atk,
				"health": new_hp,
				"is_split": true
			}))
		_add_log("[color=#b197fc]Разделение Души: «%s» распадается на 2 копии (%d/%d)![/color]" % [orig.name, new_atk, new_hp])
		note = "2x %d/%d" % [new_atk, new_hp]
	else:
		return
	
	_check_win_condition()
	_broadcast_state()
	var accent = Color("#b197fc") if sender_id == game_state.p1_id else Color("#ff8787")
	_emit_fx("play_action_banner", [sender_id, "%s применяет «%s» (%s)" % [p.name, card_data.name, note], accent])

func _cast_spell(player_id: int, cid: String, slot_idx: int) -> String:
	var p = game_state.players[player_id]
	var opp_id = _get_opponent_id(player_id)
	var opp = game_state.players[opp_id]
	
	if cid == "flesh_fortify":
		var c = p.board[slot_idx]
		c.base_hp += 2
		c.current_hp += 2
		_add_log("[color=#f06595]Живая Броня даёт %s +2 HP![/color]" % c.name)
		_emit_fx("play_summon_fx", [player_id, slot_idx, c.name, "+2 HP"])
		return "+2 HP"
	elif cid == "return_to_hand":
		var c = p.board[slot_idx]
		p.board[slot_idx] = null
		p.hand.append(_make_hand_card(c.card_id))
		_add_log("[color=#74c0fc]%s возвращается в руку %s![/color]" % [c.name, p.name])
		return "в руку"
	elif cid == "cursed_ground":
		opp.slot_effects[slot_idx] = "CURSED"
		_add_log("[color=#ff6b6b]Ячейка %d врага проклята![/color]" % (slot_idx + 1))
		return "слот %d" % (slot_idx + 1)
	elif cid == "blessed_ground":
		var empty_slots: Array[int] = []
		for i in range(SLOTS_COUNT):
			if p.board[i] == null and p.slot_effects[i] == "":
				empty_slots.append(i)
		if empty_slots.is_empty():
			for i in range(SLOTS_COUNT):
				if p.board[i] == null:
					empty_slots.append(i)
		if not empty_slots.is_empty():
			var pick = empty_slots[randi() % empty_slots.size()]
			p.slot_effects[pick] = "BLESSED"
			_add_log("[color=#ffd43b]Ваша ячейка %d стала благословенной (+1/+1)![/color]" % (pick + 1))
			return "слот %d" % (pick + 1)
		return "нет мест"
	elif cid == "steal_weak":
		var ec = opp.board[slot_idx]
		opp.board[slot_idx] = null
		p.hand.append(_make_hand_card(ec.card_id))
		_add_log("[color=#b197fc]Подчинение Слабых переманивает %s в руку %s![/color]" % [ec.name, p.name])
		return "украден %s" % ec.name
	elif cid == "mana_storm":
		var hits = 0
		for pid in [player_id, opp_id]:
			var pl = game_state.players[pid]
			for i in range(SLOTS_COUNT):
				var sc = pl.board[i]
				if sc != null and sc.get("paid_with_mana", false):
					hits += 1
					sc.current_hp -= 2
					if sc.current_hp <= 0:
						_kill_creature(pid, i, "от Бури Маны")
		_add_log("[color=#339af0]Буря Маны наносит 2 урона (%d существам за ману)![/color]" % hits)
		return "%d целей" % hits
	elif cid == "phylactery_return":
		for i in range(SLOTS_COUNT):
			if p.board[i] != null:
				_kill_creature(player_id, i, "в филактерию")
		p.mana += 4
		p.souls += 4
		_add_log("[color=#9c88ff]Уход в Филактерию: +4 маны и +4 души![/color]")
		return "+4 маны/+4 души"
	elif cid == "rise_of_the_dead":
		var summoned = 0
		for i in range(SLOTS_COUNT):
			if p.board[i] == null:
				var z = _create_board_creature("zombie_token", player_id, false, p.graveyard_count)
				_place_creature_in_slot(player_id, i, z)
				summoned += 1
		_add_log("[color=#51cf66]Восстание Мёртвых поднимает %d зомби![/color]" % summoned)
		return "+%d зомби" % summoned
	elif cid == "death_god_curse":
		var c = p.board[slot_idx]
		c["force_atk_100"] = true
		c["no_direct_dmg"] = true
		_add_log("[color=#e03131]%s получает Проклятье Бога Смерти (АТК 100, не бьёт в лицо)![/color]" % c.name)
		_emit_fx("play_summon_fx", [player_id, slot_idx, c.name, "АТК 100!"])
		return "АТК 100"
	return ""

func _trigger_on_play(player_id: int, slot_idx: int, creature: Dictionary) -> String:
	var opp_id = _get_opponent_id(player_id)
	var opp = game_state.players[opp_id]
	var p = game_state.players[player_id]
	var fx_note = ""
	var eff_id = _eff_card_id(player_id, slot_idx)
	
	if eff_id == "whisper_of_darkness":
		if opp.score > 0:
			opp.score -= 1
			_add_log("[color=#b197fc]Шёпот Тьмы отнимает 1 очко у %s![/color]" % opp.name)
			fx_note = "-1 очко врагу"
		_check_win_condition()
	elif eff_id == "shadow_assassin":
		var opp_c = opp.board[slot_idx]
		if opp_c != null:
			opp_c.current_hp -= 1
			_add_log("[color=#b197fc]Тень Склепа наносит 1 урон вражескому %s![/color]" % opp_c.name)
			fx_note = "-1 HP по %s" % opp_c.name
			if opp_c.current_hp <= 0:
				_kill_creature(opp_id, slot_idx, "от Тени Склепа")
				_check_win_condition()
	elif eff_id == "bone_alchemist":
		p.mana += 2
		_add_log("[color=#74c0fc]Алхимик Костей синтезирует +2 маны![/color]")
		fx_note = "+2 маны"
	elif eff_id == "death_knight":
		p.souls += 1
		_add_log("[color=#ff8787]Рыцарь Смерти дарует +1 душу при выходе![/color]")
		fx_note = "+1 душа"
	elif eff_id == "bone_devourer":
		var devoured = 0
		for pid in [player_id, opp_id]:
			var pl = game_state.players[pid]
			for s_idx in range(SLOTS_COUNT):
				if pid == player_id and s_idx == slot_idx:
					continue
				var target_c = pl.board[s_idx]
				if target_c != null and target_c.category == "Скелет":
					devoured += 1
					_kill_creature(pid, s_idx, "пожран Падальщиком")
		if devoured > 0:
			var hp_bonus = devoured * 2
			creature.base_hp += hp_bonus
			creature.current_hp += hp_bonus
			_check_win_condition()
			_add_log("[color=#ff8787]Падальщик Склепа поглощает %d скелетов (+%d HP)![/color]" % [devoured, hp_bonus])
			fx_note = "+%d HP (%d скел.)" % [hp_bonus, devoured]
	elif eff_id == "zombie_demon":
		var weak_slot = -1
		var weak_score = 99999
		for s_idx in range(SLOTS_COUNT):
			if s_idx == slot_idx:
				continue
			var ally = p.board[s_idx]
			if ally != null and ally.category == "Зомби":
				var sc = int(ally.base_atk) + int(ally.current_hp)
				if sc < weak_score:
					weak_score = sc
					weak_slot = s_idx
		if weak_slot != -1:
			var victim = p.board[weak_slot]
			var st = get_effective_stats(player_id, weak_slot)
			creature.base_atk += st.atk
			creature.base_hp += st.hp
			creature.current_hp += st.hp
			_kill_creature(player_id, weak_slot, "поглощён Демоном")
			_add_log("[color=#2b8a3e]%s поглощает %s (+%d/+%d)![/color]" % [creature.name, victim.name, st.atk, st.hp])
			fx_note = "+%d/+%d" % [st.atk, st.hp]
	elif eff_id == "soul_trap":
		var absorbed = 0
		for pid in [player_id, opp_id]:
			var pl = game_state.players[pid]
			for s_idx in range(SLOTS_COUNT):
				if pid == player_id and s_idx == slot_idx:
					continue
				var gc = pl.board[s_idx]
				if gc != null and gc.category == "Призрак":
					absorbed += 1
					pl.board[s_idx] = null
					pl.graveyard_count += 1
					pl.graveyard_cards.append(gc.card_id)
		if absorbed > 0:
			p.souls += absorbed
		var dmg = 2 + absorbed
		for a_slot in [slot_idx - 1, slot_idx + 1]:
			if a_slot >= 0 and a_slot < SLOTS_COUNT and p.board[a_slot] != null:
				var ac = p.board[a_slot]
				ac.current_hp -= dmg
				if ac.current_hp <= 0:
					_kill_creature(player_id, a_slot, "от Ловушки Душ")
		for t_slot in [slot_idx - 1, slot_idx, slot_idx + 1]:
			if t_slot >= 0 and t_slot < SLOTS_COUNT and opp.board[t_slot] != null:
				var ec = opp.board[t_slot]
				ec.current_hp -= dmg
				if ec.current_hp <= 0:
					_kill_creature(opp_id, t_slot, "от Ловушки Душ")
		_check_win_condition()
		_add_log("[color=#5c7cfa]Ловушка Душ забирает %d призраков (+%d душ) и взрывается на %d урона![/color]" % [absorbed, absorbed, dmg])
		fx_note = "+%d душ, взрыв %d" % [absorbed, dmg]
	return fx_note

@rpc("any_peer", "call_local", "reliable")
func rpc_request_discard_cards(card_inst_ids: Array) -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = _get_sender_id()
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id:
		return
	
	var p = game_state.players[sender_id]
	if p.has_discarded_this_turn or card_inst_ids.is_empty():
		return
	
	var discarded_names = []
	var to_remove = []
	var returned_card_ids = []
	for i in range(p.hand.size()):
		var card = p.hand[i]
		if card_inst_ids.has(card.inst_id):
			to_remove.append(i)
			discarded_names.append(card.name)
			returned_card_ids.append(card.get("card_id", card.get("id", "")))
	if to_remove.is_empty():
		return
	
	to_remove.reverse()
	for idx in to_remove:
		p.hand.remove_at(idx)
	for cid in returned_card_ids:
		p.deck.append(cid)
	
	p.has_discarded_this_turn = true
	var count_to_draw = to_remove.size()
	for _i in range(count_to_draw):
		_draw_card_silent(sender_id)
	
	_add_log("[color=#74c0fc]%s заменяет %d карт: [%s]. Пришли новые карты![/color]" % [p.name, count_to_draw, ", ".join(discarded_names)])
	_emit_fx("play_draw_fx", [sender_id, "Замена: +%d" % count_to_draw])
	_emit_fx("play_action_banner", [sender_id, "%s меняет %d карт(ы) из руки" % [p.name, count_to_draw], Color("#74c0fc")])
	_broadcast_state()

@rpc("any_peer", "call_local", "reliable")
func rpc_request_sacrifice(slot_idx: int) -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = _get_sender_id()
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id or _is_animating_sacrifice:
		return
	
	var p = game_state.players[sender_id]
	if slot_idx < 0 or slot_idx >= SLOTS_COUNT or p.board[slot_idx] == null:
		return
	
	var gen = _match_generation
	var creature = p.board[slot_idx]
	var c_name = creature.name
	var eff_id = _eff_card_id(sender_id, slot_idx)
	var cid = creature.get("card_id", "")
	var souls_gain = 3 if eff_id in ["bone_servant", "bone_vessel", "death_knight"] else 2
	
	_is_animating_sacrifice = true
	_add_log("[color=#ff6b6b]%s приносит в жертву %s (+%d душ)![/color]" % [p.name, c_name, souls_gain])
	_emit_fx("play_action_banner", [sender_id, "%s приносит в жертву «%s» (+%d душ)!" % [p.name, c_name, souls_gain], Color("#ff6b6b")])
	_emit_fx("play_sacrifice_fx", [sender_id, slot_idx, c_name, souls_gain])
	
	await get_tree().create_timer(0.95).timeout
	_is_animating_sacrifice = false
	if gen != _match_generation or game_state.phase != "PLANNING":
		return
	
	var was_heap = (eff_id == "heap_of_bones" or cid == "heap_of_bones")
	_kill_creature(sender_id, slot_idx, "через жертву")
	_broadcast_state()
	if was_heap and p.board[slot_idx] != null:
		_emit_fx("play_summon_fx", [sender_id, slot_idx, p.board[slot_idx].name, "из обломков"])

func _kill_creature(player_id: int, slot_idx: int, cause: String = "") -> void:
	var p = game_state.players[player_id]
	var c = p.board[slot_idx]
	if c == null:
		return
	var eff_id = _eff_card_id(player_id, slot_idx)
	
	p.board[slot_idx] = null
	p.graveyard_count += 1
	p.graveyard_cards.append(c.card_id)
	
	var is_sacrifice = (cause == "через жертву")
	var souls_earned = 2 if is_sacrifice else 1
	if eff_id in ["bone_servant", "bone_vessel", "death_knight"]:
		souls_earned += 1
	
	var companion_absorbed = false
	for s_idx in range(SLOTS_COUNT):
		var ally = p.board[s_idx]
		if ally != null and _eff_card_id(player_id, s_idx) == "soul_companion":
			ally.base_atk += 1
			ally.base_hp += 1
			ally.current_hp += 1
			souls_earned = maxi(0, souls_earned - 1)
			companion_absorbed = true
			_add_log("[color=#99e9f2]%s поглощает душу %s (+1/+1)![/color]" % [ally.name, c.name])
			break
	
	if souls_earned > 0:
		p.souls += souls_earned
		_add_log("Душа %s освобождена (+%d душ)." % [c.name, souls_earned])
	elif not companion_absorbed:
		p.souls += 1
	
	if c.category == "Скелет":
		for s_idx in range(SLOTS_COUNT):
			var ally = p.board[s_idx]
			if ally != null and _eff_card_id(player_id, s_idx) == "ancient_bone_dragon":
				ally.atk_bonus = int(ally.get("atk_bonus", 0)) + 1
				_add_log("[color=#e9ecef]%s усиливается (+1 АТК)![/color]" % ally.name)
	
	if c.category == "Скелет" and c.card_id != "bone_totem":
		var has_totem = false
		for s_idx in range(SLOTS_COUNT):
			if p.board[s_idx] != null and _eff_card_id(player_id, s_idx) == "bone_totem":
				has_totem = true
				break
		if has_totem:
			var revives = int(c.get("totem_revives", 0)) + 1
			var base_tpl = CardDatabase.get_card(c.card_id)
			var base_mode = str(base_tpl.get("pay_mode", "MANA"))
			var next_mode = base_mode
			var next_mana = int(base_tpl.get("mana_cost", 0))
			var next_souls = int(base_tpl.get("soul_cost", 0))
			if base_mode == "FREE":
				next_mode = "MANA"
				next_mana = 2 * revives
			elif base_mode == "MANA" or base_mode == "AND":
				next_mana += 2 * revives
			elif base_mode == "SOULS":
				next_souls += 2 * revives
			elif base_mode == "OR":
				next_mana += 2 * revives
				next_souls += 2 * revives
			var reborn = _make_hand_card(c.card_id, {
				"pay_mode": next_mode,
				"mana_cost": next_mana,
				"soul_cost": next_souls,
				"totem_revives": revives
			})
			p.hand.append(reborn)
			_add_log("[color=#ffd43b]Костяной Тотем возвращает %s в руку (цена +%d)![/color]" % [c.name, 2 * revives])
	
	if eff_id == "heap_of_bones":
		p.board[slot_idx] = _create_board_creature("bone_servant", player_id, false, p.graveyard_count)
		_add_log("[color=#adb5bd]Из обломков собирается Костяной Слуга (1/1)![/color]")
	elif eff_id == "lesser_lich":
		p.hand.append(_make_hand_card(c.card_id))
		_add_log("[color=#b197fc]Филактерия возвращает %s в руку %s![/color]" % [c.name, p.name])
	elif eff_id == "doom_herald":
		_add_log("[color=#51cf66]%s приносит 2 карты игроку %s![/color]" % [c.name, p.name])
		_draw_card(player_id)
		_draw_card(player_id)
	elif eff_id == "crypt_ghoul":
		var opp_id = _get_opponent_id(player_id)
		var opp = game_state.players[opp_id]
		var opp_c = opp.board[slot_idx]
		if opp_c != null:
			opp_c.current_hp -= 2
			_add_log("[color=#51cf66]Взрыв яда! 2 урона по %s[/color]" % opp_c.name)
			if opp_c.current_hp <= 0:
				_kill_creature(opp_id, slot_idx, "от взрыва яда")
				_check_win_condition()

@rpc("any_peer", "call_local", "reliable")
func rpc_request_end_turn() -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = _get_sender_id()
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id or _is_animating_sacrifice:
		return
	
	_apply_turn_end_effects(sender_id)
	if _check_win_condition():
		_broadcast_state()
		return
	
	if game_state.turn_in_cycle < TURNS_PER_CYCLE:
		game_state.turn_in_cycle += 1
		var next_player_id = _get_opponent_id(sender_id)
		_start_player_turn(next_player_id)
		var next_p = game_state.players[next_player_id]
		_add_log("[color=#38d9a9]Ход %d/%d. Ходит: %s (Мана: %d)[/color]" % [game_state.turn_in_cycle, TURNS_PER_CYCLE, next_p.name, next_p.mana])
		_broadcast_state()
	else:
		_emit_fx("play_action_banner", [sender_id, "Начинается ФАЗА БОЯ!", Color("#ffd43b")])
		_resolve_combat_phase()

func _try_coward_retreat(p: Dictionary, opp: Dictionary, slot: int, moved_ids: Dictionary) -> bool:
	var c = p.board[slot]
	if c == null or _eff_card_id(p.id, slot) != "nameless_coward" or moved_ids.has(c.inst_id):
		return false
	if opp.board[slot] == null:
		return false
	var fallback_slot := -1
	for d_slot in [slot - 1, slot + 1]:
		if d_slot >= 0 and d_slot < SLOTS_COUNT and p.board[d_slot] == null:
			if opp.board[d_slot] == null:
				p.board[d_slot] = c
				p.board[slot] = null
				moved_ids[c.inst_id] = true
				_add_log("[color=#da77f2]%s отступает из слота %d в безопасный слот %d![/color]" % [c.name, slot + 1, d_slot + 1])
				return true
			elif fallback_slot == -1:
				fallback_slot = d_slot
	if fallback_slot != -1:
		p.board[fallback_slot] = c
		p.board[slot] = null
		moved_ids[c.inst_id] = true
		_add_log("[color=#da77f2]%s отступает из слота %d в слот %d![/color]" % [c.name, slot + 1, fallback_slot + 1])
		return true
	return false

func _try_bodyguard_intercept(def_p: Dictionary, empty_slot: int, atk_pid: int, atk_slot: int, atk_stats: Dictionary, moved_ids: Dictionary) -> void:
	var atk_c = game_state.players[atk_pid].board[atk_slot]
	if def_p.board[empty_slot] != null or atk_c == null:
		return
	if _eff_card_id(atk_pid, atk_slot) == "possessed_archer" or atk_c.get("no_direct_dmg", false) or atk_stats.atk <= 0:
		return
	for i in range(SLOTS_COUNT):
		var ally = def_p.board[i]
		if ally != null and _eff_card_id(def_p.id, i) == "cultist_bodyguard" and not moved_ids.has(ally.inst_id):
			def_p.board[empty_slot] = ally
			def_p.board[i] = null
			moved_ids[ally.inst_id] = true
			_add_log("[color=#ffa8a8]%s (%s) бросается в слот %d, закрывая удар![/color]" % [ally.name, def_p.name, empty_slot + 1])
			return

func _apply_vampire_heal(pid: int, slot_idx: int, dmg_dealt: int, player_name: String) -> void:
	var c = game_state.players[pid].board[slot_idx]
	if dmg_dealt <= 0 or c == null:
		return
	var eff = _eff_card_id(pid, slot_idx)
	if eff == "neonate_vampire":
		c.current_hp += 1
		_add_log("[color=#e03131]%s восстанавливает +1 HP![/color]" % c.name)
	elif eff == "elder_vampire":
		c.current_hp += dmg_dealt
		_add_log("[color=#a61e4d]%s выпивает +%d HP (%s)![/color]" % [c.name, dmg_dealt, player_name])

func _fire_diagonal_archer(def_p: Dictionary, atk_val: int, src_slot: int, hurt_list: Array) -> void:
	if atk_val <= 0:
		return
	for d_slot in [src_slot - 1, src_slot + 1]:
		if d_slot < 0 or d_slot >= SLOTS_COUNT:
			continue
		var target = def_p.board[d_slot]
		if target == null:
			continue
		var real_dmg = 0 if _eff_card_id(def_p.id, d_slot) == "mithril_skeleton" else atk_val
		if real_dmg > 0:
			target.current_hp -= real_dmg
			hurt_list.append(target.inst_id)
		_add_log("[color=#fd7e14]Выстрел по диагонали в %s (-%d HP)![/color]" % [target.name, real_dmg])
		if target.current_hp <= 0:
			_kill_creature(def_p.id, d_slot, "от стрелы")

func _fire_dragon_cleave(def_p: Dictionary, center_slot: int, hurt_list: Array) -> void:
	for d_slot in [center_slot - 1, center_slot + 1]:
		if d_slot < 0 or d_slot >= SLOTS_COUNT:
			continue
		var side_t = def_p.board[d_slot]
		if side_t == null:
			continue
		var cleave_dmg = 0 if _eff_card_id(def_p.id, d_slot) == "mithril_skeleton" else 2
		if cleave_dmg > 0:
			side_t.current_hp -= cleave_dmg
			hurt_list.append(side_t.inst_id)
			_add_log("[color=#2f9e44]Дыхание Зомби-Дракона задевает %s (-2 HP)![/color]" % side_t.name)
			if side_t.current_hp <= 0:
				_kill_creature(def_p.id, d_slot, "от дыхания дракона")

func _resolve_combat_phase() -> void:
	var gen = _match_generation
	game_state.phase = "BATTLE"
	_broadcast_state()
	_add_log("[color=#ffd43b][b]══════════ НАЧАЛО ФАЗЫ БОЯ (ЦИКЛ %d) ══════════[/b][/color]" % game_state.round)
	
	var p1 = game_state.players[game_state.p1_id]
	var p2 = game_state.players[game_state.p2_id]
	var moved_ids: Dictionary = {}
	var hurt_units_total: Array = []
	
	for slot in range(SLOTS_COUNT):
		if gen != _match_generation or game_state.phase == "GAME_OVER":
			return
		
		var r1 = _try_coward_retreat(p1, p2, slot, moved_ids)
		var r2 = _try_coward_retreat(p2, p1, slot, moved_ids)
		if r1 or r2:
			_broadcast_state()
		
		if p1.board[slot] == null and p2.board[slot] != null:
			_try_bodyguard_intercept(p1, slot, p2.id, slot, get_effective_stats(p2.id, slot), moved_ids)
		elif p2.board[slot] == null and p1.board[slot] != null:
			_try_bodyguard_intercept(p2, slot, p1.id, slot, get_effective_stats(p1.id, slot), moved_ids)
		
		var c1 = p1.board[slot]
		var c2 = p2.board[slot]
		var clash_data = {
			"slot": slot,
			"has_c1": c1 != null,
			"has_c2": c2 != null,
			"c1_name": c1.name if c1 else "",
			"c2_name": c2.name if c2 else "",
			"c1_dmg": 0,
			"c2_dmg": 0,
			"c1_died": false,
			"c2_died": false,
			"direct_p1_dmg": 0,
			"direct_p2_dmg": 0
		}
		
		if c1 != null and c2 != null:
			var eff1 = _eff_card_id(p1.id, slot)
			var eff2 = _eff_card_id(p2.id, slot)
			var s1 = get_effective_stats(p1.id, slot)
			var s2 = get_effective_stats(p2.id, slot)
			
			var atk1 = 0 if eff1 == "possessed_archer" else s1.atk
			var atk2 = 0 if eff2 == "possessed_archer" else s2.atk
			var dmg_to_c1 = 0 if eff1 == "mithril_skeleton" else atk2
			var dmg_to_c2 = 0 if eff2 == "mithril_skeleton" else atk1
			
			clash_data.c1_dmg = dmg_to_c1
			clash_data.c2_dmg = dmg_to_c2
			c1.current_hp -= dmg_to_c1
			c2.current_hp -= dmg_to_c2
			if dmg_to_c1 > 0:
				hurt_units_total.append(c1.inst_id)
			if dmg_to_c2 > 0:
				hurt_units_total.append(c2.inst_id)
			
			_add_log("Слот %d: [color=#74c0fc]%s[/color] (АТК %d) и [color=#ff8787]%s[/color] (АТК %d) сражаются!" % [slot + 1, c1.name, s1.atk, c2.name, s2.atk])
			
			if eff1 == "mana_wraith" and dmg_to_c2 > 0:
				p1.mana += dmg_to_c2
				_add_log("[color=#22b8cf]%s поглощает +%d маны![/color]" % [c1.name, dmg_to_c2])
			if eff2 == "mana_wraith" and dmg_to_c1 > 0:
				p2.mana += dmg_to_c1
				_add_log("[color=#22b8cf]%s поглощает +%d маны![/color]" % [c2.name, dmg_to_c1])
			
			if eff1 == "rotting_zombie" and c2.current_hp > 0:
				c2.poison = int(c2.get("poison", 0)) + 1
				_add_log("[color=#69db7c]%s заражает ядом %s![/color]" % [c1.name, c2.name])
			if eff2 == "rotting_zombie" and c1.current_hp > 0:
				c1.poison = int(c1.get("poison", 0)) + 1
				_add_log("[color=#69db7c]%s заражает ядом %s![/color]" % [c2.name, c1.name])
			
			var c1_died = c1.current_hp <= 0
			var c2_died = c2.current_hp <= 0
			if eff1 == "ash_martyr" or eff2 == "ash_martyr":
				c1_died = true
				c2_died = true
				_add_log("[color=#ff6b6b]Смертник Праха забирает с собой оппонента в смертельной схватке![/color]")
			
			if not c1_died:
				_apply_vampire_heal(p1.id, slot, dmg_to_c2, p1.name)
			if not c2_died:
				_apply_vampire_heal(p2.id, slot, dmg_to_c1, p2.name)
			
			if eff1 == "zombie_dragon" and atk1 > 0:
				_fire_dragon_cleave(p2, slot, hurt_units_total)
			if eff2 == "zombie_dragon" and atk2 > 0:
				_fire_dragon_cleave(p1, slot, hurt_units_total)
			if eff1 == "possessed_archer":
				_fire_diagonal_archer(p2, s1.atk, slot, hurt_units_total)
			if eff2 == "possessed_archer":
				_fire_diagonal_archer(p1, s2.atk, slot, hurt_units_total)
			
			if c2_died and not c1_died:
				if eff1 == "ghoul":
					c1.base_atk += 1
					c1.base_hp += 1
					c1.current_hp += 1
					_add_log("[color=#51cf66]%s (%s) жиреет от убийства (+1/+1)![/color]" % [c1.name, p1.name])
				elif eff1 == "ghoul_vampire" and c2.category in ["Зомби", "Вампир"]:
					c1.base_hp += 2
					c1.current_hp += 2
					_add_log("[color=#c92a2a]%s (%s) пожирает %s (+2 HP)![/color]" % [c1.name, p1.name, c2.name])
			if c1_died and not c2_died:
				if eff2 == "ghoul":
					c2.base_atk += 1
					c2.base_hp += 1
					c2.current_hp += 1
					_add_log("[color=#51cf66]%s (%s) жиреет от убийства (+1/+1)![/color]" % [c2.name, p2.name])
				elif eff2 == "ghoul_vampire" and c1.category in ["Зомби", "Вампир"]:
					c2.base_hp += 2
					c2.current_hp += 2
					_add_log("[color=#c92a2a]%s (%s) пожирает %s (+2 HP)![/color]" % [c2.name, p2.name, c1.name])
			
			clash_data.c1_died = c1_died
			clash_data.c2_died = c2_died
			_emit_fx("play_slot_combat_fx", [slot, clash_data])
			
			if c1_died and p1.board[slot] != null and p1.board[slot].inst_id == c1.inst_id:
				_kill_creature(p1.id, slot, "в бою")
				_add_log("[color=#ff6b6b]%s повержен![/color]" % c1.name)
			if c2_died and p2.board[slot] != null and p2.board[slot].inst_id == c2.inst_id:
				_kill_creature(p2.id, slot, "в бою")
				_add_log("[color=#ff6b6b]%s повержен![/color]" % c2.name)
				
		elif c1 != null and c2 == null:
			var eff1 = _eff_card_id(p1.id, slot)
			var s1 = get_effective_stats(p1.id, slot)
			if eff1 == "possessed_archer":
				_fire_diagonal_archer(p2, s1.atk, slot, hurt_units_total)
			elif s1.atk > 0 and not c1.get("no_direct_dmg", false):
				p1.score += s1.atk
				clash_data.direct_p1_dmg = s1.atk
				_add_log("[color=#ffd43b]%s прорывает ряд и бьёт по склепу! (+%d очков игроку %s)[/color]" % [c1.name, s1.atk, p1.name])
				if eff1 == "mana_wraith":
					p1.mana += s1.atk
					_add_log("[color=#22b8cf]%s поглощает +%d маны из удара по склепу![/color]" % [c1.name, s1.atk])
				_apply_vampire_heal(p1.id, slot, s1.atk, p1.name)
				_emit_fx("play_slot_combat_fx", [slot, clash_data])
			if eff1 == "zombie_dragon" and s1.atk > 0:
				_fire_dragon_cleave(p2, slot, hurt_units_total)
				
		elif c2 != null and c1 == null:
			var eff2 = _eff_card_id(p2.id, slot)
			var s2 = get_effective_stats(p2.id, slot)
			if eff2 == "possessed_archer":
				_fire_diagonal_archer(p1, s2.atk, slot, hurt_units_total)
			elif s2.atk > 0 and not c2.get("no_direct_dmg", false):
				p2.score += s2.atk
				clash_data.direct_p2_dmg = s2.atk
				_add_log("[color=#ffd43b]%s прорывает ряд и бьёт по склепу! (+%d очков игроку %s)[/color]" % [c2.name, s2.atk, p2.name])
				if eff2 == "mana_wraith":
					p2.mana += s2.atk
					_add_log("[color=#22b8cf]%s поглощает +%d маны из удара по склепу![/color]" % [c2.name, s2.atk])
				_apply_vampire_heal(p2.id, slot, s2.atk, p2.name)
				_emit_fx("play_slot_combat_fx", [slot, clash_data])
			if eff2 == "zombie_dragon" and s2.atk > 0:
				_fire_dragon_cleave(p1, slot, hurt_units_total)
		
		await get_tree().create_timer(0.85).timeout
		if gen != _match_generation:
			return
		_broadcast_state()
	
	if not hurt_units_total.is_empty():
		for pl in [p1, p2]:
			for s_idx in range(SLOTS_COUNT):
				var sc = pl.board[s_idx]
				if sc != null and _eff_card_id(pl.id, s_idx) == "ancient_zombie":
					var others_hurt = 0
					for hid in hurt_units_total:
						if hid != sc.inst_id:
							others_hurt += 1
					if others_hurt > 0:
						sc.current_hp += others_hurt
						_add_log("[color=#40c057]%s (%s) регенерирует +%d HP![/color]" % [sc.name, pl.name, others_hurt])
		_broadcast_state()
	
	_add_log("[color=#ffd43b]══════════ ФАЗА БОЯ ЗАВЕРШЕНА ══════════[/color]")
	
	if _check_win_condition():
		_broadcast_state()
		return
	
	game_state.round += 1
	game_state.phase = "PLANNING"
	game_state.turn_in_cycle = 1
	game_state.cycle_starter_id = _get_opponent_id(game_state.cycle_starter_id)
	_start_player_turn(game_state.cycle_starter_id)
	
	var starter_p = game_state.players[game_state.cycle_starter_id]
	_add_log("[b]ЦИКЛ %d (Ход 1/3)[/b]" % game_state.round)
	_add_log("Ход начинает: %s (Мана: %d)" % [starter_p.name, starter_p.mana])
	_broadcast_state()

@rpc("authority", "call_local", "reliable")
func play_slot_combat_fx(slot_idx: int, clash_data: Dictionary) -> void:
	combat_fx_requested.emit(slot_idx, clash_data)

@rpc("authority", "call_local", "reliable")
func play_summon_fx(player_id: int, slot_idx: int, card_name: String, extra_text: String) -> void:
	summon_fx_requested.emit(player_id, slot_idx, card_name, extra_text)

@rpc("authority", "call_local", "reliable")
func play_sacrifice_fx(player_id: int, slot_idx: int, card_name: String, souls_gain: int) -> void:
	sacrifice_fx_requested.emit(player_id, slot_idx, card_name, souls_gain)

@rpc("authority", "call_local", "reliable")
func play_action_banner(player_id: int, text: String, accent_color: Color) -> void:
	action_banner_requested.emit(player_id, text, accent_color)

func _check_win_condition() -> bool:
	if game_state.phase == "GAME_OVER":
		return true
	var p1 = game_state.players[game_state.p1_id]
	var p2 = game_state.players[game_state.p2_id]
	var diff = p1.score - p2.score
	var abs_diff = absi(diff)
	var by_lead = abs_diff >= WIN_LEAD
	var by_total = (p1.score >= WIN_SCORE or p2.score >= WIN_SCORE)
	
	if by_lead or by_total:
		game_state.phase = "GAME_OVER"
		if diff > 0:
			game_state.winner_id = p1.id
			game_state.win_reason = "Перевес по шкале +%d (>= 10)!" % abs_diff if by_lead else "Достигнут порог 40 очков (%d)!" % p1.score
			_add_log("[color=#ffd43b][b]ПОБЕДА %s! %s[/b][/color]" % [p1.name, game_state.win_reason])
		elif diff < 0:
			game_state.winner_id = p2.id
			game_state.win_reason = "Перевес по шкале +%d (>= 10)!" % abs_diff if by_lead else "Достигнут порог 40 очков (%d)!" % p2.score
			_add_log("[color=#ffd43b][b]ПОБЕДА %s! %s[/b][/color]" % [p2.name, game_state.win_reason])
		else:
			game_state.winner_id = -1
			game_state.win_reason = "Оба некроманта достигли %d очков при равном балансе!" % p1.score
			_add_log("[color=#ced4da][b]НИЧЬЯ! Оба короля обратились в пепел![/b][/color]")
		return true
	return false

@rpc("any_peer", "call_local", "reliable")
func rpc_request_restart() -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	start_match(game_state.p1_id, game_state.players[game_state.p1_id].name, game_state.p2_id, game_state.players[game_state.p2_id].name, is_ai_mode)

func _get_opponent_id(my_id: int) -> int:
	if my_id == game_state.p1_id:
		return game_state.p2_id
	return game_state.p1_id

func _add_log(msg: String) -> void:
	game_state.battle_log.append(msg)
	if game_state.battle_log.size() > 50:
		game_state.battle_log.pop_front()
	log_message_added.emit(msg)

func _broadcast_state() -> void:
	sync_game_state(game_state)
	if not is_ai_mode and multiplayer.multiplayer_peer != null:
		for peer_id in multiplayer.get_peers():
			rpc_id(peer_id, "sync_game_state", game_state)

@rpc("authority", "call_local", "reliable")
func sync_game_state(new_state: Dictionary) -> void:
	game_state = new_state
	state_updated.emit(game_state)
