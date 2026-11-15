extends SceneTree
## Crops the baked mob frames (tools/bake_mobs.sh) to the area any frame uses, and writes meta.json
## next to them: anchor = the mob's ground point inside the cropped frame, fps, frame count.
## Run: $G --headless --path . -s res://tools/crop_frames.gd

const BAKE_SCALE := 0.5
const FPS := 12
## Ground point of each sketch, in sketch pixels (600x400 canvas).
const ANCHORS := {
	"goblin_judges": Vector2(200, 344),
	"objection_shot": Vector2(303, 268),
	"floating_gavel": Vector2(170, 334),
	"paper_hole": Vector2(200, 256),
	"appeal_ghost": Vector2(200, 338),
	"legal_paper": Vector2(260, 240),
	"pencil_knight": Vector2(130, 320),
	"foot_monster": Vector2(150, 322),
	"spinning_globe": Vector2(180, 330),
	"continent_chunk": Vector2(250, 200),
	"tombstone": Vector2(150, 322),
	"skeleton_hand": Vector2(250, 322),
	"revisionist": Vector2(190, 322),
	"emperor_bust": Vector2(150, 332),
	"mini_bust": Vector2(230, 332),
	"headset_chick": Vector2(300, 340),   # NPC
	"bidello": Vector2(290, 340),         # NPC
	"stagista/idle": Vector2(300, 340),   # follower (tools/bake_stagista.sh), feet
	"stagista/walk": Vector2(300, 340),
	"proud_mom": Vector2(300, 340),       # NPC (feet)
	"book_golem/idle": Vector2(300, 372),        # boss sets (tools/bake_boss.sh); anchor = tornado tip
	"book_golem/cast": Vector2(300, 372),
	"book_golem/teleport": Vector2(300, 372),
	# Act II kindergarten (tools/bake_kindergarten.sh, sketches/act2/K01-K13); anchor = ground point
	"wind_up_car": Vector2(150, 336),
	"block_tower": Vector2(192, 332),
	"torn_teddy": Vector2(180, 332),
	"rubber_duck": Vector2(190, 330),
	"bubble_bottle": Vector2(160, 332),
	"soap_bubble": Vector2(232, 234),     # centre
	"glue_bottle": Vector2(196, 332),
	"glue_puddle": Vector2(436, 330),     # centre
	"play_dough": Vector2(150, 332),
	"dough_half": Vector2(140, 332),
	"worms": Vector2(150, 334),           # hole centre
	"dirt_clod": Vector2(160, 276),       # centre
	"worm_hole": Vector2(150, 334),       # centre
	"big_worm": Vector2(220, 332),        # middle of the body
	"snail": Vector2(140, 332),
	"dandelion": Vector2(170, 332),
	"seed": Vector2(184, 192),
	"sand_bucket": Vector2(150, 332),
	"sand_castle": Vector2(380, 333),
	"toy_chest": Vector2(160, 332),
}
## The hero's frame sets (tools/bake_hero.sh), under assets/hero/. Anchor = between her feet.
const HERO_ANCHORS := {
	"pigtails/idle": Vector2(160, 330),
	"pigtails/walk": Vector2(160, 330),
	"pigtails/attack": Vector2(160, 330),
	"bimba/idle": Vector2(240, 330),      # Act II hero (tools/bake_bimba.sh)
	"bimba/walk": Vector2(240, 330),
	"bimba/attack": Vector2(240, 330),
}
## Small sprites (tools/bake_sprites.sh), under assets/sprites/. Anchor = feet, or the grip for the sword.
const SPRITE_ANCHORS := {
	"mudino": Vector2(300, 340),
	"sword": Vector2(150, 316),
	"boots": Vector2(300, 326),
	"dummy": Vector2(460, 340),
}

func _initialize() -> void:
	var dirs := {}
	for mob in ANCHORS:
		dirs["res://assets/mobs/" + mob] = ANCHORS[mob]
	for set_id in HERO_ANCHORS:
		dirs["res://assets/hero/" + set_id] = HERO_ANCHORS[set_id]
	for s in SPRITE_ANCHORS:
		dirs["res://assets/sprites/" + s] = SPRITE_ANCHORS[s]
	for mob in dirs:
		var dir := ProjectSettings.globalize_path(mob)
		if not DirAccess.dir_exists_absolute(dir):
			continue
		if FileAccess.file_exists(dir.path_join("meta.json")):
			continue                         # already cropped (e.g. the Law mobs after `bake_mobs.sh history`)
		var files := Array(DirAccess.get_files_at(dir)).filter(func(f: String): return f.ends_with(".png"))
		files.sort()
		var images: Array[Image] = []
		var used := Rect2i()
		for f in files:
			var img := Image.load_from_file(dir.path_join(f))
			images.append(img)
			var r := img.get_used_rect()
			used = r if used.size == Vector2i.ZERO else used.merge(r)
		used = used.grow(2).intersection(Rect2i(Vector2i.ZERO, images[0].get_size()))
		for i in images.size():
			images[i].get_region(used).save_png(dir.path_join(files[i]))
		var anchor: Vector2 = dirs[mob] * BAKE_SCALE - Vector2(used.position)
		var meta := {"anchor": [anchor.x, anchor.y], "fps": FPS, "frames": files.size(), "size": [used.size.x, used.size.y]}
		FileAccess.open(dir.path_join("meta.json"), FileAccess.WRITE).store_string(JSON.stringify(meta))
		print("%s: %d frames, %s, anchor %s" % [mob, files.size(), used.size, anchor])
	quit()
