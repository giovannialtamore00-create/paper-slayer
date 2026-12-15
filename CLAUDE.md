# PAPER SLAYER

2-player asymmetric co-op on paper: A = hack and slash fighter, B = roguelike card player. Godot 4.6.3, GDScript.

## Docs (read only what the task needs)
- `PAPER_SLAYER_DESIGN.md`: what the author decided. Read before any gameplay work.
- `PAPER_SLAYER_CARDS.md`: card ideas decided by the author. Read before adding or changing cards.
- `PAPER_SLAYER_ARCHITECTURE.md`: stack, build order, art pipeline.
- `PAPER_SLAYER_CREATURES.md`: new mob ideas (sketch only, no floor yet). Read before building or sketching new mobs.
- `PAPER_SLAYER_OPEN_QUESTIONS.md`: undecided points; do not build on ⚠ items.
- `PAPER_SLAYER_BALANCE.md`: author's balance rules (damage categories, limited buffs, one mana pool, 12-card deck)
  and milestones B1-B4. Read before any balance, mana, card-cost or deck work.

## Commands
- Godot: `C:/Users/giova/Downloads/Godot_v4.6.3-stable_win64.exe/Godot_v4.6.3-stable_win64_console.exe` (= `$G`)
- Tests (headless, fast, no sound): `$G --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd`
- First run in a new folder/worktree: `$G --headless --path . --editor --quit` (builds the class cache)
- Screenshot: `$G --path . --windowed --resolution 1280x720 -- --shot=<abs path>.png` (level debug: `--floor=N --zoom=0.45`)
- Web build: `$G --headless --path . --export-release "Web" build/web/index.html`, then serve `build/web` (card branch: port 5321, level-1 branch: 5323)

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
  50 headless tests pass. Waiting for the author's playtest.
- There is no fighter branch yet; the fighter and enemies are built on branch `level-1` (folder `Papers Slayers-level-1`).
- Level 1 plan (author OK): M2 dungeon layout, M3 fighter snip + dash, M4 Law mobs + door locks + auditorium unlock (PAUSE),
  M5 History mobs (PAUSE). No loot or cuttable paper yet. Boss: not designed, auditorium stays empty.
- M2 dungeon layout done (`scripts/level/`, main scene `scenes/level_1.tscn`; old `main.tscn` = card test arena).
  Floors in `level_data.gd` (tiles of 48 px): Ground = hall + Great Auditorium + stairs up; Law = Courtroom, Law Library,
  Archive (L), Moot Court (octagon); History = Museum Hall, Map Room (cross), Crypt, Statue Gallery (U). Corridor spine,
  stairs at the ends. Camera follows the fighter (zoom 0.78), centred in the screen space above the card hand. Ballpoint pen look, mostly blank paper, paper continues past the map edges. Fighter speed 338. Card aim converts
  screen to map. 119 tests pass (real walk through all 9 rooms and stairs). Waiting for the author's playtest.
- Known: Anatrasportele can teleport the fighter into a wall or obstacle (stuck).
- M3 snip + dash done (`scripts/fighter/fighter.gd`, trails in `cut_trail.gd`): Square/J = combo snip, snip, spin cut
  (snip hits a cone in front, spin all around, hits group "enemies" for `attack_damage`; press mid-swing is buffered,
  combo resets after a short window). Cross/Space = dash (stick or facing direction, fixed distance, stops at walls,
  cooldown, cancels an attack). Fighter API only gained things: `attack()`, `dash()`, `is_attacking()`, `is_dashing()`,
  `combo_step`, signals `snipped`, `dashed`. 3 paper training dummies in the ground hall (`training_dummy.gd`, not solid,
  show damage taken). Values are `PLACEHOLDER_*`. 141 tests pass. Waiting for the author's playtest.
- M4 Law mobs + door locks + auditorium unlock done. Mob art = the author's sketches baked into frames
  (`bash tools/bake_mobs.sh`, then `$G --headless --path . -s res://tools/crop_frames.gd` and `--import`; output
  `assets/mobs/`): each sketch is one 4 s attack loop, attacks fire at the sketch's timing. `scripts/mobs/`: Goblin Judges
  (OBJECTION! word shot, pushes back), Floating Gavel (hovers over, slams: ring damage, dash dodges it), Paper Hole (hidden
  under the sheet = can't be cut, opens and pulls, middle hurts), Appeal Ghost (3 papers, comes back once at half health).
  Bubbles 2 s, English for now. Rooms (`"mobs"` in `level_data.gd`): walking in locks the doorways (paper barrier,
  `door_barrier.gd`) until all its mobs die. Auditorium locked until every Law room is cleared (`"unlock_when_cleared"`).
  Fighter death: back at the floor's arrival point with full health after 1.2 s; the room resets, cleared rooms stay.
  Fighter API only gained things: `knockback()`, `push()`, `revive()`. 223 tests pass. Waiting for the author's playtest.
- M5 History mobs done (same bake: `bash tools/bake_mobs.sh history` bakes only these; crop skips mobs that have
  meta.json). Pencil Knight (charges in a line, hit = damage + push, harmless graphite line), Foot Monster (3 hops, leaps:
  can't be hit, shadow follows then locks, stomp ring; dash dodges), Spinning Globe (wobbles closer, 3 continent chunks),
  Tombstone (tanky, slam -> 4 skeleton hands in a line, each hurts once), Revisionist (harmless, erases the nearest room
  obstacle, never walls or pits: `FloorView.erase_obstacle()`; it comes back when the floor rebuilds), Emperor Bust (very
  tanky, summons 2 mini-busts, max 4, one hit kills one, they vanish with it; `mini_bust.gd`, not in the room's mob list).
  History rooms 3/3/3/4 mobs; auditorium now needs Law AND History cleared. 320 tests pass. Web build: port 5323
  (`level1-web` in main's launch.json). Waiting for the author's playtest.
- Card UI (branch `card-ui`): chosen frame A + default icons saved in `sketches/card-template.html` (heal 3, rage 5, shield 3, greed 3, sword 1, boots 3, palla 1, anatrasp 1); `sketches/cards-ui.html` keeps all variants. In the game: `assets/cards/<id>.png` (art, no text; re-export with `exportCards(url)` in the template page) drawn by `card_hand_ui.gd`, which adds cost number, name and description. 58 headless tests pass. Waiting for the author's playtest. Open: handwriting font file for in-game text (default font now); text is small at 130 px card width.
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
  `rolled`, `reach_multiplier`. Deck = 13 cards x2. 360 tests pass. Waiting for the author's playtest.
- M7 done: 11 Law cards (`CardLibrary.LAW_CARDS`). Art = the icons already in main's `sketches/cards.html`, exported
  with `exportCards(saveUrl)` (needs a small local POST server writing `assets/cards/<id>.png`). Risarcimento (10 s,
  health lost -> mana), Cavillo (next card 0 mana, `deck.free_cards`), Obiezione (`fighter.block_hits`), Appello
  (picker over `deck.played`, cost 1 + that card), Ordine / Sentenza (target "enemy": drag/aim onto an enemy; Sentenza
  only at <= 30% health, GUILTY stamp, no appeal), Prova schiacciante (`fighter.next_hit_multiplier`), Condono (+2 mana;
  no bad effects exist yet), Panino (replaces Heal in the deck), Campanella / Sciopero (`Mob.freeze()`, `Mob.strike()`,
  also on mini-busts). Fighter API only gained: `damaged`, `hit_blocked`, `block_hits`, `next_hit_multiplier`.
  F5 / `--showcase-law` puts them in hand. Deck = 23 cards x2. 404 tests pass. Waiting for the author's playtest.
- H1 hero art (branch `hero-sprite`, merged into `level-1` after M7): the fighter is now hero V1 Pigtails
  (`sketches/hero-a2-pigtails.svg`). `bash tools/bake_hero.sh`, then `tools/crop_frames.gd` -> `assets/hero/pigtails/`
  idle / walk (walk cycle added at bake, the sketch has none) / attack (arm thrust + SNIP, played over one swing).
  Mirrored when facing left, tumbles in a roll, turns once on the spin cut. Size `PLACEHOLDER_HERO_SCALE`. Obiezione
  ring and Prova schiacciante spark are drawn over her. Collision and Fighter API unchanged. 413 tests pass.
  The bake hides her paper-doll cut-out and drop shadow (like mobs/NPCs); the sketch file still has them.
  Waiting for the author's playtest.
- M8 done (branch `m8-hammer`): attack slots + ability buttons per DESIGN. `Fighter.weapons` = 3 slots on Square/J,
  Triangle/K, Circle/L (slot 1 scissors; weapon cards fill the next free one), `ability_buttons` = L2/U, R2/I, L1/O,
  R1/P in play order (Palla ombra and Rotolata moved there), `passives` (1 slot). Full slot -> card refused, stays in
  hand. Cards (`CardLibrary.HAMMER_CARDS`, art exported from `sketches/cards.html`): Martellone (`hammer.gd`: wind-up,
  heavy slam, dash cancels), Lancio del martello (`thrown_hammer.gd`: hits the path, stops at walls, lies until walked
  over; lost with the floor -> back in hand), Richiamo (passive: flies back, hits again), Terremoto (`quake_ring.gd`:
  ring damage + shove on every slam/landing, needs Martellone), Palline di carta (`paper_ball_gun.gd`: hold to charge,
  straight shot). Fighter API only gained: `weapons`, `ability_buttons`, `passives`, `passive_slots`, `move_factor`,
  `equip_weapon()`, `weapon_action()`, `ability_action()`, `add_passive()`. F6 / `--showcase-hammer`. Deck 28 x2.
  459 tests pass. Web: launch.json `m8-web`, port 5326. Waiting for the author's playtest.
- M10 done (branch `m8-hammer`): burning and frozen cards. Fire hit -> every card in hand burns
  (`Deck.PLACEHOLDER_BURN_TIME` 5 s, timer not refreshed, later draws safe; not played in time -> lost, `deck.burned`).
  Ice hit -> one random unfrozen card frozen on its own timer (`PLACEHOLDER_FREEZE_TIME` 8 s), refused while frozen
  (`PlayResult.FROZEN`). Blocked hits (Obiezione) do nothing. State in `deck.hand_state` (parallel to `hand`; reset
  it after `hand.assign`). Placeholder mobs (pen blobs, `placeholder_mob.gd`): Ember Imp (fireball), Frost Imp (ice
  shard), not in any room: F7 / F8 spawn them, `--showcase-elements` for a screenshot. Fighter API only gained:
  `element_hit`, `take_element_hit()`. 481 tests pass. Waiting for the author's playtest.
  Open: does fire melt frozen cards (now independent)? Should a burned card be replaced by a draw (now no)?
- M11 done (branch `m8-hammer`): combat tuning. Scissor combo: `PLACEHOLDER_COMBO_COOLDOWN` 0.6 s after it ends
  (spin cut done or window missed, presses ignored); the spin cut costs 1 mana (`PLACEHOLDER_COMBO_MANA`), with 0 mana
  the combo just ends; Devastazione makes it free (`Fighter.free_combos`). `Game.MAX_MANA` = 20 (shared API changed on
  purpose), regen still +1 / 2 s; mana drawn as one line, no number (`Game.regen_progress()` makes it creep up).
  Mob HP x2 (mini-busts still one hit). Every Law / History room now has 5 mobs (40 total). Fighter API only gained:
  `free_combos`, `combo_cooldown_left()`. 489 tests pass. Waiting for the author's playtest.
- NPC Headset Chick (`scripts/npc/headset_chick.gd`, sketch 11, `bash tools/bake_mobs.sh npc`): Law floor, end of the
  corridor by the stairs up (`"npcs"` in `level_data.gd`). Solid, not an enemy, idle loop only. Fighter close + E / pad
  Select (`fighter_interact`) -> bubble "ascolto la musica". Bobs straight up and down once per second (game-side; the bake freezes the sketch's sway, squash and nod; shadow stays). 502 tests pass. Not committed; waiting for the author's playtest.
- Card drawing (author's rule): playing a card draws nothing; B buys a card with Y / Up arrow / click the deck pile
  (bottom right) for 10% of `Game.MAX_MANA` (`Deck.draw_cost()`, `PLACEHOLDER_DRAW_COST_FRACTION`, now 2). Hand max 5
  (`Deck.MAX_HAND`; Greed and Appello stop there too). Start hand still 4. 512 tests pass. Not committed; waiting for
  the author's playtest.
- NPC Proud Mom ("proud" is only a name, not her behaviour; `scripts/npc/proud_mom.gd`, sketch 19, npc bake):
  seen from behind and a little to the side, face never visible; idle loop: slow breath, sigh, head lean, hair strand
  and handbag sway. History floor, Statue Gallery, bottom-right corner (tile 50,33), facing a window drawn on the east
  wall (floor `"windows"` in `level_data.gd`, `FloorView._draw_window()`). Solid. Interact -> "Mia figlia non c'è più.",
  again -> "A me non è mai importato dei voti.", again -> "Volevo solo che fosse felice.", again -> closes (same
  rules as the Bidello). `--floor=2 --showcase-mom` for a screenshot. 544 tests pass. Committed as `N2` on `m8-hammer`
  (2026-10-31, not merged into main); waiting for the author's playtest.
- NPC Bidello (`scripts/npc/bidello.gd`, sketch 16 A, baked with the npc bake): History floor corridor, walks
  tiles x 6..48 and back sweeping (solid like the chick: all NPCs solid for now; waits if the fighter is in his way;
  mirrored going left). Interact -> "ho lasciato la scuola in seconda media,", interact again -> "ma sono sempre stato
  una persona molto curiosa.", again -> closes (each line 5 s if untouched; stands still while talking;
  `SpeechBubble.say()` gained an optional time and multi-line text). `--floor=2 --showcase-bidello` for a screenshot. 530 tests pass.
  Not committed; waiting for the author's playtest.
- Sound plan (author OK, sounds made in code, no files): S1 sound system, S2 fighter + cards, S3 mobs + NPCs + rooms.
  S1 done (branch `sfx`, from `m8-hammer`): autoload `Sfx` (`scripts/core/sfx.gd`) builds 14 sounds in code at start
  (snip, swish, whoosh, thud, hit, pop, blip, flip, crumple, tear, scribble, ding, chime, buzz), `Sfx.play(name)`,
  all on the Master bus (only bus; still muted at 30% at start). Keys: M on/off, - / = volume (0.1% .. 100%), F9 sound
  board. Dial drawn top right. 561 tests pass. Waiting for the author's playtest.
  S2 done: fighter + card sounds. `Sfx._hook` gives sounds to objects as they appear (node_added, by class name,
  through their own signals): Fighter snip / spin / hit-tear / dash / roll / damage / block / fire / ice / death,
  Hammer slam / throw / catch (new signal `caught`), ThrownHammer landing (new signal `landed`), PaperBallGun shot,
  QuakeRing, ShadowBall, VerdictStamp. Cards (`card_hand_ui.gd`): played = flip + `Sfx.CARD_SOUNDS[id]` (every card
  has one), refused = buzz, bought = flip, burned away = crumple. Mana regen is silent. 583 tests pass. Waiting for the author's playtest.
  S3 done: mob, NPC and room sounds. `Mob` gained signals `hurt`, `acted(event)` (each loop attack event; Paper Hole
  got event `tear_open` for its sound only); `Sfx.MOB_SOUNDS` maps "mob_id:event" -> sound, hurt = hit, death =
  crumple. MiniBust `smashed` = pop. `SpeechBubble.spoke` = blip (mobs, NPCs, Mudino). Dungeon: room locks = thud,
  room cleared = chime, respawn = chime; stairs (`FloorView.stairs_entered`) = page flip. NPCs have no idle sounds.
  603 tests pass. Waiting for the author's playtest.
- Next: M9 followers + stress (PAUSE, needs design: stress and confidence bars). Principio / Ingiustizia still ⚠.
  Open questions: boss, bubble language, empty deck.
- Scissor combo 20% faster (`PLACEHOLDER_COMBO_SPEED` 1.2 divides snip, spin and combo cooldown times; combo window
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
