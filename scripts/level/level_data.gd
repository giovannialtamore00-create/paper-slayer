class_name LevelData
## Level 1: University. Floor layouts in tiles (1 tile = TILE px). Read by Dungeon.
## Floor 0 = ground (hall + auditorium for the boss), 1 = Law, 2 = History, 3 = outside the university.
## A floor = rooms + corridors (walkable rects), obstacles inside rooms (solid), stairs (walk on = change floor;
## dir "up" / "down" = stairs, "out" / "in" = the front door's threshold, not drawn).
## Room "cuts" are rects removed from the room rect, to give it its shape (L, cross, U, octagon...).
## Obstacle kinds (drawn by FloorView): desk, bench, shelf, cabinet, column, pit, table, pedestal, tomb, lamp.
## Floor "doors": FrontDoor [{"rect", "needs": room id that must be cleared (none = open), "swing": -1 up / 1 down}].
## Floor "steps" (rects), "gates" (wall segments like windows), "street" (rect), "sign" ([text, tile]): drawing only.
## Room "mobs": [mob id, tile]. Walking into a room with mobs locks its doorways until they are all beaten.
## Room "unlock_when_cleared": [floor indexes]: doorways stay locked until every mob room on them is cleared.
## Floor "windows": wall segments in tile lines (Rect2i with width 0 = on a vertical wall, height 0 = horizontal), drawing only.

const TILE := 48

const FLOORS := [
	{
		"name": "Ground floor",
		"size": Vector2i(56, 32),
		"start": Vector2i(14, 27),
		"rooms": [
			{"id": "auditorium", "name": "Great Auditorium", "rect": Rect2i(6, 1, 44, 22),
				"cuts": [Rect2i(6, 1, 4, 3), Rect2i(46, 1, 4, 3)],
				"obstacles": [
					["desk", Rect2i(27, 4, 2, 1)],                                    # lectern
					["column", Rect2i(10, 6, 1, 1)], ["column", Rect2i(45, 6, 1, 1)],
					["column", Rect2i(10, 13, 1, 1)], ["column", Rect2i(45, 13, 1, 1)],
					["bench", Rect2i(9, 17, 13, 1)], ["bench", Rect2i(34, 17, 13, 1)],
					["bench", Rect2i(9, 20, 13, 1)], ["bench", Rect2i(34, 20, 13, 1)],
				],
				"mobs": [["book_golem", Vector2i(28, 12)]],                            # the boss
				"unlock_when_cleared": [1, 2]},                                       # opens once every Law and History room is cleared
		],
		"corridors": [Rect2i(10, 24, 36, 6), Rect2i(26, 23, 4, 1), Rect2i(46, 25, 3, 4), Rect2i(26, 30, 4, 2)],
		"stairs": [{"rect": Rect2i(46, 25, 3, 4), "dir": "up", "to": 1, "arrive": Vector2i(6, 18)},
			{"rect": Rect2i(26, 31, 4, 1), "dir": "out", "to": 3, "arrive": Vector2i(20, 3)}],   # past the front door
		"doors": [{"rect": Rect2i(26, 30, 4, 1), "needs": "auditorium", "swing": -1.0}],    # front door, hall's bottom wall
		"dummies": [Vector2i(18, 25), Vector2i(20, 25), Vector2i(22, 25)],   # training dummies (not solid)
	},
	{
		"name": "Law",
		"size": Vector2i(56, 36),
		"rooms": [
			{"id": "law_courtroom", "name": "Courtroom", "rect": Rect2i(5, 1, 22, 14),
				"cuts": [Rect2i(5, 1, 3, 3), Rect2i(24, 1, 3, 3)],
				"obstacles": [
					["desk", Rect2i(12, 2, 8, 2)],                                    # judge's bench
					["bench", Rect2i(7, 6, 6, 1)], ["bench", Rect2i(7, 9, 6, 1)], ["bench", Rect2i(7, 12, 6, 1)],
					["bench", Rect2i(19, 6, 6, 1)], ["bench", Rect2i(19, 9, 6, 1)], ["bench", Rect2i(19, 12, 6, 1)],
				],
				"loot": Vector2i(22, 2),
				"mobs": [["goblin_judges", Vector2i(16, 6)], ["goblin_judges", Vector2i(9, 7)], ["goblin_judges", Vector2i(22, 7)],
					["goblin_judges", Vector2i(16, 11)], ["goblin_judges", Vector2i(10, 10)]]},
			{"id": "law_library", "name": "Law Library", "rect": Rect2i(30, 1, 22, 14),
				"cuts": [],
				"obstacles": [
					["shelf", Rect2i(33, 3, 1, 4)], ["shelf", Rect2i(33, 9, 1, 4)],
					["shelf", Rect2i(36, 3, 1, 4)], ["shelf", Rect2i(36, 9, 1, 4)],
					["shelf", Rect2i(44, 3, 1, 4)], ["shelf", Rect2i(44, 9, 1, 4)],
					["shelf", Rect2i(47, 3, 1, 4)], ["shelf", Rect2i(47, 9, 1, 4)],
					["table", Rect2i(39, 4, 3, 2)],
				],
				"loot": Vector2i(40, 2),
				"mobs": [["floating_gavel", Vector2i(40, 8)], ["floating_gavel", Vector2i(50, 4)], ["paper_hole", Vector2i(34, 8)],
					["floating_gavel", Vector2i(41, 11)], ["paper_hole", Vector2i(50, 11)]]},
			{"id": "law_archive", "name": "Archive", "rect": Rect2i(5, 21, 22, 14),
				"cuts": [Rect2i(17, 27, 10, 8)],                                     # L shape
				"obstacles": [
					["cabinet", Rect2i(7, 23, 2, 2)], ["cabinet", Rect2i(11, 25, 2, 1)],
					["cabinet", Rect2i(8, 29, 1, 3)], ["cabinet", Rect2i(13, 31, 3, 1)],
					["cabinet", Rect2i(20, 23, 3, 1)], ["cabinet", Rect2i(23, 25, 1, 2)],
					["cabinet", Rect2i(12, 28, 2, 1)],
				],
				"loot": Vector2i(6, 33),
				"mobs": [["appeal_ghost", Vector2i(8, 26)], ["appeal_ghost", Vector2i(19, 25)], ["paper_hole", Vector2i(12, 32)],
					["appeal_ghost", Vector2i(15, 24)], ["paper_hole", Vector2i(11, 30)]]},
			{"id": "law_moot", "name": "Moot Court", "rect": Rect2i(30, 21, 22, 14),
				"cuts": [Rect2i(30, 21, 4, 3), Rect2i(48, 21, 4, 3), Rect2i(30, 32, 4, 3), Rect2i(48, 32, 4, 3)],
				"obstacles": [
					["desk", Rect2i(40, 27, 2, 2)],                                   # centre lectern
					["column", Rect2i(36, 24, 1, 1)], ["column", Rect2i(45, 24, 1, 1)],
					["column", Rect2i(34, 28, 1, 1)], ["column", Rect2i(47, 28, 1, 1)],
					["column", Rect2i(36, 32, 1, 1)], ["column", Rect2i(45, 32, 1, 1)],
				],
				"loot": Vector2i(41, 33),
				"mobs": [["goblin_judges", Vector2i(35, 30)], ["floating_gavel", Vector2i(41, 31)],
					["paper_hole", Vector2i(46, 26)], ["appeal_ghost", Vector2i(48, 31)], ["goblin_judges", Vector2i(40, 24)]]},
		],
		"corridors": [Rect2i(2, 16, 52, 4), Rect2i(14, 15, 4, 1), Rect2i(39, 15, 4, 1),
			Rect2i(14, 20, 4, 1), Rect2i(39, 20, 4, 1)],
		"stairs": [
			{"rect": Rect2i(2, 16, 2, 4), "dir": "down", "to": 0, "arrive": Vector2i(43, 26)},
			{"rect": Rect2i(52, 16, 2, 4), "dir": "up", "to": 2, "arrive": Vector2i(50, 18)},
		],
		"npcs": [["headset_chick", Vector2i(50, 16)]],   # end of the corridor, by the stairs up
	},
	{
		"name": "History",
		"size": Vector2i(56, 36),
		"rooms": [
			{"id": "hist_museum", "name": "Museum Hall", "rect": Rect2i(5, 1, 22, 14),
				"cuts": [],
				"obstacles": [
					["column", Rect2i(8, 4, 1, 1)], ["column", Rect2i(13, 4, 1, 1)], ["column", Rect2i(18, 4, 1, 1)], ["column", Rect2i(23, 4, 1, 1)],
					["column", Rect2i(8, 8, 1, 1)], ["column", Rect2i(13, 8, 1, 1)], ["column", Rect2i(18, 8, 1, 1)], ["column", Rect2i(23, 8, 1, 1)],
					["column", Rect2i(13, 12, 1, 1)], ["column", Rect2i(18, 12, 1, 1)], ["column", Rect2i(23, 12, 1, 1)],
				],
				"loot": Vector2i(24, 2),
				"mobs": [["pencil_knight", Vector2i(10, 6)], ["pencil_knight", Vector2i(21, 10)], ["emperor_bust", Vector2i(16, 3)],
					["pencil_knight", Vector2i(10, 11)], ["pencil_knight", Vector2i(16, 10)]]},
			{"id": "hist_maps", "name": "Map Room", "rect": Rect2i(30, 1, 22, 14),
				"cuts": [Rect2i(30, 1, 7, 4), Rect2i(45, 1, 7, 4), Rect2i(30, 11, 7, 4), Rect2i(45, 11, 7, 4)],   # cross
				"obstacles": [
					["table", Rect2i(39, 6, 4, 4)],                                   # big map table
					["pedestal", Rect2i(32, 7, 1, 1)], ["pedestal", Rect2i(49, 7, 1, 1)],
				],
				"loot": Vector2i(38, 2),
				"mobs": [["spinning_globe", Vector2i(35, 6)], ["spinning_globe", Vector2i(47, 8)], ["revisionist", Vector2i(41, 3)],
					["spinning_globe", Vector2i(41, 12)], ["spinning_globe", Vector2i(33, 9)]]},
			{"id": "hist_crypt", "name": "Crypt", "rect": Rect2i(5, 21, 22, 14),
				"cuts": [Rect2i(5, 21, 4, 5)],
				"obstacles": [
					["tomb", Rect2i(11, 24, 1, 2)], ["tomb", Rect2i(15, 24, 1, 2)], ["tomb", Rect2i(24, 24, 1, 2)],
					["tomb", Rect2i(11, 31, 1, 2)], ["tomb", Rect2i(15, 31, 1, 2)], ["tomb", Rect2i(19, 31, 1, 2)], ["tomb", Rect2i(23, 31, 1, 2)],
					["pit", Rect2i(7, 28, 3, 2)], ["pit", Rect2i(14, 28, 4, 1)], ["pit", Rect2i(21, 27, 2, 3)],
				],
				"loot": Vector2i(6, 33),
				"mobs": [["tombstone", Vector2i(13, 26)], ["tombstone", Vector2i(20, 24)], ["foot_monster", Vector2i(13, 33)],
					["foot_monster", Vector2i(24, 29)], ["tombstone", Vector2i(8, 32)]]},
			{"id": "hist_gallery", "name": "Statue Gallery", "rect": Rect2i(30, 21, 22, 14),
				"cuts": [Rect2i(36, 21, 10, 9)],                                     # U shape
				"obstacles": [
					["pedestal", Rect2i(32, 24, 1, 1)], ["pedestal", Rect2i(49, 24, 1, 1)],
					["pedestal", Rect2i(33, 28, 1, 1)], ["pedestal", Rect2i(48, 28, 1, 1)],
					["pedestal", Rect2i(37, 32, 1, 1)], ["pedestal", Rect2i(41, 31, 1, 1)], ["pedestal", Rect2i(45, 33, 1, 1)],
				],
				"loot": Vector2i(50, 33),
				"mobs": [["emperor_bust", Vector2i(41, 33)], ["pencil_knight", Vector2i(32, 30)],
					["revisionist", Vector2i(50, 30)], ["foot_monster", Vector2i(34, 26)], ["pencil_knight", Vector2i(49, 26)]]},
		],
		"corridors": [Rect2i(4, 16, 50, 4), Rect2i(8, 15, 4, 1), Rect2i(39, 15, 4, 1),
			Rect2i(20, 20, 4, 1), Rect2i(31, 20, 4, 1)],
		"stairs": [{"rect": Rect2i(52, 16, 2, 4), "dir": "down", "to": 1, "arrive": Vector2i(50, 18)}],
		"npcs": [["bidello", Vector2i(28, 18), 6, 48]],   # sweeps the corridor back and forth (tiles x 6..48)
	},
	{
		"name": "Fuori dall'Università",                   # outside, reached through the front door once the golem is dead
		"size": Vector2i(40, 20),
		"rooms": [
			{"id": "outside", "name": "Fuori dall'Università", "rect": Rect2i(5, 7, 30, 11),
				"cuts": [],
				"obstacles": [
					["lamp", Rect2i(13, 8, 1, 1)], ["lamp", Rect2i(26, 8, 1, 1)],
					["bench", Rect2i(8, 13, 4, 1)],
				]},
		],
		"corridors": [Rect2i(18, 0, 4, 2), Rect2i(15, 2, 10, 5)],       # door, then landing (y 2..3) and steps (y 4..6)
		"stairs": [{"rect": Rect2i(18, 0, 4, 1), "dir": "in", "to": 0, "arrive": Vector2i(28, 28)}],
		"doors": [{"rect": Rect2i(18, 1, 4, 1), "swing": 1.0}],         # the same front door from outside, open
		"steps": [Rect2i(15, 4, 10, 3)],
		"windows": [Rect2i(6, 7, 3, 0), Rect2i(10, 7, 3, 0), Rect2i(27, 7, 3, 0), Rect2i(31, 7, 3, 0)],   # university front
		"gates": [Rect2i(35, 13, 0, 3)],                                # east wall, tiles y 13..15
		"street": Rect2i(37, -14, 3, 48),                               # the road past the gate
		"sign": ["UNIVERSITÀ", Vector2i(20, -1)],
		"npcs": [["proud_mom", Vector2i(33, 16)]],                      # by the gate, seen from behind, facing the street
	},
]
