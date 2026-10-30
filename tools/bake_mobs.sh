#!/usr/bin/env bash
# Bakes the Law mob sketches (sketches/0N-*.svg) into PNG frames under assets/mobs/<mob>/.
# Each sketch is one 4 s attack loop -> 48 frames (12 fps) at half size. The paper background, title,
# ground line and speech bubble are hidden (the game draws its own bubble), and the sideways drift is
# frozen (the game moves the mob). Projectiles are baked on their own as one still frame.
# Then run tools/crop_frames.gd in Godot to crop the frames and write meta.json (anchor point).
# Usage: bash tools/bake_mobs.sh   (from the project folder)
set -e
cd "$(dirname "$0")/.."
export BAKE_SCALE=0.5
TIMES=$(node -e 'console.log(Array.from({length: 48}, (_, i) => (i / 12).toFixed(4)).join(","))')
BG='svg > rect, svg > line, svg > path, svg > g[stroke="#a8c4e6"], svg > g[font-family], .bubble'
FREEZE='.drift, .slide, .float { animation: none !important; }'
ONLY_SHOT='* { visibility: hidden; } .shot, .shot * { visibility: visible; } .shot { animation: none !important; opacity: 1 !important; }'
ONLY_PAPER='* { visibility: hidden; } .p, #sheet, #sheet * { visibility: visible; } .p { animation: none !important; opacity: 1 !important; }'

rm -rf assets/mobs
node tools/bake_svg_frames.mjs sketches/01-goblin-judges.svg assets/mobs/goblin_judges "$TIMES" "$BG, .shot" "$FREEZE"
node tools/bake_svg_frames.mjs sketches/01-goblin-judges.svg assets/mobs/objection_shot 1.6 "$BG" "$ONLY_SHOT"
node tools/bake_svg_frames.mjs sketches/02-floating-gavel.svg assets/mobs/floating_gavel "$TIMES" "$BG" "$FREEZE"
node tools/bake_svg_frames.mjs sketches/03-paper-hole.svg assets/mobs/paper_hole "$TIMES" "$BG, svg > g[fill=\"#fffdf6\"], .trail" "$FREEZE"
node tools/bake_svg_frames.mjs sketches/04-appeal-ghost.svg assets/mobs/appeal_ghost "$TIMES" "$BG, .p" "$FREEZE"
node tools/bake_svg_frames.mjs sketches/04-appeal-ghost.svg assets/mobs/legal_paper 0 "$BG" "$ONLY_PAPER"
