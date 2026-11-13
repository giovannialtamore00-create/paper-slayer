class_name Level2Data
## Level 2: the kindergarten (Act II). Same format as LevelData, read by Dungeon when its `act` is 2.
## A2 shell: one placeholder room (the Ingresso: empty and safe). The real layout is milestone A5
## (PAPER_SLAYER_ACT2.md section 3).

const FLOORS := [
	{
		"name": "L'Asilo",
		"size": Vector2i(30, 20),
		"start": Vector2i(15, 12),
		"rooms": [
			{"id": "ingresso", "name": "Ingresso", "rect": Rect2i(5, 4, 20, 12),
				"cuts": [],
				"obstacles": [
					["table", Rect2i(8, 6, 3, 2)], ["bench", Rect2i(19, 6, 3, 1)],     # placeholder low furniture
				]},
		],
		"corridors": [],
		"stairs": [],
		"npcs": [],                              # NPC spots are the author's: left empty
	},
]
