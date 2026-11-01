#!/usr/bin/env bash
# Bakes the small sprites that had no art (sketches 20, 22) into PNG frames under assets/sprites/<name>/.
# Mudino: one 4 s trot loop -> 48 frames (12 fps) at half size. Gear (sword, boots, dummy): one still each.
# The paper background, title and speech bubble are hidden. Then run tools/crop_frames.gd in Godot
# (crops the frames, writes meta.json with the anchor) and `$G --headless --path . --import`.
# Usage: bash tools/bake_sprites.sh   (from the project folder)
set -e
cd "$(dirname "$0")/.."
export BAKE_SCALE=0.5
TIMES=$(node -e 'console.log(Array.from({length: 48}, (_, i) => (i / 12).toFixed(4)).join(","))')
BG='svg > rect, svg > line, svg > path, svg > g[stroke="#a8c4e6"], svg > g[font-family], .bubble, svg > ellipse'
rm -rf assets/sprites
node tools/bake_svg_frames.mjs sketches/20-mudino.svg assets/sprites/mudino "$TIMES" "$BG" ""
for part in sword boots dummy; do
  node tools/bake_svg_frames.mjs sketches/22-gear.svg "assets/sprites/$part" 0 "$BG" \
    "* { visibility: hidden; } .$part, .$part * { visibility: visible; }"
done
