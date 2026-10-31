#!/usr/bin/env bash
# Bakes the Book Golem sketch (sketches/11-book-golem.svg) into PNG frames under assets/mobs/book_golem/<set>/:
#   idle     = the sketch's 0-1.42 s (hover, swirling tornado, orbiting pages; loops)
#   cast     = the sketch's 1.6-2.6 s (arm swings up, fire in the fist, book and eye flare)
#   teleport = the sketch's 2.8-3.72 s (collapses into a whirl of pages; play backwards to reappear)
# The paper and title are hidden. Then run tools/crop_frames.gd in Godot (anchor = the tornado tip).
# Usage: bash tools/bake_boss.sh   (from the project folder)
set -e
cd "$(dirname "$0")/.."
export BAKE_SCALE=0.5
SVG=sketches/11-book-golem.svg
OUT=assets/mobs/book_golem
step() { node -e "console.log(Array.from({length: $1}, (_, i) => ($2 + i / 12).toFixed(4)).join(','))"; }
BG='svg > rect, svg > line, svg > path, svg > g[stroke="#a8c4e6"], svg > g[font-family]'

rm -rf "$OUT"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/idle" "$(step 18 0)" "$BG"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/cast" "$(step 13 1.6)" "$BG"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/teleport" "$(step 12 2.8)" "$BG"
