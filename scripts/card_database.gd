class_name CardDatabase
extends RefCounted

# База данных карт нежити для игры «Крипта Двух Королей»

const CARDS: Dictionary = {
	"bone_vessel": {
		"id": "bone_vessel",
		"name": "Костяной Сосуд",
		"category": "Скелет",
		"mana_cost": 0,
		"soul_cost": 0,
		"pay_mode": "MANA",
		"attack": 0,
		"health": 1,
		"desc": "Бесплатная жертва. При смерти даёт +1 доп. душу (всего 2 души).",
		"color": Color("#e9ecef"),
		"art": "",
		"art_icon": ""
	},
	"grave_rat": {
		"id": "grave_rat",
		"name": "Могильная Крыса",
		"category": "Зверь",
		"mana_cost": 0,
		"soul_cost": 0,
		"pay_mode": "MANA",
		"attack": 1,
		"health": 1,
		"desc": "Бесплатный боец склепа. Отлично подходит для раннего натиска или жертвы.",
		"color": Color("#a9e34b"),
		"art": "",
		"art_icon": ""
	},
	"bone_servant": {
		"id": "bone_servant",
		"name": "Костяной Слуга",
		"category": "Скелет",
		"mana_cost": 1,
		"soul_cost": 1,
		"pay_mode": "OR", # Можно оплатить 1 маной ИЛИ 1 душой
		"attack": 1,
		"health": 1,
		"desc": "При смерти: дарует +1 доп. душу (всего 2 души).",
		"color": Color("#adb5bd"),
		"art": "",
		"art_icon": ""
	},
	"heap_of_bones": {
		"id": "heap_of_bones",
		"name": "Кучка Костей",
		"category": "Скелет",
		"mana_cost": 1,
		"soul_cost": 0,
		"pay_mode": "MANA",
		"attack": 0,
		"health": 3,
		"desc": "При смерти: призывает Костяного Слугу (1/1).",
		"color": Color("#868e96"),
		"art": "",
		"art_icon": ""
	},
	"mana_obelisk": {
		"id": "mana_obelisk",
		"name": "Обелиск Маны",
		"category": "Реликвия",
		"mana_cost": 1,
		"soul_cost": 0,
		"pay_mode": "MANA",
		"attack": 0,
		"health": 4,
		"desc": "В начале каждого вашего хода приносит +1 доп. ману.",
		"color": Color("#339af0"),
		"art": "",
		"art_icon": ""
	},
	"bone_alchemist": {
		"id": "bone_alchemist",
		"name": "Алхимик Костей",
		"category": "Культист",
		"mana_cost": 0,
		"soul_cost": 1,
		"pay_mode": "SOULS",
		"attack": 1,
		"health": 2,
		"desc": "При выходе: дарует +2 маны сразу.",
		"color": Color("#74c0fc"),
		"art": "",
		"art_icon": ""
	},
	"whisper_of_darkness": {
		"id": "whisper_of_darkness",
		"name": "Шёпот Тьмы",
		"category": "Призрак",
		"mana_cost": 0,
		"soul_cost": 1,
		"pay_mode": "SOULS",
		"attack": 1,
		"health": 2,
		"desc": "При выходе: перетягивает 1 очко у врага к вам (или +1).",
		"color": Color("#4dabf7"),
		"art": "",
		"art_icon": ""
	},
	"mana_wraith": {
		"id": "mana_wraith",
		"name": "Пожиратель Эфира",
		"category": "Призрак",
		"mana_cost": 2,
		"soul_cost": 0,
		"pay_mode": "MANA",
		"attack": 2,
		"health": 2,
		"desc": "При нанесении урона дарует владельцу столько же маны.",
		"color": Color("#22b8cf"),
		"art": "",
		"art_icon": ""
	},
	"crypt_ghoul": {
		"id": "crypt_ghoul",
		"name": "Чумной Упырь",
		"category": "Зомби",
		"mana_cost": 2,
		"soul_cost": 2,
		"pay_mode": "OR",
		"attack": 2,
		"health": 3,
		"desc": "При смерти: наносит 2 урона существу напротив.",
		"color": Color("#51cf66"),
		"art": "",
		"art_icon": ""
	},
	"shadow_assassin": {
		"id": "shadow_assassin",
		"name": "Тень Склепа",
		"category": "Призрак",
		"mana_cost": 0,
		"soul_cost": 2,
		"pay_mode": "SOULS",
		"attack": 3,
		"health": 1,
		"desc": "При выходе: наносит 2 урона существу напротив.",
		"color": Color("#b197fc"),
		"art": "",
		"art_icon": ""
	},
	"wall_of_flesh": {
		"id": "wall_of_flesh",
		"name": "Стена Плоти",
		"category": "Плоть",
		"mana_cost": 3,
		"soul_cost": 0,
		"pay_mode": "MANA",
		"attack": 1,
		"health": 6,
		"desc": "Пассив: соседние союзники получают +1/+1.",
		"color": Color("#f06595"),
		"art": "",
		"art_icon": ""
	},
	"bone_golem": {
		"id": "bone_golem",
		"name": "Костяной Голем",
		"category": "Скелет",
		"mana_cost": 4,
		"soul_cost": 0,
		"pay_mode": "MANA",
		"attack": 3,
		"health": 5,
		"desc": "Пассив: +1 к силе за каждого павшего союзника.",
		"color": Color("#dee2e6"),
		"art": "",
		"art_icon": ""
	},
	"death_knight": {
		"id": "death_knight",
		"name": "Рыцарь Смерти",
		"category": "Элита",
		"mana_cost": 5,
		"soul_cost": 0,
		"pay_mode": "MANA",
		"attack": 5,
		"health": 6,
		"desc": "При выходе: +1 душа. При смерти: ещё +1 доп. душа (всего 2 души).",
		"color": Color("#ff8787"),
		"art": "",
		"art_icon": ""
	},
	"bone_king": {
		"id": "bone_king",
		"name": "Король Костей",
		"category": "Элита",
		"mana_cost": 3,
		"soul_cost": 3,
		"pay_mode": "AND", # Требует И 3 маны, И 3 души!
		"attack": 4,
		"health": 6,
		"desc": "Пассив: все ваши скелеты получают +1 к силе.",
		"color": Color("#ffd43b"),
		"art": "",
		"art_icon": ""
	}
}

static func get_card(id: String) -> Dictionary:
	if CARDS.has(id):
		return CARDS[id].duplicate(true)
	return {}

static func create_starter_deck() -> Array[String]:
	var deck: Array[String] = [
		"bone_vessel", "bone_vessel", "bone_vessel",
		"grave_rat", "grave_rat",
		"mana_obelisk", "mana_obelisk",
		"bone_alchemist", "bone_alchemist",
		"mana_wraith", "mana_wraith",
		"bone_servant", "bone_servant",
		"heap_of_bones", "heap_of_bones",
		"whisper_of_darkness", "whisper_of_darkness",
		"crypt_ghoul", "crypt_ghoul",
		"shadow_assassin", "shadow_assassin",
		"wall_of_flesh",
		"bone_golem",
		"death_knight",
		"bone_king"
	]
	deck.shuffle()
	return deck
