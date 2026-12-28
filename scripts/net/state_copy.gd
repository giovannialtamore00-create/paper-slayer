extends RefCounted
class_name StateCopy
## Copies the plain values of an object's own script variables (numbers, yes/no, points; with `lists` also texts and
## lists of plain values), so one game can take them over from the other. Links to other nodes are left alone.

const SIMPLE := [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_VECTOR2]
const LISTS := [TYPE_STRING, TYPE_ARRAY, TYPE_DICTIONARY]
const LOCAL_ONLY := ["aim_with_mouse", "_mouse_attack_held"]    # this computer's mouse

static func save(o: Object, lists := false) -> Dictionary:
	var out := {}
	if o is Node2D:
		out["position"] = o.position
	if o is CharacterBody2D:
		out["velocity"] = o.velocity
	for p in o.get_property_list():
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or p.name in LOCAL_ONLY:
			continue
		var v = o.get(p.name)
		if typeof(v) in SIMPLE or (lists and typeof(v) in LISTS and _plain(v)):
			out[p.name] = v
		elif v is RandomNumberGenerator:
			out[p.name] = {"seed": v.seed, "state": v.state}      # its next rolls
	return out.duplicate(true)

static func restore(o: Object, values: Dictionary) -> void:
	for key in values:
		var v = values[key]
		var now = o.get(key)
		if now is RandomNumberGenerator:
			now.seed = v.seed
			now.state = v.state
		elif now is Array:
			now.assign(v.duplicate(true))      # keeps the list's type
		elif typeof(now) == typeof(v):
			o.set(key, v.duplicate(true) if v is Dictionary else v)

static func _plain(v) -> bool:
	if v is Array:
		return v.all(func(x): return _plain(x))
	if v is Dictionary:
		return _plain(v.values()) and _plain(v.keys())
	return typeof(v) in SIMPLE or v is String
