# PAPER SLAYER

2-player asymmetric co-op on paper: A = hack and slash fighter, B = roguelike card player. Godot 4.6.3, GDScript.

## Docs (read only what the task needs)
- `PAPER_SLAYER_DESIGN.md`: what the author decided. Read before any gameplay work.
- `PAPER_SLAYER_ARCHITECTURE.md`: stack, build order, art pipeline.
- `PAPER_SLAYER_OPEN_QUESTIONS.md`: undecided points; do not build on ⚠ items.

## Commands
- Godot: `C:/Users/giova/Downloads/Godot_v4.6.3-stable_win64.exe/Godot_v4.6.3-stable_win64_console.exe` (= `$G`)
- Tests (headless, fast, no sound): `$G --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd`
- Screenshot: `$G --path . --windowed --resolution 1280x720 -- --shot=<abs path>.png`
- Web build: `$G --headless --path . --export-release "Web" build/web/index.html`, then serve `build/web` (card branch: port 5321)

## Rules
- Sound muted by default, volume 30% (`scripts/core/game.gd`). Never unmute in tests.
- Two branches in parallel: `card-system` (Player B: deck, hand, mana, cards) and the fighter branch (Player A, enemies).
  Shared contract: `Fighter` public API in `scripts/fighter/fighter.gd` and `Game` mana API. Change them only on purpose and say so.
  Enemies join group `"enemies"` and have `take_damage(amount)` (Palla ombra hits them). Fighter gives cards with `deck.add_card(id)`.
- Balance numbers are `PLACEHOLDER_*` constants.

## Status
- Base setup done: project, 2-player input map (`scripts/core/input_setup.gd`), paper test arena, fighter stub with stat API, shared mana (10), tests, web export.
- M1 card system done (`scripts/cards/`): deck of 16 (2x 8 test cards), 4 drawn at start, +1 after each play, shared mana 10
  (+1 every 2 s), mana checked at activation (fails -> card stays in hand). Cards: Heal, Rage, Shield, Greed, Gummy Sword,
  Fast Boost, Palla ombra (Triangle/K, 10 s), Anatrasportele (drag/aim to teleport). Debug F1/F2/F3 stand in for the fighter.
  50 headless tests pass. Waiting for the author's playtest.
- Next: merge with the fighter branch (real fighter + 10 enemies); open questions for card side: hand size limit, empty deck.
- Card UI (branch `card-ui`): chosen frame A + default icons saved in `sketches/card-template.html` (heal 3, rage 5, shield 3, greed 3, sword 1, boots 3, palla 1, anatrasp 1); `sketches/cards-ui.html` keeps all variants. In the game: `assets/cards/<id>.png` (art, no text; re-export with `exportCards(url)` in the template page) drawn by `card_hand_ui.gd`, which adds cost number, name and description. 58 headless tests pass. Waiting for the author's playtest. Open: handwriting font file for in-game text (default font now); text is small at 130 px card width.
- Branch `card-ui-new-cards`: 5 new cards (Mudino, Devastazione, Rilassamento, Pioggia graffette, Rotolata) have art + UI only (`CardLibrary.NEW_CARDS`, no effect, not in the deck; F4 or `--showcase` puts them in hand). Card layout: wide short picture, bigger description text (21). Rule: no eyes in icons; concepts use the chunky stickman. Next: build their effects (see `PAPER_SLAYER_CARDS.md` on main); old cards Rage/Greed/Anatrasportele icons still have eyes (author to decide).
