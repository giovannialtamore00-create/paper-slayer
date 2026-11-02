class_name BakedSprite
## Loads a baked frame set (tools/bake_sprites.sh + crop_frames.gd) from assets/sprites/<name>/:
## {"frames": Array[Texture2D], "anchor": Vector2 (feet / grip inside a frame), "fps": float}. Cached.

static var _cache := {}

static func load_set(set_name: String) -> Dictionary:
	if _cache.has(set_name):
		return _cache[set_name]
	var dir := "res://assets/sprites/%s/" % set_name
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "meta.json"))
	var frames: Array[Texture2D] = []
	for i in int(meta.frames):
		frames.append(load(dir + "frame_%02d.png" % i))
	var out := {"frames": frames, "anchor": Vector2(meta.anchor[0], meta.anchor[1]), "fps": float(meta.fps)}
	_cache[set_name] = out
	return out
