class_name Level3Data
## Level 3: Act III stub (PAPER_SLAYER_ACT2.md section 6). One empty placeholder classroom: no mobs, no exit.
## Same format as LevelData, read by Dungeon when its `act` is 3. Nothing else of Act III is designed yet.

const FLOORS := [
	{
		"name": "La Scuola Elementare",
		"size": Vector2i(20, 14),
		"start": Vector2i(10, 10),
		"rooms": [
			{"id": "classe", "name": "Classe", "rect": Rect2i(2, 2, 16, 10),
				"cuts": [],
				"obstacles": [
					["desk", Rect2i(8, 3, 4, 1)],                                       # teacher's desk
					["desk", Rect2i(4, 6, 2, 1)], ["desk", Rect2i(9, 6, 2, 1)], ["desk", Rect2i(14, 6, 2, 1)],
					["desk", Rect2i(4, 8, 2, 1)], ["desk", Rect2i(9, 8, 2, 1)], ["desk", Rect2i(14, 8, 2, 1)],
				],
				"npcs": []},
		],
		"corridors": [],
		"stairs": [],
		"npcs": [],
	},
]
