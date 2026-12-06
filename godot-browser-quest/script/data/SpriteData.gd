class_name SpriteData
extends RefCounted
## 加载并缓存精灵动画元数据（data/sprites/*.json）与对应纹理（sprite/<id>.png）。
## 迁入精灵 PNG 均为 3 倍源图：源帧像素 = JSON 逻辑宽高 × RENDER_SCALE。

const RENDER_SCALE: int = 3

static var _cache: Dictionary = {}

## 返回 {id, texture, width, height, offset_x, offset_y, animations:{name:{length,row}}}
static func get_sprite(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]

	var data: Dictionary = {
		"id": id,
		"texture": null,
		"width": 16,
		"height": 16,
		"offset_x": -16,
		"offset_y": -16,
		"animations": {},
	}

	var json_path := "res://data/sprites/%s.json" % id
	if FileAccess.file_exists(json_path):
		var f := FileAccess.open(json_path, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			data.width = int(parsed.get("width", 16))
			data.height = int(parsed.get("height", 16))
			data.offset_x = int(parsed.get("offset_x", -16))
			data.offset_y = int(parsed.get("offset_y", -16))
			data.animations = parsed.get("animations", {})

	var tex_path := "res://sprite/%s.png" % id
	if ResourceLoader.exists(tex_path):
		data.texture = load(tex_path)

	_cache[id] = data
	return data

## 取某动画某一帧在精灵图上的裁剪矩形（源图 3 倍，帧边长 ×RENDER_SCALE）。
static func get_frame_rect(sprite: Dictionary, animation_name: String, frame: int) -> Rect2:
	var anims: Dictionary = sprite.get("animations", {})
	var anim: Dictionary = anims.get(animation_name, {})
	var length: int = int(anim.get("length", 1))
	var row: int = int(anim.get("row", 0))
	var w: int = int(sprite.get("width", 16)) * RENDER_SCALE
	var h: int = int(sprite.get("height", 16)) * RENDER_SCALE
	var i: int = clampi(frame, 0, maxi(length - 1, 0))
	return Rect2(i * w, row * h, w, h)

static func has_animation(sprite: Dictionary, animation_name: String) -> bool:
	return sprite.get("animations", {}).has(animation_name)
