class_name EffectSprite
extends Sprite2D
## 一次性短暂特效精灵（命中火花等）：带轻量对象池，播完回池复用。

static var _pool: Dictionary = {}
const MAX_POOL: int = 16

var _sprite_id: String = ""
var _data: Dictionary = {}
var _anim: String = ""
var _dur: float = 0.05
var _frame: int = 0
var _timer: float = 0.0


static func obtain(sprite_id: String, anim_name: String, frame_duration: float) -> EffectSprite:
	var arr: Array = _pool.get(sprite_id, [])
	var fx: EffectSprite = null
	while not arr.is_empty():
		var candidate = arr.pop_back()
		if is_instance_valid(candidate):
			fx = candidate
			break
	if fx == null:
		fx = EffectSprite.new()
	fx.setup(sprite_id, anim_name, frame_duration)
	return fx


func setup(sprite_id: String, anim_name: String, frame_duration: float) -> void:
	_sprite_id = sprite_id
	_data = SpriteData.get_sprite(sprite_id)
	texture = _data.get("texture")
	region_enabled = true
	_anim = anim_name
	_dur = frame_duration
	_frame = 0
	_timer = 0.0
	visible = true
	_update_rect()


func _process(delta: float) -> void:
	if _data.is_empty():
		return
	_timer += delta
	if _timer < _dur:
		return
	_timer -= _dur
	var anims: Dictionary = _data.get("animations", {})
	var anim: Dictionary = anims.get(_anim, {})
	var length: int = int(anim.get("length", 1))
	if length <= 1:
		_recycle()
		return
	_frame += 1
	if _frame >= length:
		_recycle()
		return
	_update_rect()


func _recycle() -> void:
	visible = false
	var arr: Array = _pool.get(_sprite_id, [])
	if arr.size() < MAX_POOL:
		arr.append(self)
		_pool[_sprite_id] = arr
	else:
		queue_free()


func _update_rect() -> void:
	region_rect = SpriteData.get_frame_rect(_data, _anim, _frame)


func _exit_tree() -> void:
	var arr: Array = _pool.get(_sprite_id, [])
	arr.erase(self)
