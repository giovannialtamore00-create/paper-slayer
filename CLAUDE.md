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
- Balance numbers are `PLACEHOLDER_*` constants.

## Status
- Base setup done: project, 2-player input map (`scripts/core/input_setup.gd`), paper test arena, fighter stub with stat API, shared mana (10), tests, web export.
- Next (card-system): card interaction (deck, hand, mana cost, 8 test cards). Waiting for the other session's enemies on main.
