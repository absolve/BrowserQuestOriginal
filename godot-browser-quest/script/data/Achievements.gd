class_name Achievements
extends RefCounted
## 原版 20 项成就定义（对照 client/js/game.js initAchievements）。
## key 为原版常量名；id 为原版序号；hidden 为隐藏成就。

static var LIST: Dictionary = {
	"A_TRUE_WARRIOR": {"id": 1, "name": "A True Warrior", "desc": "Find a new weapon", "hidden": false},
	"INTO_THE_WILD": {"id": 2, "name": "Into the Wild", "desc": "Venture outside the village", "hidden": false},
	"ANGRY_RATS": {"id": 3, "name": "Angry Rats", "desc": "Kill 10 rats", "hidden": false},
	"SMALL_TALK": {"id": 4, "name": "Small Talk", "desc": "Talk to a non-player character", "hidden": false},
	"FAT_LOOT": {"id": 5, "name": "Fat Loot", "desc": "Get a new armor set", "hidden": false},
	"UNDERGROUND": {"id": 6, "name": "Underground", "desc": "Explore at least one cave", "hidden": false},
	"AT_WORLDS_END": {"id": 7, "name": "At World's End", "desc": "Reach the south shore", "hidden": false},
	"COWARD": {"id": 8, "name": "Coward", "desc": "Successfully escape an enemy", "hidden": false},
	"TOMB_RAIDER": {"id": 9, "name": "Tomb Raider", "desc": "Find the graveyard", "hidden": false},
	"SKULL_COLLECTOR": {"id": 10, "name": "Skull Collector", "desc": "Kill 10 skeletons", "hidden": false},
	"NINJA_LOOT": {"id": 11, "name": "Ninja Loot", "desc": "Get hold of an item you didn't fight for", "hidden": false},
	"NO_MANS_LAND": {"id": 12, "name": "No Man's Land", "desc": "Travel through the desert", "hidden": false},
	"HUNTER": {"id": 13, "name": "Hunter", "desc": "Kill 50 enemies", "hidden": false},
	"STILL_ALIVE": {"id": 14, "name": "Still Alive", "desc": "Revive your character five times", "hidden": false},
	"MEATSHIELD": {"id": 15, "name": "Meatshield", "desc": "Take 5,000 points of damage", "hidden": false},
	"HOT_SPOT": {"id": 16, "name": "Hot Spot", "desc": "Enter the volcanic mountains", "hidden": false},
	"HERO": {"id": 17, "name": "Hero", "desc": "Defeat the final boss", "hidden": false},
	"FOXY": {"id": 18, "name": "Foxy", "desc": "Find the Firefox costume", "hidden": true},
	"FOR_SCIENCE": {"id": 19, "name": "For Science", "desc": "Enter into a portal", "hidden": true},
	"RICKROLLD": {"id": 20, "name": "Rickroll'd", "desc": "Take some singing lessons", "hidden": true},
}


static func get_def(key: String) -> Dictionary:
	return LIST.get(key, {})


static func get_by_id(id: int) -> Dictionary:
	for k in LIST:
		if int(LIST[k]["id"]) == id:
			return LIST[k]
	return {}
