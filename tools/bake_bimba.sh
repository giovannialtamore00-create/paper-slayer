#!/usr/bin/env bash
# Bakes the Act II hero sketch (sketches/act2/K15-bimba-pigtails.svg) into PNG frames under assets/hero/bimba/<set>/:
#   idle   = the sketch's first two little hops (0-0.64 s)
#   walk   = rest pose with the legs swung by an added walk cycle (the sketch has none)
#   attack = the sketch's first crayon swipe (1.30-1.68 s), shown over one swing in the game
# The paper, title, ground line, crayon trails, drop shadow and ground shadow are hidden (the game draws its own
# scribbles). Then run tools/crop_frames.gd in Godot.
# Usage: bash tools/bake_bimba.sh   (from the project folder)
set -e
cd "$(dirname "$0")/.."
export BAKE_SCALE=0.5
SVG=sketches/act2/K15-bimba-pigtails.svg
OUT=assets/hero/bimba
times() { node -e "console.log(Array.from({length: $1}, (_, i) => ($2 + i * $3).toFixed(4)).join(','))"; }
BG='svg > rect, svg > line, svg > path, svg > g[font-family], svg > g[stroke="#d6443a"], svg > g > ellipse'
NOPAPER='g[filter="url(#drop)"] { filter: none !important; } .spin { animation: none !important; }'
REST="$NOPAPER"' .body { animation: none !important; } .arm { animation: none !important; transform: rotate(20deg); }'
WALK='.legF, .legB { transform-box: view-box; transform-origin: 0 0; }
  .legF { animation: wF .5s linear infinite !important; } .legB { animation: wB .5s linear infinite !important; }
  @keyframes wF { 0%,100% { transform: rotate(-28deg); } 50% { transform: rotate(28deg); } }
  @keyframes wB { 0%,100% { transform: rotate(28deg); } 50% { transform: rotate(-28deg); } }'

rm -rf "$OUT"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/idle" "$(times 8 0 0.08)" "$BG" "$NOPAPER"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/walk" "$(times 6 0 0.0833)" "$BG" "$REST $WALK"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/attack" "$(times 7 1.30 0.063)" "$BG" "$NOPAPER"
