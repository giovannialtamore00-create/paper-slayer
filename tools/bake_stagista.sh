#!/usr/bin/env bash
# Bakes the Stagista sketch (sketches/20-stagista.svg) into PNG frames under assets/mobs/stagista/<set>/:
#   idle = the sketch's 4 s loop (breath, wobbling paper stack, sweat drop), 48 frames
#   walk = the same with the legs swung by an added walk cycle, 6 frames (0.5 s)
# Paper, title, ground line and shadow are hidden (the game draws her shadow). Then run tools/crop_frames.gd.
# Usage: bash tools/bake_stagista.sh   (from the project folder)
set -e
cd "$(dirname "$0")/.."
export BAKE_SCALE=0.5
SVG=sketches/20-stagista.svg
OUT=assets/mobs/stagista
step() { node -e "console.log(Array.from({length: $1}, (_, i) => ($2 + i / 12).toFixed(4)).join(','))"; }
BG='svg > rect, svg > line, svg > path, svg > g[stroke="#a8c4e6"], svg > g[font-family], .shadow'
WALK='.legF { animation: wF .5s linear infinite !important; } .legB { animation: wB .5s linear infinite !important; }
  @keyframes wF { 0%,100% { transform: rotate(-20deg); } 50% { transform: rotate(20deg); } }
  @keyframes wB { 0%,100% { transform: rotate(20deg); } 50% { transform: rotate(-20deg); } }'

rm -rf "$OUT"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/idle" "$(step 48 0)" "$BG" ""
node tools/bake_svg_frames.mjs "$SVG" "$OUT/walk" "$(step 6 0)" "$BG" "$WALK"
