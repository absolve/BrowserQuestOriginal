class_name Types
extends RefCounted
## 移植自 shared/js/gametypes.js：消息类型、实体类型、方向常量与判定规则。

# ---------- 消息类型 ----------
enum Messages {
	HELLO = 0,
	WELCOME = 1,
	SPAWN = 2,
	DESPAWN = 3,
	MOVE = 4,
	LOOTMOVE = 5,
	AGGRO = 6,
	ATTACK = 7,
	HIT = 8,
	HURT = 9,
	HEALTH = 10,
	CHAT = 11,
	LOOT = 12,
	EQUIP = 13,
	DROP = 14,
	TELEPORT = 15,
	DAMAGE = 16,
	POPULATION = 17,
	KILL = 18,
	LIST = 19,
	WHO = 20,
	ZONE = 21,
	DESTROY = 22,
	HP = 23,
	BLINK = 24,
	OPEN = 25,
	CHECK = 26,
}

const MESSAGE_NAMES: Array[String] = [
	"HELLO", "WELCOME", "SPAWN", "DESPAWN", "MOVE", "LOOTMOVE", "AGGRO",
	"ATTACK", "HIT", "HURT", "HEALTH", "CHAT", "LOOT", "EQUIP", "DROP",
	"TELEPORT", "DAMAGE", "POPULATION", "KILL", "LIST", "WHO", "ZONE",
	"DESTROY", "HP", "BLINK", "OPEN", "CHECK",
]

# ---------- 实体类型 ----------
enum Entities {
	WARRIOR = 1,
	RAT = 2,
	SKELETON = 3,
	GOBLIN = 4,
	OGRE = 5,
	SPECTRE = 6,
	CRAB = 7,
	BAT = 8,
	WIZARD = 9,
	EYE = 10,
	SNAKE = 11,
	SKELETON2 = 12,
	BOSS = 13,
	DEATHKNIGHT = 14,
	FIREFOX = 20,
	CLOTHARMOR = 21,
	LEATHERARMOR = 22,
	MAILARMOR = 23,
	PLATEARMOR = 24,
	REDARMOR = 25,
	GOLDENARMOR = 26,
	FLASK = 35,
	BURGER = 36,
	CHEST = 37,
	FIREPOTION = 38,
	CAKE = 39,
	GUARD = 40,
	KING = 41,
	OCTOCAT = 42,
	VILLAGEGIRL = 43,
	VILLAGER = 44,
	PRIEST = 45,
	SCIENTIST = 46,
	AGENT = 47,
	RICK = 48,
	NYAN = 49,
	SORCERER = 50,
	BEACHNPC = 51,
	FORESTNPC = 52,
	DESERTNPC = 53,
	LAVANPC = 54,
	CODER = 55,
	SWORD1 = 60,
	SWORD2 = 61,
	REDSWORD = 62,
	GOLDENSWORD = 63,
	MORNINGSTAR = 64,
	AXE = 65,
	BLUESWORD = 66,
}

# ---------- 方向 ----------
enum Orientations {
	UP = 1,
	DOWN = 2,
	LEFT = 3,
	RIGHT = 4,
}

# kind -> 类别（player/mob/npc/weapon/armor/object）
static var _category: Dictionary = {
	Entities.WARRIOR: "player",
	Entities.RAT: "mob", Entities.SKELETON: "mob", Entities.GOBLIN: "mob",
	Entities.OGRE: "mob", Entities.SPECTRE: "mob", Entities.DEATHKNIGHT: "mob",
	Entities.CRAB: "mob", Entities.SNAKE: "mob", Entities.BAT: "mob",
	Entities.WIZARD: "mob", Entities.EYE: "mob", Entities.SKELETON2: "mob",
	Entities.BOSS: "mob",
	Entities.SWORD1: "weapon", Entities.SWORD2: "weapon", Entities.AXE: "weapon",
	Entities.REDSWORD: "weapon", Entities.BLUESWORD: "weapon",
	Entities.GOLDENSWORD: "weapon", Entities.MORNINGSTAR: "weapon",
	Entities.FIREFOX: "armor", Entities.CLOTHARMOR: "armor",
	Entities.LEATHERARMOR: "armor", Entities.MAILARMOR: "armor",
	Entities.PLATEARMOR: "armor", Entities.REDARMOR: "armor",
	Entities.GOLDENARMOR: "armor",
	Entities.FLASK: "object", Entities.CAKE: "object", Entities.BURGER: "object",
	Entities.CHEST: "object", Entities.FIREPOTION: "object",
	Entities.GUARD: "npc", Entities.VILLAGEGIRL: "npc", Entities.VILLAGER: "npc",
	Entities.CODER: "npc", Entities.SCIENTIST: "npc", Entities.PRIEST: "npc",
	Entities.KING: "npc", Entities.RICK: "npc", Entities.NYAN: "npc",
	Entities.SORCERER: "npc", Entities.AGENT: "npc", Entities.OCTOCAT: "npc",
	Entities.BEACHNPC: "npc", Entities.FORESTNPC: "npc", Entities.DESERTNPC: "npc",
	Entities.LAVANPC: "npc",
}

# kind 数值 -> 名称字符串（与原始 kinds 键一致，用于定位精灵文件名）
static var _name_by_kind: Dictionary = {
	Entities.WARRIOR: "warrior",
	Entities.RAT: "rat", Entities.SKELETON: "skeleton", Entities.GOBLIN: "goblin",
	Entities.OGRE: "ogre", Entities.SPECTRE: "spectre", Entities.DEATHKNIGHT: "deathknight",
	Entities.CRAB: "crab", Entities.SNAKE: "snake", Entities.BAT: "bat",
	Entities.WIZARD: "wizard", Entities.EYE: "eye", Entities.SKELETON2: "skeleton2",
	Entities.BOSS: "boss",
	Entities.SWORD1: "sword1", Entities.SWORD2: "sword2", Entities.AXE: "axe",
	Entities.REDSWORD: "redsword", Entities.BLUESWORD: "bluesword",
	Entities.GOLDENSWORD: "goldensword", Entities.MORNINGSTAR: "morningstar",
	Entities.FIREFOX: "firefox", Entities.CLOTHARMOR: "clotharmor",
	Entities.LEATHERARMOR: "leatherarmor", Entities.MAILARMOR: "mailarmor",
	Entities.PLATEARMOR: "platearmor", Entities.REDARMOR: "redarmor",
	Entities.GOLDENARMOR: "goldenarmor",
	Entities.FLASK: "flask", Entities.CAKE: "cake", Entities.BURGER: "burger",
	Entities.CHEST: "chest", Entities.FIREPOTION: "firepotion",
	Entities.GUARD: "guard", Entities.VILLAGEGIRL: "villagegirl",
	Entities.VILLAGER: "villager", Entities.CODER: "coder",
	Entities.SCIENTIST: "scientist", Entities.PRIEST: "priest", Entities.KING: "king",
	Entities.RICK: "rick", Entities.NYAN: "nyan", Entities.SORCERER: "sorcerer",
	Entities.AGENT: "agent", Entities.OCTOCAT: "octocat", Entities.BEACHNPC: "beachnpc",
	Entities.FORESTNPC: "forestnpc", Entities.DESERTNPC: "desertnpc",
	Entities.LAVANPC: "lavanpc",
}

static var RANKED_WEAPONS: Array = [
	Entities.SWORD1, Entities.SWORD2, Entities.AXE, Entities.MORNINGSTAR,
	Entities.BLUESWORD, Entities.REDSWORD, Entities.GOLDENSWORD,
]

static var RANKED_ARMORS: Array = [
	Entities.CLOTHARMOR, Entities.LEATHERARMOR, Entities.MAILARMOR,
	Entities.PLATEARMOR, Entities.REDARMOR, Entities.GOLDENARMOR,
]

static func get_category(kind: int) -> String:
	return _category.get(kind, "")

static func is_player(kind: int) -> bool: return get_category(kind) == "player"
static func is_mob(kind: int) -> bool: return get_category(kind) == "mob"
static func is_npc(kind: int) -> bool: return get_category(kind) == "npc"
static func is_character(kind: int) -> bool: return is_mob(kind) or is_npc(kind) or is_player(kind)
static func is_armor(kind: int) -> bool: return get_category(kind) == "armor"
static func is_weapon(kind: int) -> bool: return get_category(kind) == "weapon"
static func is_object(kind: int) -> bool: return get_category(kind) == "object"
static func is_chest(kind: int) -> bool: return kind == Entities.CHEST

static func is_item(kind: int) -> bool:
	return is_weapon(kind) or is_armor(kind) or (is_object(kind) and not is_chest(kind))

static func is_healing_item(kind: int) -> bool:
	return kind == Entities.FLASK or kind == Entities.BURGER

# 非主动攻击怪物（原版 mobs.js 中 isAggressive=false）
const NON_AGGRESSIVE: Array = [Entities.RAT, Entities.BAT]
# 仇恨范围大于 1 格的怪物（原版 aggroRange=3）
const LONG_AGGRO: Dictionary = {Entities.BOSS: 3, Entities.DEATHKNIGHT: 3}

static func is_aggressive_mob(kind: int) -> bool:
	return is_mob(kind) and not NON_AGGRESSIVE.has(kind)

static func aggro_range(kind: int) -> int:
	return int(LONG_AGGRO.get(kind, 1))

## 各怪物覆盖速度（毫秒），对照 client/js/mobs.js；缺省项回落到角色基值。
## key：move=每格移动时长，atk=攻击帧间隔，walk=行走帧间隔，idle=待机关隔。
static var MOB_SPEEDS: Dictionary = {
	Entities.RAT: { "move": 350, "idle": 700 },
	Entities.SKELETON: { "move": 350, "atk": 100, "idle": 800 },
	Entities.SKELETON2: { "move": 200, "atk": 100, "idle": 800, "walk": 200 },
	Entities.SPECTRE: { "move": 150, "atk": 50, "idle": 200, "walk": 200 },
	Entities.DEATHKNIGHT: { "move": 220, "atk": 50, "walk": 100, "idle": 450 },
	Entities.GOBLIN: { "move": 150, "atk": 60, "idle": 600 },
	Entities.OGRE: { "move": 300, "atk": 100, "idle": 600 },
	Entities.CRAB: { "move": 200, "atk": 40, "idle": 500 },
	Entities.SNAKE: { "move": 200, "atk": 40, "idle": 250, "walk": 100 },
	Entities.EYE: { "move": 200, "atk": 40, "idle": 50 },
	Entities.BAT: { "move": 120, "atk": 90, "idle": 90, "walk": 85 },
	Entities.WIZARD: { "move": 200, "atk": 100, "idle": 150 },
	Entities.BOSS: { "move": 300, "atk": 50, "idle": 400 },
}


static func get_mob_speed_ms(kind: int, key: String) -> int:
	var data: Dictionary = MOB_SPEEDS.get(kind, {})
	return int(data.get(key, -1))


## 各 NPC 覆盖速度（毫秒），对照 client/js/npcs.js；缺省回落角色基值。
static var NPC_SPEEDS: Dictionary = {
	Entities.NYAN: { "idle": 50 },
	Entities.SORCERER: { "idle": 150 },
}


static func get_npc_speed_ms(kind: int, key: String) -> int:
	var data: Dictionary = NPC_SPEEDS.get(kind, {})
	return int(data.get(key, -1))

static func is_expendable_item(kind: int) -> bool:
	return is_healing_item(kind) or kind == Entities.FIREPOTION or kind == Entities.CAKE

static func get_kind_name(kind: int) -> String:
	return _name_by_kind.get(kind, "")

static func get_kind_from_name(name: String) -> int:
	for k in _name_by_kind:
		if _name_by_kind[k] == name:
			return k
	return 0

static func get_weapon_rank(weapon_kind: int) -> int:
	return RANKED_WEAPONS.find(weapon_kind)

static func get_armor_rank(armor_kind: int) -> int:
	return RANKED_ARMORS.find(armor_kind)

## 拾取提示文案（对照 client/js/items.js 的 lootMessage）。
static var LOOT_MESSAGES: Dictionary = {
	Entities.SWORD2: "You pick up a steel sword",
	Entities.AXE: "You pick up an axe",
	Entities.REDSWORD: "You pick up a blazing sword",
	Entities.BLUESWORD: "You pick up a magic sword",
	Entities.GOLDENSWORD: "You pick up the ultimate sword",
	Entities.MORNINGSTAR: "You pick up a morning star",
	Entities.LEATHERARMOR: "You equip a leather armor",
	Entities.MAILARMOR: "You equip a mail armor",
	Entities.PLATEARMOR: "You equip a plate armor",
	Entities.REDARMOR: "You equip a ruby armor",
	Entities.GOLDENARMOR: "You equip a golden armor",
	Entities.FLASK: "You drink a health potion",
	Entities.CAKE: "You eat a cake",
	Entities.BURGER: "You can haz rat burger",
	Entities.FIREPOTION: "You feel the power of Firefox!",
}

## 击杀提示里的怪物显示名覆盖（对照 client/js/game.js onPlayerKillMob）。
static var KILL_NAMES: Dictionary = {
	Entities.SKELETON2: "greater skeleton",
	Entities.EYE: "evil eye",
	Entities.DEATHKNIGHT: "death knight",
}

## 装备/消耗品展示名（tooltip 用，原版前端未提供，按 lootMessage 与精灵名整理）。
static var ITEM_NAMES: Dictionary = {
	Entities.SWORD1: "Short Sword",
	Entities.SWORD2: "Steel Sword",
	Entities.AXE: "Axe",
	Entities.MORNINGSTAR: "Morning Star",
	Entities.BLUESWORD: "Magic Sword",
	Entities.REDSWORD: "Blazing Sword",
	Entities.GOLDENSWORD: "Ultimate Sword",
	Entities.CLOTHARMOR: "Cloth Armor",
	Entities.LEATHERARMOR: "Leather Armor",
	Entities.MAILARMOR: "Mail Armor",
	Entities.PLATEARMOR: "Plate Armor",
	Entities.REDARMOR: "Ruby Armor",
	Entities.GOLDENARMOR: "Golden Armor",
	Entities.FLASK: "Health Potion",
	Entities.CAKE: "Cake",
	Entities.BURGER: "Rat Burger",
	Entities.FIREPOTION: "Firefox Potion",
}

## 物品简短描述（tooltip 第三行）。
static var ITEM_DESCS: Dictionary = {
	Entities.SWORD1: "A plain starter blade.",
	Entities.SWORD2: "A sturdy steel blade.",
	Entities.AXE: "A heavy chopping axe.",
	Entities.MORNINGSTAR: "A spiked heavy mace.",
	Entities.BLUESWORD: "A sword imbued with magic.",
	Entities.REDSWORD: "A blade wreathed in flame.",
	Entities.GOLDENSWORD: "The ultimate sword of legend.",
	Entities.CLOTHARMOR: "Light protective cloth.",
	Entities.LEATHERARMOR: "Tough leather padding.",
	Entities.MAILARMOR: "Riveted chain mail.",
	Entities.PLATEARMOR: "Heavy forged plates.",
	Entities.REDARMOR: "Armor set with a ruby.",
	Entities.GOLDENARMOR: "The golden armor of kings.",
	Entities.FLASK: "Restores some health.",
	Entities.CAKE: "A sweet treat that heals.",
	Entities.BURGER: "A hearty rat burger.",
	Entities.FIREPOTION: "Grants temporary invincibility.",
}

## 品质档位：按武器/护甲排名映射 [名称, 颜色]。
static var QUALITY_TIERS: Array = [
	["Common", Color(0.78, 0.78, 0.78)],
	["Uncommon", Color(0.55, 0.75, 0.35)],
	["Rare", Color(0.35, 0.62, 0.96)],
	["Epic", Color(0.71, 0.35, 0.96)],
	["Legendary", Color(0.96, 0.54, 0.23)],
	["Legendary", Color(0.96, 0.77, 0.26)],
	["Ultimate", Color(1.0, 0.84, 0.0)],
]


static func get_item_display_name(kind: int) -> String:
	if ITEM_NAMES.has(kind):
		return String(ITEM_NAMES[kind])
	var n := get_kind_name(kind)
	return n.capitalize().replace("_", " ")


static func get_item_description(kind: int) -> String:
	return String(ITEM_DESCS.get(kind, ""))


static func item_rank(kind: int) -> int:
	if is_weapon(kind):
		return get_weapon_rank(kind)
	if is_armor(kind):
		return get_armor_rank(kind)
	return -1


## 第二行属性/类型说明；消耗品无攻防数值。
static func item_stat_line(kind: int) -> String:
	if is_weapon(kind):
		return "Attack %d" % (get_weapon_rank(kind) + 1)
	if is_armor(kind):
		return "Defense %d" % (get_armor_rank(kind) + 1)
	match kind:
		Entities.FLASK, Entities.CAKE, Entities.BURGER:
			return "Consumable"
		Entities.FIREPOTION:
			return "Consumable · Buff"
	return ""


## 返回 [品质名, 颜色]；非装备按 Common 处理。
static func item_quality(kind: int) -> Array:
	var r := item_rank(kind)
	if r < 0:
		return QUALITY_TIERS[0]
	var i := clampi(r, 0, QUALITY_TIERS.size() - 1)
	return QUALITY_TIERS[i]


static func get_kill_display_name(kind: int) -> String:
	if KILL_NAMES.has(kind):
		return String(KILL_NAMES[kind])
	var n := get_kind_name(kind)
	if n.is_empty():
		return ""
	while n.length() > 0 and n[-1].is_valid_int():
		n = n.left(n.length() - 1)
	return n.replace("_", " ")

static func get_orientation_name(o: int) -> String:
	match o:
		Orientations.LEFT: return "left"
		Orientations.RIGHT: return "right"
		Orientations.UP: return "up"
		Orientations.DOWN: return "down"
	return "down"

static func get_message_name(value: int) -> String:
	if value >= 0 and value < MESSAGE_NAMES.size():
		return MESSAGE_NAMES[value]
	return "UNKNOWN"
