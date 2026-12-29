# PAPER SLASHERS (renamed from Paper Slayer; file names keep PAPER_SLAYER_)

2-player asymmetric co-op on paper: A = hack and slash fighter, B = roguelike card player. Godot 4.6.3, GDScript.

## Docs (read only what the task needs)
- `PAPER_SLAYER_DESIGN.md`: what the author decided. Read before any gameplay work.
- `PAPER_SLAYER_CARDS.md`: card ideas decided by the author. Read before adding or changing cards.
- `PAPER_SLAYER_ARCHITECTURE.md`: stack, build order, art pipeline.
- `PAPER_SLAYER_CREATURES.md`: new mob ideas (sketch only, no floor yet). Read before building or sketching new mobs.
- `PAPER_SLAYER_OPEN_QUESTIONS.md`: undecided points; do not build on ⚠ items.
- `PAPER_SLAYER_PLAYTEST.md`: gamer/critic playtest notes from the UI pass (issues not fixed yet). Read before UI or balance work.
- `PAPER_SLAYER_ACT2.md`: Act II plan (exit door, act break, kindergarten level, mobs, forget-your-cards, Mio-Mio, 13 cards, birthday party ending, Act III stub, milestones A0-A12). Read before any Act II work.
- `PAPER_SLAYER_BALANCE.md`: author's balance rules (damage categories, limited buffs, one mana pool, 12-card deck)
  and milestones B1-B4. Read before any balance, mana, card-cost or deck work.

## Commands
- Godot: `C:/Users/giova/Downloads/Godot_v4.6.3-stable_win64.exe/Godot_v4.6.3-stable_win64_console.exe` (= `$G`)
- Tests (headless, fast, no sound): `$G --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd`
- Same tests, faster (about 1 min, parts side by side): `bash tests/run_parallel.sh`; only some: `-s res://tests/run_part.gd -- --only=_test_a,_test_b`
- First run in a new folder/worktree: `$G --headless --path . --editor --quit` (builds the class cache)
- Screenshot: `$G --path . --windowed --resolution 1280x720 res://scenes/level_1.tscn -- --shot=<abs path>.png` (level debug: `--floor=N --zoom=0.45`; without the scene path it opens the menu and never quits)
- Web build: `$G --headless --path . --export-release "Web" build/web/index.html`, then serve `build/web` (card branch: port 5321, level-1 branch: 5323, online branch: 5325)

## Rules
- New branch folders (git worktrees) go in `C:/Users/giova/Papers Slayers-branches/`, never on the Desktop. Only the main
  `Papers Slayers` folder stays on the Desktop.
- Sound muted by default, volume 30% (`scripts/core/game.gd`). Never unmute in tests.
- Two branches in parallel: `card-system` (Player B: deck, hand, mana, cards) and the fighter branch (Player A, enemies).
  Shared contract: `Fighter` public API in `scripts/fighter/fighter.gd` and `Game` mana API. Change them only on purpose and say so.
  Enemies join group `"enemies"` and have `take_damage(amount)` (Palla ombra hits them). Fighter gives cards with `deck.add_card(id)`.
- Balance numbers are `PLACEHOLDER_*` constants.
- In `tests/run_tests.gd` never type a variable as a card class (`Deck`, `CardHandUI`): the test script compiles before
  the `Game` autoload exists and every card test breaks. Leave those untyped.
- Show cards to the author always in the game's card format ("frame A": riveted plate, cost coin, ribbon name, text box),
  never as a plain list or loose images: page `sketches/cards.html` (copy of `card-template.html` from branch
  `card-ui-new-cards`, served by launch.json `sketches`, port 5317). New card = add to CARDS + a 100x100 icon in ICONS
  there (no eyes, chunky stickman). Before drawing, check existing art in all worktrees (`assets/cards/*.png`).

## Status
- Base setup done: project, 2-player input map (`scripts/core/input_setup.gd`), paper test arena, fighter stub with stat API, shared mana (10), tests, web export.
- M1 card system done (`scripts/cards/`): deck of 16 (2x 8 test cards), 4 drawn at start, +1 after each play, shared mana 10
  (+1 every 2 s), mana checked at activation (fails -> card stays in hand). Cards: Heal, Rage, Shield, Greed, Gummy Sword,
  Fast Boost, Palla ombra (Triangle/K, 10 s), Anatrasportele (drag/aim to teleport). Debug F1/F2/F3 stand in for the fighter.
  50 headless tests pass.
- There is no fighter branch yet; the fighter and enemies are built on branch `level-1` (folder `Papers Slayers-level-1`).
- Level 1 plan (author OK): M2 dungeon layout, M3 fighter snip + dash, M4 Law mobs + door locks + auditorium unlock (PAUSE),
  M5 History mobs (PAUSE). No loot or cuttable paper yet. Boss: not designed, auditorium stays empty.
- M2 dungeon layout done (`scripts/level/`, main scene `scenes/level_1.tscn`; old `main.tscn` = card test arena).
  Floors in `level_data.gd` (tiles of 48 px): Ground = hall + Great Auditorium + stairs up; Law = Courtroom, Law Library,
  Archive (L), Moot Court (octagon); History = Museum Hall, Map Room (cross), Crypt, Statue Gallery (U). Corridor spine,
  stairs at the ends. Camera follows the fighter (zoom 0.78), centred in the screen space above the card hand. Ballpoint pen look, mostly blank paper, paper continues past the map edges. Fighter speed 338. Card aim converts
  screen to map. 119 tests pass (real walk through all 9 rooms and stairs).
- Known: Anatrasportele can teleport the fighter into a wall or obstacle (stuck).
- M3 snip + dash done (`scripts/fighter/fighter.gd`, trails in `cut_trail.gd`): Square/J = combo snip, snip, spin cut
  (snip hits a cone in front, spin all around, hits group "enemies" for `attack_damage`; press mid-swing is buffered,
  combo resets after a short window). Cross/Space = dash (stick or facing direction, fixed distance, stops at walls,
  cooldown, cancels an attack). Fighter API only gained things: `attack()`, `dash()`, `is_attacking()`, `is_dashing()`,
  `combo_step`, signals `snipped`, `dashed`. 3 paper training dummies in the ground hall (`training_dummy.gd`, not solid,
  show damage taken). Values are `PLACEHOLDER_*`. 141 tests pass.
- M4 Law mobs + door locks + auditorium unlock done. Mob art = the author's sketches baked into frames
  (`bash tools/bake_mobs.sh`, then `$G --headless --path . -s res://tools/crop_frames.gd` and `--import`; output
  `assets/mobs/`): each sketch is one 4 s attack loop, attacks fire at the sketch's timing. `scripts/mobs/`: Goblin Judges
  (OBJECTION! word shot, pushes back), Floating Gavel (hovers over, slams: ring damage, dash dodges it), Paper Hole (hidden
  under the sheet = can't be cut, opens and pulls, middle hurts), Appeal Ghost (3 papers, comes back once at half health).
  Bubbles 2 s, English for now. Rooms (`"mobs"` in `level_data.gd`): walking in locks the doorways (paper barrier,
  `door_barrier.gd`) until all its mobs die. Auditorium locked until every Law room is cleared (`"unlock_when_cleared"`).
  Fighter death: back at the floor's arrival point with full health after 1.2 s; the room resets, cleared rooms stay.
  Fighter API only gained things: `knockback()`, `push()`, `revive()`. 223 tests pass.
- M5 History mobs done (same bake: `bash tools/bake_mobs.sh history` bakes only these; crop skips mobs that have
  meta.json). Pencil Knight (charges in a line, hit = damage + push, harmless graphite line), Foot Monster (3 hops, leaps:
  can't be hit, shadow follows then locks, stomp ring; dash dodges), Spinning Globe (wobbles closer, 3 continent chunks),
  Tombstone (tanky, slam -> 4 skeleton hands in a line, each hurts once), Revisionist (harmless, erases the nearest room
  obstacle, never walls or pits: `FloorView.erase_obstacle()`; it comes back when the floor rebuilds), Emperor Bust (very
  tanky, summons 2 mini-busts, max 4, one hit kills one, they vanish with it; `mini_bust.gd`, not in the room's mob list).
  History rooms 3/3/3/4 mobs; auditorium now needs Law AND History cleared. 320 tests pass. Web build: port 5323
  (`level1-web` in main's launch.json).
- Card UI (branch `card-ui`): chosen frame A + default icons saved in `sketches/card-template.html` (heal 3, rage 5, shield 3, greed 3, sword 1, boots 3, palla 1, anatrasp 1); `sketches/cards-ui.html` keeps all variants. In the game: `assets/cards/<id>.png` (art, no text; re-export with `exportCards(url)` in the template page) drawn by `card_hand_ui.gd`, which adds cost number, name and description. 58 headless tests pass. Open: handwriting font file for in-game text (default font now); text is small at 130 px card width.
- Branch `card-ui-new-cards`: 5 new cards (Mudino, Devastazione, Rilassamento, Pioggia graffette, Rotolata) have art + UI only (`CardLibrary.NEW_CARDS`, no effect, not in the deck; F4 or `--showcase` puts them in hand). Card layout: wide short picture, bigger description text (21). Rule: no eyes in icons; concepts use the chunky stickman. Next: build their effects (see `PAPER_SLAYER_CARDS.md` on main); old cards Rage/Greed/Anatrasportele icons still have eyes (author to decide).
- Branch `level-1` now also holds `card-ui` + `card-ui-new-cards` (merged 2026-10-30): one build with fighter, all mobs
  and the new card UI.
- Card plan (author OK): M6 the 5 author's cards, M7 Law cards, M8 hammer + paper balls (PAUSE), M9 followers +
  stress (PAUSE, needs design). Principio and Ingiustizia skipped (⚠ not decided).
- M6 done: Mudino (pet follows, random "mu" lines, max 3, `mudino.gd`), Devastazione (15 s, attack reach x2 =
  pierce; `TimedEffect`), Rilassamento (20 s, +1 mana per second standing still), Pioggia graffette (a clip on every
  enemy on screen, 100 each, `paper_clip_rain.gd`), Rotolata (roll on Circle / L: under tables/desks/benches and
  mobs, hurts each mob once, columns/walls stop it; `Fighter.roll()`, `rotolata.gd`). Low furniture is now physics
  layer 2 (`Fighter.LAYER_LOW`); mobs collide with 1|2. Fighter API only gained: `roll()`, `is_rolling()`,
  `rolled`, `reach_multiplier`. Deck = 13 cards x2. 360 tests pass.
- M7 done: 11 Law cards (`CardLibrary.LAW_CARDS`). Art = the icons already in main's `sketches/cards.html`, exported
  with `exportCards(saveUrl)` (needs a small local POST server writing `assets/cards/<id>.png`). Risarcimento (10 s,
  health lost -> mana), Cavillo (next card 0 mana, `deck.free_cards`), Obiezione (`fighter.block_hits`), Appello
  (picker over `deck.played`, cost 1 + that card), Ordine / Sentenza (target "enemy": drag/aim onto an enemy; Sentenza
  only at <= 30% health, GUILTY stamp, no appeal), Prova schiacciante (`fighter.next_hit_multiplier`), Condono (+2 mana;
  no bad effects exist yet), Panino (replaces Heal in the deck), Campanella / Sciopero (`Mob.freeze()`, `Mob.strike()`,
  also on mini-busts). Fighter API only gained: `damaged`, `hit_blocked`, `block_hits`, `next_hit_multiplier`.
  F5 / `--showcase-law` puts them in hand. Deck = 23 cards x2. 404 tests pass.
- H1 hero art (branch `hero-sprite`, merged into `level-1` after M7): the fighter is now hero V1 Pigtails
  (`sketches/hero-a2-pigtails.svg`). `bash tools/bake_hero.sh`, then `tools/crop_frames.gd` -> `assets/hero/pigtails/`
  idle / walk (walk cycle added at bake, the sketch has none) / attack (arm thrust + SNIP, played over one swing).
  Mirrored when facing left, tumbles in a roll, turns once on the spin cut. Size `PLACEHOLDER_HERO_SCALE`. Obiezione
  ring and Prova schiacciante spark are drawn over her. Collision and Fighter API unchanged. 413 tests pass.
  The bake hides her paper-doll cut-out and drop shadow (like mobs/NPCs); the sketch file still has them.
- M8 done (branch `m8-hammer`): attack slots + ability buttons per DESIGN. `Fighter.weapons` = 3 slots on Square/J,
  Triangle/K, Circle/L (slot 1 scissors; weapon cards fill the next free one), `ability_buttons` = L2/U, R2/I, L1/O,
  R1/P in play order (Palla ombra and Rotolata moved there), `passives` (1 slot). Full slot -> card refused, stays in
  hand. Cards (`CardLibrary.HAMMER_CARDS`, art exported from `sketches/cards.html`): Martellone (`hammer.gd`: wind-up,
  heavy slam, dash cancels), Lancio del martello (`thrown_hammer.gd`: hits the path, stops at walls, lies until walked
  over; lost with the floor -> back in hand), Richiamo (passive: flies back, hits again), Terremoto (`quake_ring.gd`:
  ring damage + shove on every slam/landing, needs Martellone), Palline di carta (`paper_ball_gun.gd`: hold to charge,
  straight shot). Fighter API only gained: `weapons`, `ability_buttons`, `passives`, `passive_slots`, `move_factor`,
  `equip_weapon()`, `weapon_action()`, `ability_action()`, `add_passive()`. F6 / `--showcase-hammer`. Deck 28 x2.
  459 tests pass. Web: launch.json `m8-web`, port 5326.
- M10 done (branch `m8-hammer`): burning and frozen cards. Fire hit -> every card in hand burns
  (`Deck.PLACEHOLDER_BURN_TIME` 5 s, timer not refreshed, later draws safe; not played in time -> lost, `deck.burned`).
  Ice hit -> one random unfrozen card frozen on its own timer (`PLACEHOLDER_FREEZE_TIME` 8 s), refused while frozen
  (`PlayResult.FROZEN`). Blocked hits (Obiezione) do nothing. State in `deck.hand_state` (parallel to `hand`; reset
  it after `hand.assign`). Placeholder mobs (pen blobs, `placeholder_mob.gd`): Ember Imp (fireball), Frost Imp (ice
  shard), not in any room: F7 / F8 spawn them, `--showcase-elements` for a screenshot. Fighter API only gained:
  `element_hit`, `take_element_hit()`. 481 tests pass.
  Open: does fire melt frozen cards (now independent)? Should a burned card be replaced by a draw (now no)?
- M11 done (branch `m8-hammer`): combat tuning. Scissor combo: `PLACEHOLDER_COMBO_COOLDOWN` 0.6 s after it ends
  (spin cut done or window missed, presses ignored); the spin cut costs 1 mana (`PLACEHOLDER_COMBO_MANA`), with 0 mana
  the combo just ends; Devastazione makes it free (`Fighter.free_combos`). `Game.MAX_MANA` = 20 (shared API changed on
  purpose), regen still +1 / 2 s; mana drawn as one line, no number (`Game.regen_progress()` makes it creep up).
  Mob HP x2 (mini-busts still one hit). Every Law / History room now has 5 mobs (40 total). Fighter API only gained:
  `free_combos`, `combo_cooldown_left()`. 489 tests pass.
- NPC Headset Chick (`scripts/npc/headset_chick.gd`, sketch 11, `bash tools/bake_mobs.sh npc`): Law floor, end of the
  corridor by the stairs up (`"npcs"` in `level_data.gd`). Solid, not an enemy, idle loop only. Fighter close + E / pad
  Select (`fighter_interact`) -> bubble "ascolto la musica". Bobs straight up and down once per second (game-side; the bake freezes the sketch's sway, squash and nod; shadow stays). 502 tests pass. Not committed.
- Card drawing (author's rule): playing a card draws nothing; B buys a card with Y / Up arrow / click the deck pile
  (bottom right) for 10% of `Game.MAX_MANA` (`Deck.draw_cost()`, `PLACEHOLDER_DRAW_COST_FRACTION`, now 2). Hand max 5
  (`Deck.MAX_HAND`; Greed and Appello stop there too). Start hand still 4. 512 tests pass. Not committed.
- NPC Proud Mom ("proud" is only a name, not her behaviour; `scripts/npc/proud_mom.gd`, sketch 19, npc bake):
  seen from behind and a little to the side, face never visible; idle loop: slow breath, sigh, head lean, hair strand
  and handbag sway. History floor, Statue Gallery, bottom-right corner (tile 50,33), facing a window drawn on the east
  wall (floor `"windows"` in `level_data.gd`, `FloorView._draw_window()`). Solid. Interact -> "Mia figlia non c'è più.",
  again -> "A me non è mai importato dei voti.", again -> "Volevo solo che fosse felice.", again -> closes (same
  rules as the Bidello). `--floor=2 --showcase-mom` for a screenshot. 544 tests pass. Committed as `N2` on `m8-hammer`
  (2026-10-31, not merged into main).
- NPC Bidello (`scripts/npc/bidello.gd`, sketch 16 A, baked with the npc bake): History floor corridor, walks
  tiles x 6..48 and back sweeping (solid like the chick: all NPCs solid for now; waits if the fighter is in his way;
  mirrored going left). Interact -> "ho lasciato la scuola in seconda media,", interact again -> "ma sono sempre stato
  una persona molto curiosa.", again -> closes (each line 5 s if untouched; stands still while talking;
  `SpeechBubble.say()` gained an optional time and multi-line text). `--floor=2 --showcase-bidello` for a screenshot. 530 tests pass.
  Not committed.
- Boss plan (author OK, branch `boss-golem`, folder `Papers Slayers-boss`): Book Golem in the Great Auditorium.
  Spells: Fireball fan (fire: burns B's hand), Page Storm ring (dash through), Lightning Runes (floor marks, then
  strike). Clones (one hit pops them, weaker fireballs), teleports to a clone; phase 2 under 50%. Passives:
  physical damage x0.5, fire x2, card stuns don't affect him, top health bar. Fire source (default, author didn't
  answer): snipping his fireball sends it back as fire damage. B1 art (PAUSE), B2 boss core, B3 clones + phase 2.
- B1 done: sketch `sketches/11-book-golem.svg`, `bash tools/bake_boss.sh` + crop -> `assets/mobs/book_golem/`
  idle (18, loops) / cast (13) / teleport (12, play backwards to reappear). Review sheet
  `sketches/11-book-golem-frames.png`. Art OK'd by the author.
- B2 done: `scripts/mobs/book_golem.gd` (auditorium "mobs", tile 28,12; is_boss). Hovers beside the fighter
  (left/right, drifts up/down), a spell every 1.8 s in turn: Fireball fan (`golem_fireball.gd`: in group
  "enemies", any hit sends it back = fire damage), Page Storm (`page_storm.gd`, dash/roll = safe), Lightning
  Runes (`lightning_rune.gd`, 1 s warning). Physical x0.5, fire x2 (`take_fire_damage`), immune to Ordine /
  Campanella / Sciopero / Sentenza (`Mob.is_boss`). Top health bar `boss_bar.gd`. Dies: collapses into pages,
  auditorium opens. Debug F9 / `--boss`: jump into the fight. 506 test checks pass.
- B3 done: spell turn is Fireball, Clones, Page Storm, Teleport, Runes (Clones skipped at max, Teleport with
  none). `golem_clone.gd`: pale copy, one hit pops it (a sent-back fireball too), one slower fireball every 3 s,
  all pop when he dies. Teleport: vanishes 0.5 s (can't be hit), swaps places with a clone, comes back 0.5 s;
  also when the fighter stays within 120 px for 0.8 s. Phase 2 at half health: "LATE FEES!", up to 3 clones
  (topped up at once), spells every 1.2 s, 5 fireballs, 5 runes. Web: launch.json
  `boss-web`, port 5327 (F9 = jump to the boss).
- Page Storm reworked (author's ask): his body comes apart (teleport frames), the pages fly out as the ring and
  come back like a boomerang, then he rebuilds; hurts once out + once back, dash/roll safe, he can't be hit
  meanwhile (states storm_out / storm / storm_in). Sheet `sketches/11-book-golem-storm.png`. 526 test checks pass.
  Author balance: boss health 60, Pioggia graffette 50 per clip (25 on him, halved). A reflect needs a snip at
  the right moment.
- O1-O4 online play (branch `online`, folder `Papers Slayers-online`): game starts on a menu (`scenes/menu.tscn`):
  play here, host a room as Fighter or Card player (4-letter code), or join by code. Rooms = own Cloudflare
  server (signaling only, see P4; `scripts/net/net_link.gd`), then WebRTC data channel peer to peer; browser build only
  (desktop needs the webrtc-native plugin). `Net` autoload = lockstep: each game sends only its player's input
  (fighter stick/buttons via `FighterInput`, card plays as commands) 4 ticks ahead; a tick runs when both inputs
  are in, else "Waiting for partner…". Same seed (`Net.next_seed()`) = same deck/Mudino. State hash every 30
  ticks; repair if they differ (P4). Partner gone: see O5. Debug keys F1-F5 work
  online (sent as commands), R restart is off online. Rules: never call `Input` for fighter controls (use
  `FighterInput`); card plays go through `CardHandUI.try_play`; tests reach autoloads by node (`net`).
  Two-player browser test: serve `build/web` with `tools/duo.html` copied in (launch.json `online-web`, port 5325),
  open `duo.html?code=ABCD&role=fighter`; hooks `psState`, `psPress`, `psRelease`, `psCard`. 438 tests pass.
  Not published yet.
- O5 rejoin + host migration (branch `online`): room code shown big at the top while online. Partner gone (crash,
  lag 8 s, closed, Back to menu) -> game pauses, "Partner disconnected / Waiting for them to rejoin with code X" +
  Back to menu. The player still in takes the room code back (`NetLink.open`; host migration when the host crashed);
  if the code is taken (partner alive after a lag) it joins them instead; retry every 2 s, gives up after
  `PLACEHOLDER_MAX_TRIES`. Rejoin = same code from the menu (or automatic after a lag). Host sends "R" with
  `main.progress()` (floor, cleared rooms, fighter stats/gear/abilities, Mudino count, deck/hand/played, mana); both
  games reload the level from it at tick 0 with a new seed: the room being fought resets, timed card effects end.
  Rejoiner gets the role the other player doesn't have. Tests swap `Net.link_factory` for fake links. Real test:
  headless Edge, host page killed mid-game, fresh page joined by code, same state hash after. 455 tests pass.
- Online fix (2026-11-20, commit d9792a2): a partner still loading the level is not "gone" (`Net.PLACEHOLDER_LOAD_WAIT`
  60 s while tick is 0; 8 s rule after), and the disconnect text shows why ("no data for 9 s", "connection: …").
  1434 checks pass. Not tested with two real devices.
- O6 start lobby done (merged into main 2026-11-20 from branch `o6-lobby`): once the guest connects, the host sends "L"
  (guest's role) and both menus show the lobby (room code, "Partner connected", both roles). Only the host has Start
  (`Net.start_game()`); the guest sees "Waiting for host to start…". Nothing loads before Start; Start sends "S" and
  both load the level at tick 0. Guest leaves (Leave or drops) -> host opens the same code again, "Waiting for a
  player…" (retries every 2 s, `PLACEHOLDER_MAX_TRIES`). Host leaves -> guest back on the menu, "The host closed the
  room". Rejoin after a crash skips the lobby ("R" as before). Browser hooks `psStart()`, `psLeave()`; `duo.html` now
  waits for Start. 1454 checks pass; real check: headless Edge on `duo.html` (`build/lobby_check.mjs`, not committed),
  web preview `o6-web` port 5342. Waiting for the author's playtest.
- NPCs + card drawing rule above committed as `N1` on `m8-hammer` (2026-10-31).
- M12 Pile of Documents (branch `loot-piles`, folder `Papers Slayers-loot`): one glowing pile per Law/History room
  (`"loot"` tile in `level_data.gd`, `scripts/level/document_pile.gd`, solid). Square next to it = pile hit (no mana,
  cooldown or combo; `Fighter.pile_in_reach()`, `hit_pile()`). Hittable any time; 3 hits within 1 s start a 7.5 s smash,
  hero `rooted` (no walk/dash/roll). Bobbing Square prompt + live "x N" (10 hits = 1 card). Burst -> pop-up "N new
  cards!", `Dungeon.loot_smashed`; 2 s later the room's dead mobs come back and attack, doors don't lock
  (`FloorView.respawn_dead_mobs()`, `no_lock`). Piles never return (`Dungeon.looted`). B: offers at the bottom left,
  pick 1 of 2 random cards from `CardLibrary.ids()` per reward (click), deck shuffled after the last
  (`Deck.add_rewards()`, `choose_reward()`); hand play keeps working. `--floor=1 --showcase-loot` for a screenshot.
  Pad: B's stick (as well as D-pad) moves left / right between cards; the row is reward offer then hand
  (`CardHandUI.reward_focus`), A takes a focused reward.
  Fighter API only gained: `rooted`, `pile_in_reach()`, `hit_pile()`; Mob gained `spawn_index`. 573 tests pass.
  Web: launch.json `loot-web`, port 5328. Committed as `M12` on `loot-piles` (2026-10-31).
- main (2026-10-31) holds everything: m8-hammer (M8, M10, M11, NPCs incl. Proud Mom, card drawing), boss-golem,
  online and loot-piles (M12) merged.
  Online now syncs M8's controls: `Net.BUTTONS` = 3 attack slots, dash, 4 ability buttons, interact (bits 16+ = held,
  `FighterInput.held()` for charging); buying a card, taking a loot reward and debug F6-F9 are commands; rejoin keeps
  weapons, passive, quake and loot picks left. 679 tests pass (boss "comes back where the clone was" check is flaky: failed 1 of 3 runs).
- Sound plan (author OK, sounds made in code, no files): S1 sound system, S2 fighter + cards, S3 mobs + NPCs + rooms.
  S1 done (branch `sfx`, from `m8-hammer`): autoload `Sfx` (`scripts/core/sfx.gd`) builds 14 sounds in code at start
  (snip, swish, whoosh, thud, hit, pop, blip, flip, crumple, tear, scribble, ding, chime, buzz), `Sfx.play(name)`,
  all on the Master bus (only bus; still muted at 30% at start). Keys: M on/off, - / = volume (0.1% .. 100%), 0 sound
  board. Dial drawn top right. 561 tests pass.
  S2 done: fighter + card sounds. `Sfx._hook` gives sounds to objects as they appear (node_added, by class name,
  through their own signals): Fighter snip / spin / hit-tear / dash / roll / damage / block / fire / ice / death,
  Hammer slam / throw / catch (new signal `caught`), ThrownHammer landing (new signal `landed`), PaperBallGun shot,
  QuakeRing, ShadowBall, VerdictStamp. Cards (`card_hand_ui.gd`): played = flip + `Sfx.CARD_SOUNDS[id]` (every card
  has one), refused = buzz, bought = flip, burned away = crumple. Mana regen is silent. 583 tests pass.
  S3 done: mob, NPC and room sounds. `Mob` gained signals `hurt`, `acted(event)` (each loop attack event; Paper Hole
  got event `tear_open` for its sound only); `Sfx.MOB_SOUNDS` maps "mob_id:event" -> sound, hurt = hit, death =
  crumple. MiniBust `smashed` = pop. `SpeechBubble.spoke` = blip (mobs, NPCs, Mudino). Dungeon: room locks = thud,
  room cleared = chime, respawn = chime; stairs (`FloorView.stairs_entered`) = page flip. NPCs have no idle sounds.
  603 tests pass.
- `sfx` merged into main (2026-11-01). The sound board moved from F9 (now the boss jump) to the 0 key (F11 is browser fullscreen).
- Follower plan (author OK, branch `followers`, folder `Papers Slayers-followers`, web: launch.json `followers-web`
  port 5331): F1 follower system + Stagista (PAUSE), F2 Ruggito, F3 Incoraggiamento + confidence.
  F1 done: `Follower` base (`scripts/cards/follower.gd`): one follower at a time (Mudino counts; a second follower card
  is refused, stays in hand), follows the fighter, random line every 15-60 s, `PLACEHOLDER_HEALTH` 5 + `take_damage()`
  (nothing hits followers yet), `powers`, `literate`, `Follower.of(fighter)`. Mudino now extends it (keeps its 3-7 s
  talk; max 3 pets is gone). Stagista (`stagista.gd`, literate, lines "ok" / "posso andare in bagno" / "non ho
  capito"): sketch `sketches/20-stagista.svg`, `bash tools/bake_stagista.sh` then crop -> `assets/mobs/stagista/idle|walk`.
  Card `CardLibrary.FOLLOWER_CARDS` (cost 4), art from the existing icon in `sketches/cards.html`, exported with
  launch.json `card-export` (`tools/card_export_server.mjs`, port 5330: `exportCards('/save', ['id'])`).
  F10 / `--showcase-followers` = follower cards in hand. Deck 29 x2. 695 tests pass (+ the flaky boss check).
  F2 done: Ruggito (cost 3, `CardLibrary.POWER_CARD_IDS`): played on the follower (refused with no follower or
  twice; `Follower.add_power()`), roars at once and every 10 s ("ROAR!" bubble + pen rings): every enemy within
  `Follower.PLACEHOLDER_ROAR_RADIUS` 220 px is scared 2 s (`Mob.scare()` / `MiniBust.scare()`: walks away, no attack
  events, no bubbles, Paper Hole doesn't pull; yellow tint; bosses ignore it). Lost when the follower dies. Deck 30 x2.
  707 tests pass (+ the flaky boss check).
  F3 done: Incoraggiamento (cost 2, `CardLibrary.LITERATE_POWER_IDS`: refused on Mudino "Not literate"): adds
  "grande" / "forte" / "sublime" / "potente" to her lines (`Follower.ENCOURAGEMENT_WORDS`; gift words "peso",
  "gusoso" stored in `GIFT_WORDS`, unused until gift mode exists); on each fighter kill she says one and
  `Game.add_confidence(1)`. Shared APIs gained (on purpose): `Game.confidence`, `confidence_changed`,
  `add_confidence()` (reset() zeroes it); `Fighter.killed(enemy)`, emitted by `Mob._on_zero_health` unless a card
  did it alone (Sentenza `executed`, Pioggia graffette sets `Mob.card_kill`). Mini-busts don't count as kills.
  Confidence drawn as "Confidence N" over the mana line. Deck 31 x2. 723 tests pass.
  Open: nothing hits followers yet.
- UI pass (branch `ui-enhance`, folder `Papers Slayers-ui`, from main 2026-11-01): renamed Paper Slashers.
  Start menu = notebook page (`scripts/menu.gd`, look in `scripts/ui/paper_ui.gd`, `paper_button.gd`) with Options
  (`scripts/ui/options_panel.gd`): sound on/off, volume 0.1-100%, fullscreen, cheat keys on screen. `Settings`
  autoload (`scripts/core/settings.gd`) saves volume/fullscreen/cheats in user://settings.cfg (never in headless runs);
  sound always starts off. Esc / pad Start = pause menu (`scripts/ui/pause_menu.gd`; online it doesn't pause);
  pad Start no longer restarts (R still does). HUD: mana = tall bar left edge, health = tall bar right edge
  (`card_hand_ui.gd` `_draw_mana` / `_draw_health`), loot offers right of the mana bar, deck pile left of the
  health bar; top left = floor, stats + gear names, and which key does what. Anatrasportele lands only on free
  floor (snaps up to 56 px off walls/furniture, `CardLibrary.teleport_spot`), never outside the map or through a
  locked door (`teleport_through_lock`); refused = card stays, no mana. Props redrawn in `FloorView._draw_obstacle`
  (desks + chairs, pews, bookcases, cabinets). New art: sketch 20 Mudino (in game), 21 Stagista (sketch only,
  `sketches/21-stagista.png`), 22 gear (Gummy Sword, Fast Boots, training dummy, in game);
  `bash tools/bake_sprites.sh` + crop -> `assets/sprites/`, loaded by `BakedSprite`. Effect rings moved above the
  hero's cap. Playtest bot: `tests/playtest_bot.gd` (capped). Screenshot flags: `--options` (menu),
  `--pause-menu`, `--showcase-gear`. Web: launch.json `ui-web`, port 5332. 683 test checks pass. The boss "comes back where the clone was" check is a coin flip: he swaps with a random clone (unseeded), the test assumes the first.
- UI follow-ups proposed (not approved yet, from `PAPER_SLAYER_PLAYTEST.md`): goal on screen (where to go next,
  auditorium unlock), cards fade while not in use so the map under the hand shows, bigger card text in small windows,
  labels on cooldown rings, real art for Ember Imp / Frost Imp. Mana starvation of the card player goes to the
  balancing session. Boss test "comes back where the clone was" picks a random clone (coin flip), not fixed.
- main (2026-11-03) holds everything: `followers` (F1-F3) and `ui-enhance` (U1) merged. Mudino = Follower base + the
  cow trot sprite. Sfx keys (M, - / =) now go through `Settings`, so the Options menu and the dial stay in sync.
  Pad Start = pause menu (no longer restart).
- Next: stress (needs design). Principio / Ingiustizia still ⚠.
  Open questions: bubble language, empty deck. UI issues left: see `PAPER_SLAYER_PLAYTEST.md`.
- Scissor combo 20% faster (`PLACEHOLDER_COMBO_SPEED` 1.2 divides snip, spin and combo cooldown times; combo window
  unchanged).
- Merged into main 2026-11-18 (fast-forward): `sfx` M11, `balance` B1-B4, `act-2` A1-A10, `mob-ai` B5. 1429 tests pass.
- Balance plan (built on branch `balance`, now in main): `PAPER_SLAYER_BALANCE.md`,
  milestones B1-B4, author's answers and open questions there.
  B1 mana done: `Game.MAX_MANA` 25, +1/s, draw costs 3 (`Deck.PLACEHOLDER_DRAW_COST`); every swing, dash, roll,
  hammer slam/throw and paper ball costs 1 (`Fighter.PLACEHOLDER_ACTION_MANA`, `Fighter.pay_mana()`), spin cut 2
  (`PLACEHOLDER_SPIN_MANA`); no mana = the action doesn't happen; Devastazione makes scissor swings free.
  Fighter API only gained `pay_mana()`. 797 tests pass (Book Golem clone check is a known coin flip).
  B2 damage categories done: `Damage` (`scripts/core/damage.gd`, SCRATCH 1 .. HEAVY 5, `Damage.category()`); every
  mob attack constant is one of them, values unchanged (1 = Scratch, 2 = Small; the author re-balances). 814 tests pass.
  B3 limited buffs done: Shield = -1 damage on the next 10 hits (`PLACEHOLDER_SHIELD_POOL`); Rage ends after 5 s
  without fighting or 20 s total; Martellone / Palline break after 10 hits/shots (scissors never), Palla ombra 5 shots,
  Rotolata 10 rolls, Richiamo 10 returns, Fast Boost 30 s. Gummy Sword (visual), followers (have health) unlimited.
  Fighter API only gained: `shield`, `rage_bonus`, `weapon_uses`, `ability_uses`, `add_shield()`, `add_rage()`,
  `fought()`, `use_weapon()`, `break_weapon()`, `use_ability()`, `remove_ability()`, signals `shield_broken`,
  `rage_ended`, `weapon_broken`, `used_up`. 833 tests pass.
  B4 card costs + starting deck done: every card costs 3..10 (those under 3 raised to 3, no drawback;
  `CardLibrary.MIN_COST` / `MAX_COST`); the run starts with 12 generic cards (`CardLibrary.PLACEHOLDER_STARTING_DECK`,
  1 copy each listed), every other card only as a reward. 834 tests pass. Balance plan done.
  Open questions in `PAPER_SLAYER_BALANCE.md`. Known flaky test: Book Golem teleport picks a random clone, the test
  assumes the first.
- Act II plan (branch `act-2`, folder `Papers Slayers-branches/Papers Slayers-act2`, 2026-11-07): written in
  `PAPER_SLAYER_ACT2.md`, sketches K01-K15 in `sketches/act2/` (launch.json `sketches` -> /sketches/act2/index.html).
  Reworked 2026-11-13 for the author's brief 2 (forget your cards, 13 found cards, cafeteria + big playground,
  birthday party instead of a boss, Act III stub; Mio-Mio a normal enemy, all Act II mobs stronger).
  To do, not built yet (author, 2026-11-13): add History cards to Act I (needs the author's card ideas).
  To do, not built yet (author, 2026-11-15): the Torre has block-by-block sketches when it shrinks (now the whole
  tower is drawn smaller); see `PAPER_SLAYER_ACT2.md` section 9.
  A0 done (2026-11-13): `act-2` now holds main + `balance` (B1-B4, starter deck). Nothing of Act II built yet.
  A1 done (2026-11-13): front door (`scripts/level/front_door.gd`, floor `"doors"` in `level_data.gd`): double door in
  the middle of the ground hall's bottom wall; shut while the Book Golem lives (walk into it -> bubble "Non sei pronta
  per uscire." 2 s + pushed back; interact next to it -> bubble only), opens when the auditorium is cleared. Past it
  floor 3 "Fuori dall'Università" (`--floor=3`): landing, steps, yard with 2 lamp posts and a bench, university front
  (windows, sign), iron gate on the east wall, street beyond; no mobs, no loot; the door leads back in. Proud Mom moved
  there (by the gate, tile 33,16), gone from the Statue Gallery with her window; same 3 lines (the interact after the
  3rd still just closes: the act break is A2). `--floor=3 --showcase-mom` for a screenshot. 871 tests pass.
  A2 done (2026-11-13): act break (`scripts/story/act_break.gd`): interact after Mom's 3rd line (`ProudMom.story_told`)
  -> fighter, dungeon and cards stop -> fade to black 1 s -> "Lascia che ti racconti..." typed -> holds 2.5 s while
  `Sfx` loop "playground" fades in (`Sfx.start_loop()` / `stop_loop()`, made in code, Master bus, muted like the rest)
  -> "ATTO II" + "L'Asilo" 2 s -> `scenes/level_2.tscn`. Level 2 = same scene as level 1 with `Dungeon.act = 2`
  (floors from `scripts/level/level2_data.gd`: one placeholder Ingresso, no mobs). `Game.act` (shared API gained it),
  saved in `main.progress()`; deck, mana, stats and gear come along (`main.go_to_act()`); an online rejoin loads the
  act's scene (`Net.scene_for_act()`). Debug: `--act2`, `--act-break`, `--shot-frames=N`. Default font (no handwriting
  font yet). Not tested online with two real games. 898 tests pass.
  A3 done (2026-11-14): forget your cards (`scripts/story/forget_cards.gd`, after the act title, before level 2).
  Author's rule: generic cards stay, Act I cards (`CardLibrary.act1_ids()` = Law cards outside the starter deck + History cards) are
  forgotten except one B picks; no Act I card owned -> panel skipped. `Deck.forget()`, `Deck.owned()`,
  `CardLibrary.is_generic()`; weapons, abilities, passives and pets cleared (`go_to_act(2, true)`), stats kept. Cards
  on any canvas: `CardHandUI.paint_card()` (static; keeps textures in a static cache or they draw white). Online: pick
  = command `{"remember": id}`. Screenshot: `res://scenes/level_1.tscn -- --forget-cards`. 921 tests pass. Not tested
  online with two real games.
  A4 done (2026-11-15, PAUSE: author OKs the look): `Fighter.set_act(act)` (main.gd calls it) picks the body and
  slot 1: Act II = Bimba (`bash tools/bake_bimba.sh`, then `tools/crop_frames.gd` + `--import` -> `assets/hero/bimba/`;
  K15's legs got their own groups for the walk cycle) with the Pastellone (`Fighter.BASIC_WEAPONS`, `basic_weapon()`,
  `has_crayon()`): same combo and mana, never breaks, `PLACEHOLDER_CRAYON_DAMAGE` (1 = same as scissors for now),
  shoves what it hits (`PLACEHOLDER_CRAYON_PUSH`), red scribble trails and a slow-fading spin ring (`CutTrail.crayon`),
  sounds scribble + hit. Pop-up `scripts/story/scissors_popup.gd`: shown when `go_to_act()` loads Act II (progress
  key `intro`, not saved: a rejoin skips it), game stopped under it, any button closes it once both lines show;
  online: command `{"popup": "close"}`. Fighter API only gained things. Screenshots: `res://scenes/level_1.tscn --
  --act2 --shot-frames=130` (pop-up), `res://scenes/level_2.tscn -- --showcase-crayon --shot-frames=6`. 947 tests
  pass. Not tested online with two real games.
  A5 done (2026-11-15): kindergarten layout, no mobs yet (`scripts/level/level2_data.gd`, keys explained at its top;
  props and grounds drawn by `scripts/level/kinder_props.gd`). Floor 0 "Dentro": Aula dei Colori, Bagno, Mensa over
  a corridor, Ingresso (start, safe, front door never opens), Stanza della Nanna (dim), Sala Giochi (road-mat rug)
  under it. Floor 1 "Il Cortile" (`"outdoor"`: hedges instead of walls): Pista dei Tricicli, Prato dei Giochi,
  Sabbiera, Orto around the safe Piazzetta; reached by a door in the Sala Giochi's bottom wall. Rules: room
  `"unlock_when_rooms"` (Sala Giochi waits for the 4 other indoor rooms), the playground door needs the Sala Giochi;
  a room without mobs counts as done (`Dungeon.room_done()`), so everything is open until A7-A9 add mobs. Ground:
  `"roads"` (`FloorView.is_road()`), `"puddles"` (she slides on after stopping, `Fighter.PLACEHOLDER_SLIP`), `"sand"`
  (walk x`Dungeon.PLACEHOLDER_SAND_SLOW`, dash normal), `"slide"` (ladder tile -> far end, one way, signal
  `Dungeon.slid`). Toy piles = `DocumentPile.toys` (same rules; still give the Act I reward offer until A10).
  Fighter API only gained: `ground_factor`, `slippery`. Debug: `--at=X,Y` start tile. Screenshots:
  `res://scenes/level_2.tscn -- --at=31,8 --zoom=0.36` and `-- --floor=1 --at=42,18 --zoom=0.27`. 1028 tests pass
  (real walk through all 11 rooms and 16 doorways). The kindergarten's front door says "Sei ancora troppo piccola."
  (author's line; door `"line"` in the level data). 1029 tests pass.
- A6 mob art done: K01-K13 baked (`bash tools/bake_kindergarten.sh [set names]`, all = ~7 min; then
  `tools/crop_frames.gd` + `--import`) -> `assets/mobs/`: `wind_up_car`, `block_tower`, `torn_teddy`, `rubber_duck`,
  `bubble_bottle`, `glue_bottle`, `play_dough`, `worms` (one worm; the game picks the hole), `big_worm`, `snail`,
  `dandelion`, `sand_bucket`, `toy_chest` (48 frames each, one 4 s loop). Stills: `soap_bubble`, `glue_puddle`,
  `dough_half`, `dirt_clod`, `worm_hole`, `seed`, `sand_castle`. Baked out (the game moves / draws them): each mob's
  travel (drive, lunge, slide, shell run, bucket leap), the tower's warning line, the duck's jet + soggy card, the
  bucket's landing shadow, the chest's target card + stolen loot, the big worm's cut (second face). Art only: no mob
  scripts, not in any room. Contact sheet: `shots/a6-sheet.html`. 1075 tests pass.
- A7 indoor mobs done (2026-11-15; `scripts/mobs/`, each file's top comment has its rules): `wind_up_car` (K01, in
  no room until A8 / A9: only drives on `"roads"`), `block_tower`, `torn_teddy`, `rubber_duck` (only moves on
  `"puddles"`), `bubble_bottle` + `soap_bubble.gd`, `glue_bottle` + `glue_puddle.gd`, `play_dough`. Rooms (5 each):
  Aula 2 Colla 2 Plastilina 1 Torre; Bagno 3 Paperella 2 Bolle; Mensa 2 Torre, Plastilina, Paperella, Colla; Nanna
  3 Peluche 2 Bolle; the Sala Giochi (no mobs until A9) opens when the 4 are cleared. Act II mobs: health x
  `Mob.PLACEHOLDER_ACT2_MOB_HEALTH_MULT` (1.5), damage +1 category (`Mob.act2_health()` / `act2_damage()`).
  Soggy cards: a "water" element hit (`Fighter.take_element_hit`) -> `Deck.soak_random_card()`, +1 mana for 6 s,
  blue dripping card. `Mob.loop_hold` pauses a sketch loop on a frame (drive, hug). `FloorView.adopt_mob()` adds a
  mob born mid-fight to the room (Plastilina's half). `Deck.card_played` signal (a card frees her from the hug).
  Fighter API only gained: `glue_factor`, `silenced`. Debug: `--spawn=<mob id>`, `--showcase-soggy`. Screenshots
  (add `--fixed-fps 60` so frames = game time): `res://scenes/level_2.tscn -- --at=31,7 --zoom=0.75
  --shot-frames=128` (Bagno; Aula 12,9, Mensa 50,9, Nanna 30,25; car: `--at=47,27 --spawn=wind_up_car`).
  1179 tests pass. Not tested online with two real games. Sounds for the new mobs come in A12 (they pop for now).
- A8 playground mobs done (2026-11-15; `scripts/mobs/`, each file's top comment has its rules): `worms` (K08, +
  `worm_hole.gd`, `dirt_clod.gd`; hit only while out, holes flower when it is beaten), `big_worm` (K09, `segments`;
  a hit on a middle segment cuts it, the art is cropped with `Sprite2D.region_rect`, 2-segment minis flee),
  `snail` (K10, + `slime_blob.gd` group "slime" = slippery; hidden shell hit -> puck that hurts other mobs),
  `dandelion` (K11, + `dandelion_seed.gd`; seeds landed on grass sprout a mini after 10 s, max 2,
  `FloorView.ground_at()`), `sand_bucket` (K12, + `sand_castle.gd`: solid, 2 hits, max 3 per bucket). Areas (5
  each): Pista 3 Macchinina, Torre, Peluche; Prato 2 Lombrichi, 2 Soffione, Lombricone; Sabbiera 3 Secchiello,
  Lombrichi, Soffione; Orto 3 Lumaca, Lombricone, Lombrichi. Tests kill these mobs with `execute()` (hidden,
  airborne and underground mobs ignore `take_damage`). Screenshots: `res://scenes/level_2.tscn -- --floor=1
  --at=64,14 --zoom=0.6 --shot-frames=40` (Prato; Sabbiera 20,40, Orto 62,39, Pista 20,11). 1274 tests pass. Not
  tested online with two real games. Sounds come in A12. Open questions: `PAPER_SLAYER_ACT2.md` section 9.
- A9 Baule Mio-Mio + Sala Giochi done (2026-11-16; `scripts/mobs/toy_chest.gd`, top comment has its rules;
  `toy_shot.gd` = spilled toys). Normal enemy (not `is_boss`): Arraffa steals slot 3 / 2 weapon -> ability ->
  passive -> random card in B's hand -> the Pastellone (then Square is a slap); Bizze after 3 quick hits; every 4th
  hit it spits the newest thing out and shuts ("NO!", 1.5 s unhurtable); half health = 2 grabs in a row; beaten =
  everything back. Stolen things live in `Fighter.stolen` (survive her death and a rejoin: in `main.progress()`).
  Sala Giochi: Baule, 2 Macchinina, Torre, Peluche; cleared -> playground door opens. Shared API changed on
  purpose: Fighter gained `stolen`, `unequip_weapon(slot)`, `remove_passive()`, `PLACEHOLDER_SLAP_DAMAGE`
  (`break_weapon` unchanged for callers); Deck gained `take_random_from_hand()`, `give_back(id)`. Debug /
  screenshot: `res://scenes/level_2.tscn -- --showcase-chest --zoom=1.1 --shot-frames=118`. 1315 tests pass.
  Rejoin tested through `progress()` / `apply_progress()`, not with two real games. Sounds come in A12.
  Open questions: `PAPER_SLAYER_ACT2.md` section 9.
- A10 the 13 Act II cards + finding them done (2026-11-16; `CardLibrary.KINDER_CARDS`, not in the deck or in reward
  offers). Found: each toy pile (9) and each cleared playground area (4) gives one not found yet
  (`Deck.find_kinder_card()`, `Deck.found`, saved in `main.progress()`; hand if there is room, else deck; shown big
  for 2.5 s). Cards: Merenda, Bacino sulla Bua (`Deck.clear_marks()`), Paletta (`sand_shovel.gd`, `Mob.blind()`),
  Pistola ad Acqua (`water_pistol.gd`), Spada di Gomma (`rubber_sword.gd`; the old `gummy_sword` card and art are
  removed), Palloncino (`balloon.gd`, `Fighter.floating`, ground hits go through `Fighter.take_ground_hit()`), Tutti
  Giù per Terra (`Mob.fall()`), Nascondino / Capriccio / Pisolino (`TimedEffect`), Orsetto / Dino di Pezza / Amico
  Immaginario (`kinder_follower.gd`, drawn in code: PLACEHOLDER art, no sketch yet). Blinded or "can't see her" mobs
  count as `is_scared()` (no attacks) and wander (`Mob.is_lost()`). Shared API changed on purpose: Fighter gained
  `floating`, `hiding`, `napping`, `damage_taken_multiplier`, `heal()`, `take_ground_hit()`; Deck gained `found`,
  `card_found`, `find_kinder_card()`, `clear_marks()`; `QuakeRing.spawn()` takes a damage. Art: 12 new icons in
  `sketches/cards.html`, exported with `node tools/card_export_server.mjs` + `exportCards('/save', [...])`.
  Debug: `--showcase-kinder` (13 in hand), `--play=id,id`. Screenshot: `res://scenes/level_2.tscn --
  --showcase-kinder --play=orsetto,paletta --shot-frames=60`. 1414 tests pass. Not tested online with two real
  games; followers are not restored on an online rejoin (same as the Stagista). Sounds come in A12.
  Open questions: `PAPER_SLAYER_ACT2.md` section 9.
  A11 built: see below.
- Mob AI balance (built on branch `mob-ai`, now in main, 2026-11-17): walking into a room alerts its mobs one by one
  (`Mob.alert_all()`: nearest first, time grows with distance, at least `PLACEHOLDER_NOTICE_GAP` 0.7 s apart, slower
  with no line of sight; a hit wakes a mob at once; bosses and mobs back after loot wake at once). Mobs push apart
  when they overlap more than 20% of their bodies (`PLACEHOLDER_BODY_OVERLAP`; charges and slides pass through).
  Temper from the mob's place in the room list (no randomness, online-safe): cowards hang back
  (`PLACEHOLDER_COWARD_STANDOFF`) while a braver mob is closer, bold ones walk 25% faster. Tall furniture (shelves,
  columns, closets, walls, door barriers...; `FloorView.is_tall()`) stops all shots and blocks sight, drawn with a
  thick dark outline and a blue shadow; low furniture (desks, tables, benches, tombs, pits, kid tables, cots, cones,
  ball pit...: `SHOTS_PASS`) lets shots fly over. Fighter API only gained `LAYER_TALL`. 1429 tests pass.
- Scissors deal double damage (`Fighter.PLACEHOLDER_SCISSOR_DAMAGE` 2 x `attack_damage`, snip and spin only;
  Pastellone, slap, hammer and paper balls unchanged). Tests pass.
- P1 Patch 1.1 (branch `patch-1-1`): online lag + desync fixes. Input delay now adapts to the ping (`Net.input_delay`,
  4..`PLACEHOLDER_MAX_INPUT_DELAY` 15 ticks, up at once, down 1 per ping; shown in the status label). Desyncs fixed:
  Document Pile smash timers ran on screen frames (now game ticks), Pioggia graffette online uses a standard
  1280x720 screen around the fighter (not each window's shape), Golem clones' first shot no longer random.
  Tools: `tests/sync_probe.gd` (record a fight at 60 fps, replay at 23: must print "same"), `tools/sync_check.mjs`
  (two browser games in one page, `?lag=&jitter=` fake delay; needs the web build served on 5345 + `tools/duo.html`).
  At 50 ms lag + 40 ms jitter the game waited 50% of frames before, 2.5% after; no desyncs. 1459 checks pass.
- B5 mana fix (branch `b5-mana`): `Game.mana` is now a decimal (float). Attack swings/shots (scissors, hammer
  slam/throw, paper ball, rubber sword, shovel, water pistol) cost 0.5 (`Fighter.PLACEHOLDER_HIT_MANA`), spin cut 1
  (was 2); dash, roll, balloon still 1 (`PLACEHOLDER_ACTION_MANA`). Regen 1.2/s (`Game.PLACEHOLDER_MANA_REGEN_PER_SECOND`).
  1461 checks pass.
  unchanged). 603 tests pass. Waiting for the author's playtest.
- Scissor damage back to normal (2026-11-30: `Fighter.PLACEHOLDER_SCISSOR_DAMAGE` = 1, was 2). Instead Act 1 mobs
  (Law + History) have 35% less health (`PLACEHOLDER_HEALTH` each, rounded: ghost 5, gavel 7, judges 8, hole 7,
  knight 7, foot 8, globe 8, tombstone 13, revisionist 4, emperor bust 18; mini-busts still one hit; Ember/Frost imps
  not in Act 1, unchanged). 641 tests pass. Not committed.
- Attack lunge (2026-11-23, like Cult of the Lamb / Hades): each scissor swing steps her forward, fast then easing out
  over `PLACEHOLDER_LUNGE_TIME` 0.08 s: snip `PLACEHOLDER_SNIP_LUNGE` 14 px, spin cut `PLACEHOLDER_SPIN_LUNGE` 24 px.
  Stops short of an enemy in front and at walls; dash / roll / death cancel it. Hammer and paper balls: no lunge.
  609 tests pass. Not committed.
- Balance plan saved (2026-11-07, not built): `PAPER_SLAYER_BALANCE.md`, milestones B1-B4, open questions there.
- Card levels (2026-11-29): playing a card whose weapon / ability / passive / timed effect is already on is no longer
  refused: it gains a level (`Fighter.card_levels`, `level_up()`, `level_damage()`). Each level above 1 = +20% of that
  card's damage (`Fighter.PLACEHOLDER_LEVEL_DAMAGE`, rounded up). Leveled: Martellone, Palline di carta, Lancio del
  martello, Richiamo (hammer's way back), Terremoto, Palla ombra, Rotolata. Timed cards (Devastazione, Rilassamento,
  Risarcimento): +1 full duration on top of the time left; Devastazione levels boost scissor hits; level resets when
  the time runs out. Fighter API only gained things. 628 tests pass. Not committed.
- Left click = attack 1 (2026-12-15), J removed; clicks the card hand uses (cards, deck, shred, aiming, picker) never swing (`Fighter._unhandled_input`). Not committed.
- Hit feel (2026-12-15): autoload `Feel` (`scripts/core/feel.gd`): hit stop (game at 5% speed for 0.05 s snip, 0.09 spin, 0.11 hammer slam, 0.07 fighter hurt) + camera shake (3 / 6 / 10 / 7 px). Mobs hit: stronger red flash, squash pop, shoved ~13 px away (`Mob.knock_weight`: Paper Hole 0, Tombstone / Emperor Bust 0.3). All `PLACEHOLDER_*`. Tests switch `Feel.enabled` off except `_test_hit_feel`. 656 checks pass. Not committed.
- Combat feel 2 (2026-12-15): mouse aim (`Fighter.aim_with_mouse`, on with any mouse input, off with pad input; scissor swings, hammer slam / throw and paper ball shots face the cursor, `Fighter.aim()`; walking doesn't turn her mid-swing). Dash buffer: a dash pressed during cooldown / dash / roll comes out within `PLACEHOLDER_DASH_BUFFER` 0.2 s (a dash already cancels swings). Walking eases: full speed in `PLACEHOLDER_ACCEL_TIME` 0.07 s, stop in `PLACEHOLDER_STOP_TIME` 0.05 s (dash distance unchanged). Hit scraps (`scripts/fighter/hit_scraps.gd`): ink splat + 6 paper scraps on every hit to mobs, mini-busts, dummies, 0.4 s. `--showcase-scraps` for a screenshot. Fighter API only gained `aim()`, `aim_with_mouse`. 669 checks pass. Not committed.
- Shred hand (2026-11-29): Shred button bottom left (click, pad X / Square, key Down). Needs 3+ cards in hand
  (`Deck.SHRED_MIN`); the whole hand goes (frozen and burning too), gone for good (`deck.shredded`), free, no draw;
  the fighter heals `Deck.PLACEHOLDER_SHRED_HEAL_FRACTION` (20%) of max health per card, capped at max. Fighter API
  only gained `heal(amount)`. 629 tests pass. Not committed.
- Weapon durability (2026-11-30, B3 part): card weapons have `Fighter.PLACEHOLDER_WEAPON_DURABILITY` 10 uses
  (`Fighter.weapon_uses`): Martellone 1 per slam, Palline di carta 1 per shot (hammer throw is free). At 0 it breaks:
  slot empties, node gone, card level lost (hammer also loses Terremoto), crumple sound; play the card again. A duplicate
  card adds +10 uses. Scissors never break. Uses = pen ticks under her feet. Fighter API only gained `weapon_uses`,
  `use_weapon()`, `add_weapon_uses()`, `weapon_broke`. `--showcase-durability` for a screenshot. 641 tests pass. Not committed.
- sfx merged into main (2026-12-05, sfx side won conflicts): card levels, Shred hand, attack lunge, scissor damage 1, Act I mobs -35% health, card tick / footstep sounds. Weapon durability = main's version (`weapon_broken`); a broken weapon also loses its card level. Duplicate weapon cards now level up (a second Paletta is no longer refused). Quake ring `spawn(parent, pos, damage)`. Shred button sits right of the mana bar. 0 failures in the headless tests.
- F5 two followers + follower health (branch `followers-hp`, 2026-11-29): max 2 followers (`Follower.MAX_FOLLOWERS`;
  the second walks behind the first; 3rd card refused). Each has half the fighter's max health (`set_fighter()`),
  a small red bar under it once hurt, dies at 0 (its powers with it). Power cards go to the oldest follower that
  doesn't have it yet (Incoraggiamento: oldest literate one). Mobs still aim only at the fighter; their attacks hurt
  followers in the area (`Follower.hurt_near()` / `Follower.all()`): shots and seeds hit the follower in their way and
  are used up; slam/stomp/bump/ring/lightning/clod areas, tombstone hands, worm lunge, block topple, duck jet, page
  storm and charges (Pencil Knight, car, snail, mini-bust) hurt each follower once per attack. Not hitting followers:
  grabs/holds aimed at her (Torn Teddy, Toy Chest grab), Paper Hole pull, worm body touch. Not tested online.
  Merged into main 2026-12-15 (weapon slot check = main's, duplicates level up). 1514 checks pass.
- M13 done (2026-11-18, branch `history-cards`): 11 History cards (`CardLibrary.HISTORY_CARDS`, Claude's placeholder
  designs, listed in `PAPER_SLAYER_CARDS.md`): Catapulta (new target "spot": any point, `catapult_boulder.gd`),
  Damnatio Memoriae (`Mob.blind`), Annibale (`Mob.scare`), Peste Nera / Rinascimento / Testuggine / Panem et Circenses /
  Polvere da Sparo (`TimedEffect`), Vesuvio (`ash_cloud.gd` + freeze + damage), Corsi e Ricorsi, Nota a piè di Pagina.
  Act I cards (forgotten in Act II). Art in `sketches/cards.html`, exported to `assets/cards/`. F11 /
  `--showcase-history` (run `res://scenes/level_1.tscn`). Heal card removed everywhere (Panino replaces it).
  1465 tests pass. Waiting for the author's playtest.
- A11 birthday party + wish + Act III stub done (branch `a11-party`, 2026-11-18). Clearing the 4 playground areas sets
  `Game.party_ready` (in `main.progress()`): 3 bell dings + Bimba's bubble "...musica?". Floor 0 then gets
  `BirthdayParty` (`scripts/story/birthday_party.gd`) in the Ingresso: bunting, balloons, banner, falling confetti,
  2 food tables, round cake table with 5 candles, 13 guests in a ring (`party_guest.gd`: one of each Act II mob +
  Mio-Mio, idle loop only, party hat drawn game-side, solid, not enemies). In the Ingresso: no weapons
  (`fighter.silenced`) and cards stop. Walk in -> dialogue panel -> free to walk (interact = guest talks / cake) ->
  wish panel -> candles out one by one, "Evviva!", confetti burst -> fade to black -> narration typed letter by letter
  -> "ATTO III" -> `level_3.tscn` (act 3: one empty classroom, Level3Data; Bimba + Pastellone kept: default).
  Confirm presses go out as net command `{"party": "next"}`. All texts are `PLACEHOLDER_*` in birthday_party.gd and
  main.gd until the author sends them. Debug: `res://scenes/level_2.tscn -- --party --party-phase=0..5`, `--act3`.
  1457 tests pass. Not merged into main. Next: A12 Sounds + web build + merge.
- Merged into main 2026-12-15: `sfx` (G1 hit + combat feel), `history-cards` (M13), `a11-party` (A11), `net-fix` (P2).
  Clashes combined (online input + mouse aim + dash buffer; walk easing + Act II ground / slip; mob wander / scare
  + hit knockback; timed effects keep card levels and add History effects). 1610 checks pass.
- P3 Leaving the browser tab no longer drops you from an online match (branch `away-tab`, merged into main 2026-12-28):
  hidden pages got no frames, so the partner heard nothing for 8 s = "gone". `Net.KEEP_ALIVE_JS` (`psKeepAlive`) hands
  out frames from a small worker while hidden, from opening / joining a room until leaving (lobby too). The match goes
  on: the away player just stands there and can be hurt; held keys are released. Solo play still pauses when hidden.
  Test: `node tools/away_check.mjs [port] [seconds] [old|once]` (two real muted Edge windows, one minimized; needs the
  web build). Known: a phone or a sleeping computer freezes the page completely, so there the 8 s rule + automatic
  rejoin (O5) still apply.
- P1 floor drawing (2026-12-28, branch `draw-perf`, merged into main): the floor sent every pen line as its own draw call (609 to 10,688
  a frame), the main cause of the online lag. `PenMesh` (`scripts/level/pen_mesh.gd`) gathers a whole floor into a few
  triangle lists: 16-27 draw calls, same look (under 0.1% of pixels differ visibly). In `FloorView` / `KinderProps`
  always draw with `pen.draw_*` / `v.pen.draw_*`, never plain `draw_*`. All tests pass. Known: with 150+ ms delay each
  way the online game still waits (8% of the time in the test).
- S5 Soft sounds done (branch `sound-rework`, merged into main 2026-12-28): all 15 sounds rebuilt soft (each has its
  own level, highs cut, gentle start: `Sfx._build_sounds()`), footsteps removed, the same sound within
  `PLACEHOLDER_REPEAT_FRAMES` is skipped, high / low pitches pulled to the middle. New sounds must go through
  `_wav(samples, level, cutoff, attack)`, level <= 0.5 (tested). Volume = round knob `VolumeDial`
  (`scripts/ui/volume_dial.gd`), big in Options, small top right: drag, wheel, left / right; middle = on/off; turning it
  switches the sound on. 1621 checks pass.
- Weapon redesign stage 1 (author OK, 2026-12-28): one weapon in hand (`Fighter.weapon`), the rest in `Fighter.backpack`
  (drawn by `back_gear.gd`); infinite uses (durability gone). Weapon cards equip (and level up if owned); new cards
  Forbici (Act II: Pastellone) and Cambio arma (random from the back). About 20% of offer cards are weapon cards.
  Triangle / Circle = abilities 1 / 2. Fighter API changed on purpose: `weapons`, `weapon_uses`, `use_weapon()`,
  `break_weapon()`, `unequip_weapon()`, signal `weapon_broken` removed; added `weapon`, `backpack`, `owns_weapon()`,
  `add_weapon()`, `take_weapon()`. `--showcase-backpack`. Full tests pass. Not tested online with two real games. Not committed.
- Weapon redesign stage 2 (author OK, 2026-12-28): growth per weapon (`Fighter.level_speed()`, smaller damage step for
  Palline / Pistola, Paletta +1 damage per level), Gelatinoso / Bagnato / Accecato (`Mob.jellify()`, `wet()`,
  `sand()`), paper balls aimed from her hand through the cursor (`Fighter.aim_from()`), hit areas by mob size
  (`Mob.radius_of()`, `pad_of()`, `shot_hits()`). With the sword's 1.2 s cycle Gelatinoso (0.8 s) never stacks in play.
  Full tests pass. Not tested online. Not committed.
- Weapon redesign stage 3 (author OK, 2026-12-28): upgrades (`CardLibrary.UPGRADE_CARDS`: Filo Affilato, Filo di Fuoco,
  Trapassanti, Infuocate, Oliate) work on a weapon even from the backpack, 15 s `TimedEffect`; Lancio / Terremoto already
  did. Mobs gained `burn()` and `oil()`. Full tests pass. Not played by hand, not tested online. Not committed.
- Hammer nerf (author, 2026-12-28): wind-up 0.5 s, recover 0.45 s, slam and throw 2 x `attack_damage`. Act II:
  `CardLibrary.HAMMER_ONLY_CARDS` leave the deck and offers (backpack was already emptied). Tests pass. Not committed.
- Weapon balance rework (author OK, 2026-12-28): decimal damage and mob health (shared API changed on purpose:
  enemies' `take_damage(float)`, `Mob.hurt(float)`; Fighter gained `weapon_damage()`, `act`, `use_hammer_upgrades()`,
  `weapon_switched()`). Forbici 1 (0.88 s combo), Martellone 3 (0.95 s), Palline 0.8-2.5 (Act II 1-3.2), and, Act II
  only, Pastellone 1.2, Pistola 1.1 a tick, Spada 2.6 (+1.3 wall), Paletta 2.1. Level = fast +10% damage and speed,
  slow +20% damage. Gelatinoso 2 s. Hammer upgrades last 20 hammer hits. Switch powers built
  (`CardLibrary.SWITCH_CARDS`, 30 s, burst on each weapon change). Full tests pass. Not played by hand, not tested
  online. Not committed.
- Weapon mana (author, 2026-12-28): hammer, rubber sword, shovel 1.5 a swing (`PLACEHOLDER_HEAVY_MANA`); water
  pistol 0.75 on every tick (`PLACEHOLDER_STREAM_MANA`, about 45 s of spraying empties 25 mana); scissors,
  Pastellone and paper balls unchanged. Tests pass. Not played by hand. Not committed.
- Book Golem hit area fixed (2026-12-28): he loads his own frames and never sized his body (only the feet could be
  hit); `Mob._size_body()` now. Tests pass. Not played by hand. Not committed.
- Solo play stage 1: Card bot (author OK, 2026-12-28). Menu "Solo: you fight, the computer plays cards"
  (`Net.bot_cards`) adds `CardBot` (`scripts/bot/card_bot.gd`): scores every card in hand and plays through
  `CardHandUI.try_play` (`bot_driven` ignores people's input), leaves mana for the fighter unless urgent, buys and
  shreds, takes loot rewards, picks the remembered card at the act break. Weapon cards: at most one per 15 s, only
  over the basic weapon (it never gives the basic weapon back). Headless tests pass. Not played by a person yet.
  Stages 2 and 3 below.
- Solo play stage 2: Fighter bot, combat only (author OK, 2026-12-28). Menu "Solo: you play cards, the computer fights"
  (`Net.bot_fighter`) adds `FighterBot` (`scripts/bot/fighter_bot.gd`): picks its own targets, dodges, keeps mana for a
  dash, drives only while there is a fight (between rooms the person walks her). Scripted runs (2 seeds, card bot on
  cards): Act I 9/9 and 7/9 rooms, Act II 8/9 and 7/9; without cards Act I 9/9, Act II 6/9 and 5/9. Weak: Orto,
  Prato. Not played by a person yet.
- Solo play stage 3: the Fighter bot plays the whole game (author OK, 2026-12-28). With no enemy in sight
  `FighterNav` (`scripts/bot/fighter_nav.gd`) walks to the next open room on any floor, takes stairs and doors,
  smashes piles of beaten rooms (health >= half), talks to the Proud Mom, goes to the party. It gives up for 20 s on a
  mob it can't damage (never one locking her in) and shoots point blank after a move that led nowhere. Story screens
  stay with the person. Tests pass (1702). Scripted runs: with the fighter kept at full health (path check only) 6 of
  6 seeds reached Act III (seeds 3 and 4 were last run before the point-blank change). With normal health none of 6
  got past Act II (cap 40 deaths or 1 h): mostly Prato and Orto. Seen once in normal runs, not reproduced: she stands
  still outside the Museum Hall in Act I (goal "wait hist_museum"). Not played by a person yet.
  Both bots together (6 more seeds, normal health): 1 reached Act III, 2 stopped in Act II, 3 in Act I (Museum Hall,
  holding Palline or Martellone). Same seeds with the Card bot playing no weapon cards: none stopped in Act I, 1
  reached Act III with 5 deaths. So the Card bot's weapon cards hurt the Fighter bot; not changed yet.
- P4 Online play fixed (2026-12-28, branch `net-sync`, merged into main 2026-12-28). The two games drifted apart at every check (43 of 42 in the
  test) and the old repair could never bring them together. Causes, all fixed: mouse aim was never sent (now in each
  input frame, `FighterInput.aim()`), hit stop slowed each computer's clock differently (now `Net.freeze(ticks)`),
  shredding the hand was not sent, burn / freeze timers and the catapult boulder ran on screen frames, Book Golem dice.
  Repair: both games stop at one agreed tick and the guest becomes the host's `main.full_state()` (`StateCopy`).
  Servers: signaling `bu-bus-peer` and relay passes `bu-bus-turn` (the author's Cloudflare workers, shared with BU BUS;
  relay only when the direct way is blocked; 1,000 GB a month free). The old free relay was dead.
  Delay: 3 ticks (50 ms) minimum; input also goes on a second channel that never waits for lost packets; a game that
  waits asks the *other* side to send earlier (max +3). Rules: anything that changes the game runs in
  `_physics_process` and every click that changes it goes through `Net.queue_command`; shared dice `Net.next_seed()`.
  Test: `node tools/mouse_sync_check.mjs [port] [lag] [jitter] [secs] [loss%] [relay=1 | drift=600]` (needs the web
  build; must say 0 desyncs). 1663 checks pass with main merged in.
  Edge also stopped handing frames to the fighter's window for ~0.45 s at a time (looked like lag, guest side only):
  `psKeepAlive` now steps in after 50 ms (was 250). Pings measured during a freeze are ignored. Known: solo play has
  no such guard; shots in flight are not part of a repair (a second repair
  follows); native desktop build still has no online.
- Enemy wind-up (2026-12-28, branch `windup`): every loop-based enemy holds its wound-up pose before attacking (`Mob.windups`: loop time -> seconds, `PLACEHOLDER_WINDUP` 0.35 s; Pencil Knight 0.7 s, leaned back), Book Golem holds his cast 0.35 s. Attacks come that much less often. Mini-busts, golem clones and Revisionist unchanged. Tests run with `Mob.windup_scale` 0 except `_test_windup`. Not committed.
- G3 Hurt cue (2026-12-28, branch `hurt-fx`, merged into main 2026-12-28): when the fighter loses health she flashes red and squashes, red ink
  and paper scraps fly off her, red pencil strokes close in from the screen edges (`scripts/fighter/hurt_edge.gd`, under
  the cards, 0.55 s). How red = damage taken in the last second (`PLACEHOLDER_HURT_FULL` 4 = full, so only above 3; 1 = a quarter). All in `Feel._on_hurt()`; blocked hits show nothing. `--showcase-hurt=<damage>` for
  a screenshot. 1683 checks pass. Known (old bug, not fixed): hit stop and camera shake last only one frame, because
  `Feel._process` divides the frame a hit lands on by the already slowed game speed (counts it x20).
- G4 Boost effects + eating (2026-12-28, branch `boost-fx`, merged into main 2026-12-28): every card that boosts the fighter has its own
  looping pen drawing on her while it is on (`scripts/fighter/boost_fx.gd`, `BoostFx.COLORS` = the 19 cards; one layer
  behind her, one in front) and a short burst with the card's picture when played (0.6 s). It only reads the fighter's
  state and never uses the random numbers (online sync). New boost card = add it to `COLORS`, `active()`, `_draw_boost()`.
  Panino and Merenda: she brings the food to her mouth, two bites, crumbs (`eat_fx.gd`, `PLACEHOLDER_EAT_TIME` 0.3 s;
  drawing only, she keeps moving and fighting) + new sound "eat", played on both games online. Screenshots:
  `--play=<ids>` (boost on), `--fx=<ids>` (burst / eating over and over). All 117 tests pass.
- G5 Greed (2026-12-28, merged into main): a kill of the fighter's draws a free card (lost if the hand is full), at most
  once per 10 s; each extra Greed played cuts 2 s, level 5 = 2 s, then refused (`scripts/cards/greed_effect.gd`).
  Stays on for the run, takes no passive slot, level carried across acts / rejoin. Coins around her = levels, faded
  while on cooldown (`BoostFx.COLORS` = 20 cards).
