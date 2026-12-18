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

const WIN_SCORE = 30
const WIN_LEAD = 5
const SLOTS_COUNT = 5
const TURNS_PER_CYCLE = 3
const STARTING_HAND_SIZE = 3
const DRAW_PER_TURN = 2

var is_ai_mode: bool = false
var ai_controller: AIController = null
var _is_animating_sacrifice: bool = false
var _match_generation: int = 0

var game_state: Dictionary = {
	"phase": "LOBBY", # LOBBY, PLANNING, BATTLE, GAME_OVER
	"round": 1,
	"turn_in_cycle": 1, # 1, 2, 3 -> БОЙ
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
	
	_add_log("[color=#ffd43b]Матч начался! Победа: отрыв > 5 очков или 30 очков (добор +%d карт за ход).[/color]" % DRAW_PER_TURN)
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

func _tick_global_turn_effects() -> void:
	# Хрустальный Оберег: тикает 3 общих хода и пробуждается в Древнего Духа (5/4)
	for pid in game_state.players.keys():
		var pl = game_state.players[pid]
		for slot_idx in range(SLOTS_COUNT):
			var c = pl.board[slot_idx]
			if c != null and c.card_id == "crystal_ward":
				c["turns_alive"] = int(c.get("turns_alive", 0)) + 1
				if c["turns_alive"] >= 3:
					pl.board[slot_idx] = _create_board_creature("ancient_spirit", pid, true, pl.graveyard_count)
					_add_log("[color=#66d9e8]Хрустальный Оберег (%s) пробуждается в Древнего Духа (5/4)![/color]" % pl.name)
					_emit_fx("play_summon_fx", [pid, slot_idx, "Древний Дух", "пробуждение"])

func _apply_turn_end_effects(ending_player_id: int) -> void:
	var p = game_state.players[ending_player_id]
	var opp_id = _get_opponent_id(ending_player_id)
	var opp = game_state.players[opp_id]
	
	# Одержимый (possessed): в конце хода бьёт напротив на 1, теряя 1 HP
	for slot_idx in range(SLOTS_COUNT):
		var c = p.board[slot_idx]
		if c != null and c.card_id == "possessed":
			var target = opp.board[slot_idx]
			if target != null:
				target.current_hp -= 1
				_add_log("[color=#ff922b]Одержимый (%s) в ярости бьёт %s (-1 HP)![/color]" % [p.name, target.name])
				if target.current_hp <= 0:
					_kill_creature(opp_id, slot_idx, "от Одержимого")
			else:
				p.score += 1
				_add_log("[color=#ff922b]Одержимый (%s) бьёт напрямую (+1 очко)![/color]" % p.name)
			c.current_hp -= 1
			if c.current_hp <= 0:
				_kill_creature(ending_player_id, slot_idx, "от одержимости")
	
	# Яд (Гниющий): все отравленные существа на столе теряют HP в конце каждого хода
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
	
	# Обелиск Маны
	var obelisk_bonus = 0
	for c in p.board:
		if c != null and c.card_id == "mana_obelisk":
			obelisk_bonus += 1
	if obelisk_bonus > 0:
		p.mana += obelisk_bonus
		_add_log("[color=#339af0]Обелиск Маны даёт +%d доп. маны игроку %s![/color]" % [obelisk_bonus, p.name])
	
	# Голем из Тел: ест 1 душу в начале хода владельца, иначе -2 HP
	for slot_idx in range(SLOTS_COUNT):
		var c = p.board[slot_idx]
		if c != null and c.card_id == "flesh_golem":
			if p.souls > 0:
				p.souls -= 1
				_add_log("[color=#e8590c]Голем из Тел (%s) поглощает 1 душу.[/color]" % p.name)
			else:
				c.current_hp -= 2
				_add_log("[color=#ff6b6b]Голем из Тел (%s) голодает без душ (-2 HP)![/color]" % p.name)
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
		"totem_reborn": false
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
	var atk = int(c.base_atk) + int(c.get("atk_bonus", 0))
	var hp = int(c.current_hp)
	
	if c.card_id == "bone_golem":
		var deaths_since = maxi(0, int(p.graveyard_count) - int(c.get("summon_graveyard", 0)))
		atk += mini(6, deaths_since)
	elif c.card_id == "hand_archivist":
		atk += int(p.hand.size() / 2)
	elif c.card_id == "mist_reaper":
		for pid in game_state.players.keys():
			var pl = game_state.players[pid]
			for s_idx in range(pl.board.size()):
				var sc = pl.board[s_idx]
				if sc != null and sc.category == "Призрак" and not (pid == player_id and s_idx == slot_idx):
					atk += 1
	elif c.card_id == "zombie_horde":
		for sc in p.board:
			if sc != null and sc.category == "Зомби":
				atk += 1
	elif c.card_id == "soul_ripper":
		atk += mini(6, int(opp.get("souls", 0)))
	elif c.card_id == "cursed_elemental":
		atk += int(ceili(float(p.mana) * 0.5))
	
	# Король Костей: +1 всем вашим скелетам
	var has_king = false
	for slot in p.board:
		if slot != null and slot.card_id == "bone_king":
			has_king = true
			break
	if has_king and c.category == "Скелет" and c.card_id != "bone_king":
		atk += 1
	
	# Стена Плоти: соседние союзники +1/+1
	for n_idx in [slot_idx - 1, slot_idx + 1]:
		if n_idx >= 0 and n_idx < SLOTS_COUNT:
			var neighbor = p.board[n_idx]
			if neighbor != null and neighbor.card_id == "wall_of_flesh":
				atk += 1
				hp += 1
	
	# Проклятый Щит напротив режет атаку вдвое (вниз)
	var opp_board = opp.get("board", [])
	if slot_idx < opp_board.size() and opp_board[slot_idx] != null and opp_board[slot_idx].card_id == "cursed_shield":
		atk = int(atk / 2)
	
	if c.get("force_atk_100", false):
		atk = 100
	
	return { "atk": maxi(0, atk), "hp": hp }

# --- RPC ДЕЙСТВИЯ ИГРОКОВ ---

@rpc("any_peer", "call_local", "reliable")
func rpc_request_play_card(card_inst_id: int, slot_idx: int, payment_choice: String) -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	if is_ai_mode and game_state.active_player_id == 2:
		sender_id = 2
	
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id or _is_animating_sacrifice:
		return
	
	var p = game_state.players[sender_id]
	var opp_id = _get_opponent_id(sender_id)
	var opp = game_state.players[opp_id]
	if slot_idx < 0 or slot_idx >= SLOTS_COUNT:
		return
	
	var card_index = -1
	var card_data = {}
	for i in range(p.hand.size()):
		if p.hand[i].inst_id == card_inst_id:
			card_index = i
			card_data = p.hand[i]
			break
	if card_index == -1:
		return
	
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
	
	var mana_needed = 0
	var souls_needed = 0
	var pay_mode = card_data.pay_mode
	if pay_mode == "MANA":
		mana_needed = card_data.mana_cost
	elif pay_mode == "SOULS":
		souls_needed = card_data.soul_cost
	elif pay_mode == "AND":
		mana_needed = card_data.mana_cost
		souls_needed = card_data.soul_cost
	elif pay_mode == "OR":
		if payment_choice == "SOULS":
			souls_needed = card_data.soul_cost
		else:
			mana_needed = card_data.mana_cost
	
	if p.mana < mana_needed or p.souls < souls_needed:
		return
	
	p.mana -= mana_needed
	p.souls -= souls_needed
	p.hand.remove_at(card_index)
	
	if is_spell:
		var msg = _cast_spell(sender_id, cid, slot_idx)
		_check_win_condition()
		_broadcast_state()
		var accent = Color("#b197fc") if sender_id == game_state.p1_id else Color("#ff8787")
		_emit_fx("play_action_banner", [sender_id, "%s применяет «%s»%s" % [p.name, card_data.name, (" (%s)" % msg) if msg != "" else ""], accent])
		return
	
	var creature = _create_board_creature(cid, sender_id, mana_needed > 0, p.graveyard_count)
	if card_data.get("totem_reborn", false):
		creature["totem_reborn"] = true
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
	
	if creature.card_id == "whisper_of_darkness":
		if opp.score > 0:
			opp.score -= 1
			p.score += 1
			_add_log("[color=#b197fc]Шёпот Тьмы похищает 1 очко у %s и передает %s![/color]" % [opp.name, p.name])
			fx_note = "украл 1 очко"
		else:
			p.score += 1
			_add_log("[color=#b197fc]Шёпот Тьмы приносит +1 очко игроку %s![/color]" % p.name)
			fx_note = "+1 очко"
		_check_win_condition()
	elif creature.card_id == "shadow_assassin":
		var opp_c = opp.board[slot_idx]
		if opp_c != null:
			opp_c.current_hp -= 1
			_add_log("[color=#b197fc]Тень Склепа наносит 1 урон вражескому %s![/color]" % opp_c.name)
			fx_note = "-1 HP по %s" % opp_c.name
			if opp_c.current_hp <= 0:
				_kill_creature(opp_id, slot_idx, "от Тени Склепа")
				_check_win_condition()
	elif creature.card_id == "bone_alchemist":
		p.mana += 2
		_add_log("[color=#74c0fc]Алхимик Костей синтезирует +2 маны![/color]")
		fx_note = "+2 маны"
	elif creature.card_id == "death_knight":
		p.souls += 1
		_add_log("[color=#ff8787]Рыцарь Смерти дарует +1 душу при выходе![/color]")
		fx_note = "+1 душа"
	elif creature.card_id == "bone_devourer":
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
	return fx_note

# Замена/сброс карт из руки с мгновенным добором новых
@rpc("any_peer", "call_local", "reliable")
func rpc_request_discard_cards(card_inst_ids: Array) -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	if is_ai_mode and game_state.active_player_id == 2:
		sender_id = 2
	
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id:
		return
	
	var p = game_state.players[sender_id]
	if p.has_discarded_this_turn:
		_add_log("[color=#ffd43b]%s уже использовал замену карт в этот ход![/color]" % p.name)
		return
	if card_inst_ids.is_empty():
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
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	if is_ai_mode and game_state.active_player_id == 2:
		sender_id = 2
	
	if game_state.phase != "PLANNING" or sender_id != game_state.active_player_id or _is_animating_sacrifice:
		return
	
	var p = game_state.players[sender_id]
	if slot_idx < 0 or slot_idx >= SLOTS_COUNT or p.board[slot_idx] == null:
		return
	
	var gen = _match_generation
	var creature = p.board[slot_idx]
	var c_name = creature.name
	var cid = creature.get("card_id", "")
	var souls_gain = 3 if cid in ["bone_servant", "bone_vessel", "death_knight"] else 2
	
	_is_animating_sacrifice = true
	_add_log("[color=#ff6b6b]%s приносит в жертву %s (+%d душ)![/color]" % [p.name, c_name, souls_gain])
	_emit_fx("play_action_banner", [sender_id, "%s приносит в жертву «%s» (+%d душ)!" % [p.name, c_name, souls_gain], Color("#ff6b6b")])
	_emit_fx("play_sacrifice_fx", [sender_id, slot_idx, c_name, souls_gain])
	
	await get_tree().create_timer(0.95).timeout
	_is_animating_sacrifice = false
	if gen != _match_generation or game_state.phase != "PLANNING":
		return
	
	var was_heap = (cid == "heap_of_bones")
	_kill_creature(sender_id, slot_idx, "через жертву")
	_broadcast_state()
	if was_heap and p.board[slot_idx] != null:
		_emit_fx("play_summon_fx", [sender_id, slot_idx, p.board[slot_idx].name, "из обломков"])

func _kill_creature(player_id: int, slot_idx: int, cause: String = "") -> void:
	var p = game_state.players[player_id]
	var c = p.board[slot_idx]
	if c == null:
		return
	
	p.board[slot_idx] = null
	p.graveyard_count += 1
	
	var is_sacrifice = (cause == "через жертву")
	var souls_earned = 2 if is_sacrifice else 1
	if c.card_id in ["bone_servant", "bone_vessel", "death_knight"]:
		souls_earned += 1
	
	# Спутник Мёртвых: поглощает 1 душу погибшего союзника вместо владельца (+1/+1)
	var companion_absorbed = false
	for s_idx in range(SLOTS_COUNT):
		var ally = p.board[s_idx]
		if ally != null and ally.card_id == "soul_companion":
			ally.base_atk += 1
			ally.base_hp += 1
			ally.current_hp += 1
			souls_earned = maxi(0, souls_earned - 1)
			companion_absorbed = true
			_add_log("[color=#99e9f2]Спутник Мёртвых поглощает душу %s (+1/+1)![/color]" % c.name)
			break
	
	if souls_earned > 0:
		p.souls += souls_earned
		_add_log("Душа %s освобождена (+%d душ)." % [c.name, souls_earned])
	elif not companion_absorbed:
		p.souls += 1
	
	# Скелет Древнего Дракона: +1 атаки при смерти вашего Скелета
	if c.category == "Скелет":
		for s_idx in range(SLOTS_COUNT):
			var ally = p.board[s_idx]
			if ally != null and ally.card_id == "ancient_bone_dragon":
				ally.atk_bonus = int(ally.get("atk_bonus", 0)) + 1
				_add_log("[color=#e9ecef]Скелет Древнего Дракона усиливается (+1 АТК)![/color]")
	
	# Костяной Тотем: первый погибший Скелет в цикле возвращается в руку (0/1, +1 мана)
	if c.category == "Скелет" and c.card_id != "bone_totem" and not c.get("totem_reborn", false):
		var has_totem = false
		for ally in p.board:
			if ally != null and ally.card_id == "bone_totem":
				has_totem = true
				break
		if has_totem and int(p.get("totem_used_round", -1)) != game_state.round:
			p["totem_used_round"] = game_state.round
			var base_tpl = CardDatabase.get_card(c.card_id)
			var next_cost = int(base_tpl.get("mana_cost", 1)) + 1
			var reborn = _make_hand_card(c.card_id, {
				"attack": 0,
				"health": 1,
				"pay_mode": "MANA",
				"mana_cost": next_cost,
				"soul_cost": 0,
				"totem_reborn": true
			})
			p.hand.append(reborn)
			_add_log("[color=#ffd43b]Костяной Тотем возвращает %s в руку (0/1, %d маны)![/color]" % [c.name, next_cost])
	
	# Посмертные эффекты карт
	if c.card_id == "heap_of_bones":
		p.board[slot_idx] = _create_board_creature("bone_servant", player_id, false, p.graveyard_count)
		_add_log("[color=#adb5bd]Из обломков Кучки Костей собирается Костяной Слуга (1/1)![/color]")
	elif c.card_id == "lesser_lich":
		p.hand.append(_make_hand_card("lesser_lich"))
		_add_log("[color=#b197fc]Филактерия возвращает Низшего Лича в руку %s![/color]" % p.name)
	elif c.card_id == "doom_herald":
		_add_log("[color=#51cf66]Трупный Гонец приносит 2 карты игроку %s![/color]" % p.name)
		_draw_card(player_id)
		_draw_card(player_id)
	elif c.card_id == "crypt_ghoul":
		var opp_id = _get_opponent_id(player_id)
		var opp = game_state.players[opp_id]
		var opp_c = opp.board[slot_idx]
		if opp_c != null:
			opp_c.current_hp -= 2
			_add_log("[color=#51cf66]Взрыв яда Чумного Упыря! 2 урона по %s[/color]" % opp_c.name)
			if opp_c.current_hp <= 0:
				_kill_creature(opp_id, slot_idx, "от взрыва яда")
				_check_win_condition()

@rpc("any_peer", "call_local", "reliable")
func rpc_request_end_turn() -> void:
	if not NetworkManager.is_host and not is_ai_mode:
		return
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	if is_ai_mode and game_state.active_player_id == 2:
		sender_id = 2
	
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

func _try_coward_retreat(p: Dictionary, opp: Dictionary, slot: int, moved_ids: Dictionary) -> void:
	var c = p.board[slot]
	if c == null or c.card_id != "nameless_coward" or moved_ids.has(c.inst_id):
		return
	if opp.board[slot] == null:
		return
	for d_slot in [slot - 1, slot + 1]:
		if d_slot >= 0 and d_slot < SLOTS_COUNT and p.board[d_slot] == null:
			p.board[d_slot] = c
			p.board[slot] = null
			moved_ids[c.inst_id] = true
			_add_log("[color=#da77f2]Трус без Имени отступает из слота %d в слот %d![/color]" % [slot + 1, d_slot + 1])
			return

func _try_bodyguard_intercept(def_p: Dictionary, empty_slot: int, atk_c: Dictionary, atk_stats: Dictionary, moved_ids: Dictionary) -> void:
	if def_p.board[empty_slot] != null or atk_c == null:
		return
	if atk_c.card_id == "possessed_archer" or atk_c.get("no_direct_dmg", false) or atk_stats.atk <= 0:
		return
	for i in range(SLOTS_COUNT):
		var ally = def_p.board[i]
		if ally != null and ally.card_id == "cultist_bodyguard" and not moved_ids.has(ally.inst_id):
			def_p.board[empty_slot] = ally
			def_p.board[i] = null
			moved_ids[ally.inst_id] = true
			_add_log("[color=#ffa8a8]Страж Культа (%s) бросается в слот %d, закрывая удар![/color]" % [def_p.name, empty_slot + 1])
			return

func _apply_vampire_heal(c: Dictionary, dmg_dealt: int, player_name: String) -> void:
	if dmg_dealt <= 0 or c == null:
		return
	if c.card_id == "neonate_vampire":
		c.current_hp += 1
		_add_log("[color=#e03131]%s восстанавливает +1 HP![/color]" % c.name)
	elif c.card_id == "elder_vampire":
		c.current_hp += dmg_dealt
		_add_log("[color=#a61e4d]%s выпивает +%d HP (%s)![/color]" % [c.name, dmg_dealt, player_name])

func _fire_diagonal_archer(atk_p: Dictionary, def_p: Dictionary, archer: Dictionary, atk_val: int, src_slot: int, hurt_list: Array) -> void:
	if atk_val <= 0:
		return
	for d_slot in [src_slot - 1, src_slot + 1]:
		if d_slot < 0 or d_slot >= SLOTS_COUNT:
			continue
		var target = def_p.board[d_slot]
		if target == null:
			continue
		var real_dmg = 0 if target.card_id == "mithril_skeleton" else atk_val
		if real_dmg > 0:
			target.current_hp -= real_dmg
			hurt_list.append(target.inst_id)
		_add_log("[color=#fd7e14]Одержимый Лучник бьёт по диагонали %s (-%d HP)![/color]" % [target.name, real_dmg])
		if target.current_hp <= 0:
			_kill_creature(def_p.id, d_slot, "от стрелы")

func _fire_dragon_cleave(def_p: Dictionary, center_slot: int, hurt_list: Array) -> void:
	for d_slot in [center_slot - 1, center_slot + 1]:
		if d_slot < 0 or d_slot >= SLOTS_COUNT:
			continue
		var side_t = def_p.board[d_slot]
		if side_t == null:
			continue
		var cleave_dmg = 0 if side_t.card_id == "mithril_skeleton" else 2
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
		
		# 1. Отступление Труса без Имени и перехват Стража Культа
		_try_coward_retreat(p1, p2, slot, moved_ids)
		_try_coward_retreat(p2, p1, slot, moved_ids)
		
		if p1.board[slot] == null and p2.board[slot] != null:
			_try_bodyguard_intercept(p1, slot, p2.board[slot], get_effective_stats(p2.id, slot), moved_ids)
		elif p2.board[slot] == null and p1.board[slot] != null:
			_try_bodyguard_intercept(p2, slot, p1.board[slot], get_effective_stats(p1.id, slot), moved_ids)
		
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
			var s1 = get_effective_stats(p1.id, slot)
			var s2 = get_effective_stats(p2.id, slot)
			
			# Одержимый Лучник не бьёт прямо вперёд — вместо этого бьёт по диагоналям
			var atk1 = 0 if c1.card_id == "possessed_archer" else s1.atk
			var atk2 = 0 if c2.card_id == "possessed_archer" else s2.atk
			var dmg_to_c1 = 0 if c1.card_id == "mithril_skeleton" else atk2
			var dmg_to_c2 = 0 if c2.card_id == "mithril_skeleton" else atk1
			
			clash_data.c1_dmg = dmg_to_c1
			clash_data.c2_dmg = dmg_to_c2
			c1.current_hp -= dmg_to_c1
			c2.current_hp -= dmg_to_c2
			if dmg_to_c1 > 0:
				hurt_units_total.append(c1.inst_id)
			if dmg_to_c2 > 0:
				hurt_units_total.append(c2.inst_id)
			
			_add_log("Слот %d: [color=#74c0fc]%s[/color] (АТК %d) и [color=#ff8787]%s[/color] (АТК %d) сражаются!" % [slot + 1, c1.name, s1.atk, c2.name, s2.atk])
			
			if c1.card_id == "mana_wraith" and dmg_to_c2 > 0:
				p1.mana += dmg_to_c2
				_add_log("[color=#22b8cf]%s поглощает +%d маны![/color]" % [c1.name, dmg_to_c2])
			if c2.card_id == "mana_wraith" and dmg_to_c1 > 0:
				p2.mana += dmg_to_c1
				_add_log("[color=#22b8cf]%s поглощает +%d маны![/color]" % [c2.name, dmg_to_c1])
			
			# Гниющий накладывает яд
			if c1.card_id == "rotting_zombie" and c2.current_hp > 0:
				c2.poison = int(c2.get("poison", 0)) + 1
				_add_log("[color=#69db7c]%s заражает ядом %s![/color]" % [c1.name, c2.name])
			if c2.card_id == "rotting_zombie" and c1.current_hp > 0:
				c1.poison = int(c1.get("poison", 0)) + 1
				_add_log("[color=#69db7c]%s заражает ядом %s![/color]" % [c2.name, c1.name])
			
			var c1_died = c1.current_hp <= 0
			var c2_died = c2.current_hp <= 0
			if c1.card_id == "ash_martyr" or c2.card_id == "ash_martyr":
				c1_died = true
				c2_died = true
				_add_log("[color=#ff6b6b]Смертник Праха забирает с собой %s в смертельной схватке![/color]" % (c2.name if c1.card_id == "ash_martyr" else c1.name))
			
			# Вампиризм выжившим вампирам
			if not c1_died:
				_apply_vampire_heal(c1, dmg_to_c2, p1.name)
			if not c2_died:
				_apply_vampire_heal(c2, dmg_to_c1, p2.name)
			
			# Зомби-Дракон (сплеш) и Лучник (диагонали)
			if c1.card_id == "zombie_dragon" and atk1 > 0:
				_fire_dragon_cleave(p2, slot, hurt_units_total)
			if c2.card_id == "zombie_dragon" and atk2 > 0:
				_fire_dragon_cleave(p1, slot, hurt_units_total)
			if c1.card_id == "possessed_archer":
				_fire_diagonal_archer(p1, p2, c1, s1.atk, slot, hurt_units_total)
			if c2.card_id == "possessed_archer":
				_fire_diagonal_archer(p2, p1, c2, s2.atk, slot, hurt_units_total)
			
			# Бонус за убийство в бою (Гуль, Вурдалак)
			if c2_died and not c1_died:
				if c1.card_id == "ghoul":
					c1.base_atk += 1
					c1.base_hp += 1
					c1.current_hp += 1
					_add_log("[color=#51cf66]Гуль (%s) жиреет от убийства (+1/+1)![/color]" % p1.name)
				elif c1.card_id == "ghoul_vampire" and c2.category in ["Зомби", "Вампир"]:
					c1.base_hp += 2
					c1.current_hp += 2
					_add_log("[color=#c92a2a]Вурдалак (%s) пожирает %s (+2 HP)![/color]" % [p1.name, c2.name])
			if c1_died and not c2_died:
				if c2.card_id == "ghoul":
					c2.base_atk += 1
					c2.base_hp += 1
					c2.current_hp += 1
					_add_log("[color=#51cf66]Гуль (%s) жиреет от убийства (+1/+1)![/color]" % p2.name)
				elif c2.card_id == "ghoul_vampire" and c1.category in ["Зомби", "Вампир"]:
					c2.base_hp += 2
					c2.current_hp += 2
					_add_log("[color=#c92a2a]Вурдалак (%s) пожирает %s (+2 HP)![/color]" % [p2.name, c1.name])
			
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
			var s1 = get_effective_stats(p1.id, slot)
			if c1.card_id == "possessed_archer":
				_fire_diagonal_archer(p1, p2, c1, s1.atk, slot, hurt_units_total)
			elif s1.atk > 0 and not c1.get("no_direct_dmg", false):
				p1.score += s1.atk
				clash_data.direct_p1_dmg = s1.atk
				_add_log("[color=#ffd43b]%s прорывает ряд и бьёт по склепу! (+%d очков игроку %s)[/color]" % [c1.name, s1.atk, p1.name])
				if c1.card_id == "mana_wraith":
					p1.mana += s1.atk
					_add_log("[color=#22b8cf]%s поглощает +%d маны из удара по склепу![/color]" % [c1.name, s1.atk])
				_apply_vampire_heal(c1, s1.atk, p1.name)
				_emit_fx("play_slot_combat_fx", [slot, clash_data])
				
		elif c2 != null and c1 == null:
			var s2 = get_effective_stats(p2.id, slot)
			if c2.card_id == "possessed_archer":
				_fire_diagonal_archer(p2, p1, c2, s2.atk, slot, hurt_units_total)
			elif s2.atk > 0 and not c2.get("no_direct_dmg", false):
				p2.score += s2.atk
				clash_data.direct_p2_dmg = s2.atk
				_add_log("[color=#ffd43b]%s прорывает ряд и бьёт по склепу! (+%d очков игроку %s)[/color]" % [c2.name, s2.atk, p2.name])
				if c2.card_id == "mana_wraith":
					p2.mana += s2.atk
					_add_log("[color=#22b8cf]%s поглощает +%d маны из удара по склепу![/color]" % [c2.name, s2.atk])
				_apply_vampire_heal(c2, s2.atk, p2.name)
				_emit_fx("play_slot_combat_fx", [slot, clash_data])
		
		await get_tree().create_timer(0.85).timeout
		if gen != _match_generation:
			return
		_broadcast_state()
	
	# Тысячелетний: лечится на +1 HP за каждого другого раненого в этом бою
	if not hurt_units_total.is_empty():
		for pl in [p1, p2]:
			for sc in pl.board:
				if sc != null and sc.card_id == "ancient_zombie":
					var others_hurt = 0
					for hid in hurt_units_total:
						if hid != sc.inst_id:
							others_hurt += 1
					if others_hurt > 0:
						sc.current_hp += others_hurt
						_add_log("[color=#40c057]Тысячелетний (%s) регенерирует +%d HP![/color]" % [pl.name, others_hurt])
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
	var by_lead = abs_diff > WIN_LEAD
	var by_total = (p1.score >= WIN_SCORE or p2.score >= WIN_SCORE)
	
	if by_lead or by_total:
		game_state.phase = "GAME_OVER"
		if diff > 0:
			game_state.winner_id = p1.id
			game_state.win_reason = "Отрыв по шкале +%d (> 5)!" % abs_diff if by_lead else "Достигнут порог 30 очков (%d)!" % p1.score
			_add_log("[color=#ffd43b][b]ПОБЕДА %s! %s[/b][/color]" % [p1.name, game_state.win_reason])
		elif diff < 0:
			game_state.winner_id = p2.id
			game_state.win_reason = "Отрыв по шкале +%d (> 5)!" % abs_diff if by_lead else "Достигнут порог 30 очков (%d)!" % p2.score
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
