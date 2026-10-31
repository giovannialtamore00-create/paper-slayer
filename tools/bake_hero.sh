#!/usr/bin/env bash
# Bakes the hero sketch (sketches/hero-a2-pigtails.svg) into PNG frames under assets/hero/pigtails/<set>/:
#   idle   = the sketch's 0-0.88 s (small hop, blinking)
#   walk   = rest pose with the legs swung by an added walk cycle (the sketch has no walk)
#   attack = the sketch's 1.0-1.5 s (arm thrust + open-SNIP), shown over one swing in the game
# The paper, title, lunge speed lines and SNIP burst are hidden (the game draws its own cut trails); the
# sideways lunge (.move) is frozen (the game moves the fighter). Then run tools/crop_frames.gd in Godot.
# Usage: bash tools/bake_hero.sh   (from the project folder)
set -e
cd "$(dirname "$0")/.."
export BAKE_SCALE=0.5
SVG=sketches/hero-a2-pigtails.svg
OUT=assets/hero/pigtails
step() { node -e "console.log(Array.from({length: $1}, (_, i) => ($2 + i / 12).toFixed(4)).join(','))"; }
# Also hidden: the paper-doll cut-out behind her and its drop shadow (mobs and NPCs have neither).
BG='svg > rect, svg > line, svg > path, svg > g[stroke="#a8c4e6"], svg > g[font-family], .speed, .snip,
  g[stroke="#fffdf6"][stroke-width="16"]'
NOPAPER='g[filter="url(#drop)"] { filter: none !important; }'
FREEZE="$NOPAPER"' .move { animation: none !important; }'
REST="$NOPAPER"' .move, .body { animation: none !important; } .arm { animation: none !important; transform: rotate(-60deg); }
  .bladeTop { animation: none !important; transform: rotate(-3deg); } .bladeBot { animation: none !important; transform: rotate(3deg); }'
WALK='.legF { animation: wF .5s linear infinite !important; } .legB { animation: wB .5s linear infinite !important; }
  @keyframes wF { 0%,100% { transform: rotate(-22deg); } 50% { transform: rotate(22deg); } }
  @keyframes wB { 0%,100% { transform: rotate(22deg); } 50% { transform: rotate(-22deg); } }'

rm -rf "$OUT"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/idle" "$(step 11 0)" "$BG" "$FREEZE"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/walk" "$(step 6 0)" "$BG" "$REST $WALK"
node tools/bake_svg_frames.mjs "$SVG" "$OUT/attack" "$(step 7 1.0)" "$BG" "$FREEZE"
