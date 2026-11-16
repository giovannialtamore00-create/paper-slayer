class_name Level2Data
## Level 2: the kindergarten (Act II). Same format as LevelData, read by Dungeon when its `act` is 2.
## Floor 0 = "Dentro" (indoors), 1 = "Il Cortile" (playground), joined by a door (stairs "out" / "in").
## Mobs: the 4 indoor rooms (A7), the 4 playground areas (A8), the Sala Giochi with the Baule Mio-Mio (A9); a
## room without mobs counts as done for gates.
## Extra keys, on top of LevelData's:
## Floor "outdoor": true = hedges instead of walls. Floor "loot": "toys" = loot piles are toy piles.
## Floor "decor": [kind, tile] drawing only (drawing / hooks on a corridor wall, mobile on the floor).
## Room "ground": wash under the room (grass, asphalt, paving). Room "dim": true = grey wash over it (nap room).
## Room "unlock_when_rooms": [room ids]: doorways stay locked until each of those rooms is done.
## Room "roads": road tiles (the Macchinina drives only there), "zebras": crossings on them (drawing only),
## "rug": the road-mat rug under them (drawing only). Room "puddles": slippery tiles (water, juice spills).
## Room "sand": slow tiles. Room "slide": {"from": ladder tile, "to": landing tile}, one way.
## Obstacle kinds (drawn by KinderProps): easel, kid_table, paint, loo, sink, hatch, long_table, cart, cubby, cot,
## toy_shelf, ball_pit, trike, cone, slide, swing, seesaw, tree, mould, lettuce, can, scarecrow, fountain (+ bench).
## NPC spots are the author's: every "npcs" list is left empty.

const FLOORS := [
	{
		"name": "Dentro",
		"size": Vector2i(63, 36),
		"start": Vector2i(11, 27),
		"loot": "toys",
		"rooms": [
			{"id": "aula", "name": "Aula dei Colori", "rect": Rect2i(3, 1, 18, 13),
				"cuts": [],
				"obstacles": [
					["easel", Rect2i(6, 2, 1, 1)], ["easel", Rect2i(9, 2, 1, 1)], ["easel", Rect2i(12, 2, 1, 1)], ["easel", Rect2i(15, 2, 1, 1)],
					["kid_table", Rect2i(5, 6, 3, 2)], ["kid_table", Rect2i(14, 6, 3, 2)], ["kid_table", Rect2i(6, 10, 3, 2)],
					["kid_table", Rect2i(15, 10, 3, 2)],
					["paint", Rect2i(4, 12, 1, 1)], ["paint", Rect2i(19, 8, 1, 1)], ["paint", Rect2i(11, 8, 1, 1)],
				],
				"loot": Vector2i(19, 2),
				"mobs": [["glue_bottle", Vector2i(8, 4)], ["glue_bottle", Vector2i(17, 4)], ["play_dough", Vector2i(10, 9)],
					["play_dough", Vector2i(13, 11)], ["block_tower", Vector2i(12, 5)]],
				"npcs": []},
			{"id": "bagno", "name": "Bagno", "rect": Rect2i(23, 1, 16, 13),
				"cuts": [],
				"obstacles": [
					["loo", Rect2i(25, 2, 1, 1)], ["loo", Rect2i(27, 2, 1, 1)], ["loo", Rect2i(29, 2, 1, 1)], ["loo", Rect2i(31, 2, 1, 1)],
					["sink", Rect2i(34, 1, 4, 1)],
					["bench", Rect2i(24, 12, 3, 1)],
				],
				"puddles": [Rect2i(26, 5, 4, 3), Rect2i(33, 6, 4, 3), Rect2i(25, 9, 3, 2), Rect2i(31, 10, 2, 2)],
				"loot": Vector2i(37, 12),
				"mobs": [["rubber_duck", Vector2i(27, 6)], ["rubber_duck", Vector2i(35, 7)], ["rubber_duck", Vector2i(26, 9)],   # on puddles
					["bubble_bottle", Vector2i(30, 3)], ["bubble_bottle", Vector2i(37, 5)]],
				"npcs": []},
			{"id": "mensa", "name": "Mensa", "rect": Rect2i(41, 1, 19, 13),
				"cuts": [],
				"obstacles": [
					["hatch", Rect2i(46, 1, 8, 1)],                                   # serving hatch
					["long_table", Rect2i(43, 4, 6, 2)], ["long_table", Rect2i(52, 4, 6, 2)],
					["long_table", Rect2i(43, 9, 6, 2)], ["long_table", Rect2i(52, 9, 6, 2)],
					["cart", Rect2i(42, 1, 1, 2)],                                    # tray trolley
				],
				"puddles": [Rect2i(49, 6, 3, 2), Rect2i(56, 7, 2, 2), Rect2i(44, 12, 3, 1)],   # juice spills
				"loot": Vector2i(58, 2),
				"mobs": [["block_tower", Vector2i(50, 3)], ["block_tower", Vector2i(45, 7)], ["play_dough", Vector2i(54, 7)],
					["rubber_duck", Vector2i(50, 6)], ["glue_bottle", Vector2i(58, 11)]],   # the duck sits on a juice spill
				"npcs": []},
			{"id": "ingresso", "name": "Ingresso", "rect": Rect2i(3, 20, 16, 13),      # empty and safe; the party is here (A11)
				"cuts": [],
				"obstacles": [
					["cubby", Rect2i(4, 20, 4, 1)], ["cubby", Rect2i(14, 20, 4, 1)],
					["bench", Rect2i(4, 31, 3, 1)], ["bench", Rect2i(15, 31, 3, 1)],
				],
				"npcs": []},
			{"id": "nanna", "name": "Stanza della Nanna", "rect": Rect2i(21, 20, 18, 13),
				"cuts": [],
				"dim": true,
				"obstacles": [
					["cot", Rect2i(23, 22, 1, 2)], ["cot", Rect2i(26, 22, 1, 2)], ["cot", Rect2i(33, 22, 1, 2)], ["cot", Rect2i(36, 22, 1, 2)],
					["cot", Rect2i(23, 26, 1, 2)], ["cot", Rect2i(26, 26, 1, 2)], ["cot", Rect2i(29, 26, 1, 2)],
					["cot", Rect2i(33, 26, 1, 2)], ["cot", Rect2i(36, 26, 1, 2)],
					["cot", Rect2i(23, 30, 1, 2)], ["cot", Rect2i(26, 30, 1, 2)], ["cot", Rect2i(29, 30, 1, 2)], ["cot", Rect2i(33, 30, 1, 2)],
				],
				"loot": Vector2i(37, 31),
				"mobs": [["torn_teddy", Vector2i(24, 25)], ["torn_teddy", Vector2i(31, 24)], ["torn_teddy", Vector2i(35, 28)],
					["bubble_bottle", Vector2i(31, 29)], ["bubble_bottle", Vector2i(22, 28)]],
				"npcs": []},
			{"id": "sala_giochi", "name": "Sala Giochi", "rect": Rect2i(41, 20, 19, 13),
				"cuts": [],
				"obstacles": [
					["toy_shelf", Rect2i(42, 20, 3, 1)], ["toy_shelf", Rect2i(51, 20, 3, 1)],
					["ball_pit", Rect2i(55, 22, 4, 4)],
					["kid_table", Rect2i(56, 28, 2, 2)],
				],
				"rug": Rect2i(43, 23, 10, 8),
				"roads": [Rect2i(44, 24, 8, 1), Rect2i(44, 29, 8, 1), Rect2i(44, 24, 1, 6), Rect2i(51, 24, 1, 6)],
				"loot": Vector2i(42, 31),
				"mobs": [["toy_chest", Vector2i(48, 27)], ["wind_up_car", Vector2i(46, 24)], ["wind_up_car", Vector2i(50, 29)],   # cars on the road mat
					["block_tower", Vector2i(54, 30)], ["torn_teddy", Vector2i(53, 21)]],
				"unlock_when_rooms": ["aula", "bagno", "mensa", "nanna"],            # opens when the 4 other rooms are done
				"npcs": []},
		],
		"corridors": [Rect2i(2, 15, 59, 4),
			Rect2i(10, 14, 3, 1), Rect2i(29, 14, 3, 1), Rect2i(49, 14, 3, 1),          # doorways up
			Rect2i(9, 19, 3, 1), Rect2i(28, 19, 3, 1), Rect2i(46, 19, 3, 1),           # doorways down
			Rect2i(9, 33, 4, 1),                                                    # front door (shut)
			Rect2i(54, 33, 4, 2)],                                                  # playground door + threshold
		"stairs": [{"rect": Rect2i(54, 34, 4, 1), "dir": "out", "to": 1, "arrive": Vector2i(42, 3)}],
		"doors": [{"rect": Rect2i(54, 33, 4, 1), "needs": "sala_giochi", "swing": -1.0},   # to the playground
			{"rect": Rect2i(9, 33, 4, 1), "needs": "nobody_leaves", "swing": -1.0,          # front door: never opens
				"line": "Sei ancora troppo piccola."}],                                   # author's line (2026-11-15)
		"decor": [
			["drawing", Vector2i(5, 15)], ["drawing", Vector2i(16, 15)], ["drawing", Vector2i(23, 15)],
			["drawing", Vector2i(36, 15)], ["drawing", Vector2i(43, 15)], ["drawing", Vector2i(56, 15)],
			["hooks", Vector2i(3, 19)], ["hooks", Vector2i(15, 19)], ["hooks", Vector2i(21, 19)],
			["hooks", Vector2i(34, 19)], ["hooks", Vector2i(40, 19)], ["hooks", Vector2i(52, 19)],
			["mobile", Vector2i(30, 24)],
		],
		"npcs": [],
	},
	{
		"name": "Il Cortile",
		"size": Vector2i(86, 52),
		"outdoor": true,
		"loot": "toys",
		"rooms": [
			{"id": "pista", "name": "Pista dei Tricicli", "rect": Rect2i(2, 3, 37, 20),
				"cuts": [],
				"ground": "asphalt",
				"obstacles": [
					["trike", Rect2i(9, 11, 1, 1)], ["trike", Rect2i(14, 13, 1, 1)], ["trike", Rect2i(27, 10, 1, 1)],
					["trike", Rect2i(36, 4, 1, 1)], ["trike", Rect2i(37, 4, 1, 1)],
					["cone", Rect2i(23, 12, 1, 1)], ["cone", Rect2i(24, 14, 1, 1)], ["cone", Rect2i(29, 14, 1, 1)], ["cone", Rect2i(11, 15, 1, 1)],
					["bench", Rect2i(24, 21, 4, 1)],
				],
				"roads": [Rect2i(5, 6, 30, 2), Rect2i(5, 17, 30, 2), Rect2i(5, 6, 2, 13), Rect2i(33, 6, 2, 13), Rect2i(19, 6, 2, 13)],
				"zebras": [Rect2i(12, 6, 2, 2), Rect2i(26, 17, 2, 2), Rect2i(5, 12, 2, 2), Rect2i(33, 11, 2, 2)],
				"loot": Vector2i(3, 4),
				"mobs": [["wind_up_car", Vector2i(10, 6)], ["wind_up_car", Vector2i(28, 17)], ["wind_up_car", Vector2i(20, 12)],   # on roads
					["block_tower", Vector2i(12, 11)], ["torn_teddy", Vector2i(28, 13)]],
				"npcs": []},
			{"id": "prato", "name": "Prato dei Giochi", "rect": Rect2i(47, 3, 37, 20),
				"cuts": [],
				"ground": "grass",
				"obstacles": [
					["slide", Rect2i(56, 7, 6, 2)],
					["swing", Rect2i(68, 6, 5, 2)],
					["seesaw", Rect2i(52, 16, 4, 1)],
					["tree", Rect2i(76, 13, 3, 3)], ["tree", Rect2i(49, 4, 2, 2)],
					["bench", Rect2i(70, 21, 3, 1)],
				],
				"slide": {"from": Vector2i(55, 8), "to": Vector2i(62, 8)},
				"loot": Vector2i(82, 4),
				"mobs": [["worms", Vector2i(60, 13)], ["worms", Vector2i(72, 17)], ["dandelion", Vector2i(66, 11)],
					["dandelion", Vector2i(80, 9)], ["big_worm", Vector2i(64, 18)]],
				"npcs": []},
			{"id": "piazzetta", "name": "Piazzetta", "rect": Rect2i(36, 24, 14, 6),   # safe: the playroom door's path ends here
				"cuts": [],
				"ground": "paving",
				"obstacles": [
					["fountain", Rect2i(42, 26, 2, 2)],
					["bench", Rect2i(37, 24, 3, 1)], ["bench", Rect2i(46, 24, 3, 1)],
				],
				"npcs": []},
			{"id": "sabbiera", "name": "Sabbiera", "rect": Rect2i(2, 31, 40, 19),
				"cuts": [],
				"ground": "grass",
				"obstacles": [
					["mould", Rect2i(12, 38, 1, 1)], ["mould", Rect2i(20, 42, 1, 1)], ["mould", Rect2i(27, 37, 1, 1)],
					["tree", Rect2i(34, 33, 3, 3)],
					["bench", Rect2i(4, 48, 4, 1)],
				],
				"sand": [Rect2i(8, 35, 24, 11)],
				"loot": Vector2i(36, 48),
				"mobs": [["sand_bucket", Vector2i(14, 40)], ["sand_bucket", Vector2i(22, 38)], ["sand_bucket", Vector2i(26, 43)],   # on the sand
					["worms", Vector2i(36, 40)], ["dandelion", Vector2i(5, 36)]],
				"npcs": []},
			{"id": "orto", "name": "Orto", "rect": Rect2i(44, 31, 40, 19),
				"cuts": [],
				"ground": "grass",
				"obstacles": [
					["lettuce", Rect2i(52, 35, 10, 1)], ["lettuce", Rect2i(52, 38, 10, 1)], ["lettuce", Rect2i(52, 41, 10, 1)],
					["lettuce", Rect2i(66, 35, 10, 1)], ["lettuce", Rect2i(66, 38, 10, 1)], ["lettuce", Rect2i(66, 41, 10, 1)],
					["scarecrow", Rect2i(64, 36, 1, 1)],
					["can", Rect2i(63, 44, 1, 1)],
					["bench", Rect2i(77, 48, 4, 1)],
				],
				"loot": Vector2i(82, 33),
				"mobs": [["snail", Vector2i(50, 37)], ["snail", Vector2i(64, 40)], ["snail", Vector2i(78, 37)],
					["big_worm", Vector2i(60, 46)], ["worms", Vector2i(72, 45)]],
				"npcs": []},
		],
		"corridors": [Rect2i(41, 0, 4, 24),                                          # playroom door, then the path down
			Rect2i(2, 24, 34, 6), Rect2i(50, 24, 34, 6),                              # paths left and right of the square
			Rect2i(18, 23, 3, 1), Rect2i(64, 23, 3, 1), Rect2i(18, 30, 3, 1), Rect2i(64, 30, 3, 1),   # gaps in the hedges
			Rect2i(39, 10, 2, 3), Rect2i(45, 10, 2, 3)],
		"stairs": [{"rect": Rect2i(41, 0, 4, 1), "dir": "in", "to": 0, "arrive": Vector2i(55, 31)}],
		"doors": [{"rect": Rect2i(41, 1, 4, 1), "swing": 1.0}],                      # the playroom door from outside, open
		"npcs": [],
	},
]
