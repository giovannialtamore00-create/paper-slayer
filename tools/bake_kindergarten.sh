#!/usr/bin/env bash
# Bakes the Act II kindergarten mob sketches (sketches/act2/K01-K13) into PNG frames under assets/mobs/<mob>/.
# Same rules as tools/bake_mobs.sh: each sketch is one 4 s loop -> 48 frames (12 fps) at half size; paper,
# title, ground, room scenery and the speech bubble are hidden (the game draws its own bubble); the mob's
# travel across the sketch is frozen (the game moves the mob). Projectiles / props are baked on their own
# as one still frame. Then run tools/crop_frames.gd in Godot (crop + meta.json) and --import.
# Usage: bash tools/bake_kindergarten.sh [set names]   (from the project folder; no names = all 20 sets, ~7 min)
set -e
cd "$(dirname "$0")/.."
export BAKE_SCALE=0.5
TIMES=$(node -e 'console.log(Array.from({length: 48}, (_, i) => (i / 12).toFixed(4)).join(","))')
K=sketches/act2
BG='svg > rect, svg > line, svg > path, svg > ellipse, svg > g[font-family], .bubble'
STILL='{ animation: none !important; opacity: 1 !important; }'
ONLY() { echo "* { visibility: hidden; } $1, $1 * { visibility: visible; } $1 $STILL"; }
WANT=" $* "
# Bakes one set (old frames deleted first). With names on the command line, only those sets are baked.
bake() {
  local id=${2##*/}
  if [ "$WANT" != "  " ] && [[ "$WANT" != *" $id "* ]]; then return; fi
  rm -rf "$2"
  node tools/bake_svg_frames.mjs "$@"
}

# K01-K07 indoor
bake $K/K01-macchinina-a-carica.svg assets/mobs/wind_up_car "$TIMES" "$BG" ".drive { animation: none !important; }"
bake $K/K02-torre-di-mattoncini.svg assets/mobs/block_tower "$TIMES" "$BG" ""
bake $K/K03-peluche-scucito.svg assets/mobs/torn_teddy "$TIMES" "$BG" ".lunge { animation: none !important; }"
bake $K/K04-paperella-di-gomma.svg assets/mobs/rubber_duck "$TIMES" "$BG, .drops, .card" ".recoil { animation: none !important; }"
bake $K/K05-flacone-delle-bolle.svg assets/mobs/bubble_bottle "$TIMES" "$BG, .bub" ""
bake $K/K05-flacone-delle-bolle.svg assets/mobs/soap_bubble 0 "$BG" "$(ONLY '.bub:first-child')"
bake $K/K06-colla-vinilica.svg assets/mobs/glue_bottle "$TIMES" "$BG, .puddle" ""
bake $K/K06-colla-vinilica.svg assets/mobs/glue_puddle 0 "$BG" "$(ONLY '.puddle')"
bake $K/K07-plastilina.svg assets/mobs/play_dough "$TIMES" "$BG, .halfL, .halfR, .bonk" \
  ".slide { animation: none !important; } .whole $STILL"
bake $K/K07-plastilina.svg assets/mobs/dough_half 0 "$BG, .whole, .bump, .bonk, .halfR" \
  ".slide { animation: none !important; } .halfL $STILL"

# K08-K12 playground. Lombrichi: one worm in the first hole (the game picks the hole); holes are their own prop.
bake $K/K08-lombrichi.svg assets/mobs/worms "$TIMES" "$BG, svg > g[stroke], svg > g[clip-path] > g:not(:first-child), .clod" ""
bake $K/K08-lombrichi.svg assets/mobs/dirt_clod 0 "$BG, svg > g[stroke], svg > g[clip-path] > g:not(:first-child), #worm > :not(.clod)" \
  ".pop { animation: none !important; transform: none !important; } .clod $STILL"
bake $K/K08-lombrichi.svg assets/mobs/worm_hole 0 "$BG" "* { visibility: hidden; } svg > g[stroke=\"#1f1d24\"] > ellipse:first-of-type { visibility: visible; }"
bake $K/K09-lombricone.svg assets/mobs/big_worm "$TIMES" "$BG, .newface" \
  ".crawl, .back { animation: none !important; } .front { animation: lunge 4s ease-out infinite !important; }
   @keyframes lunge { 0%,26% { transform: translate(0,0); } 32% { transform: translate(-10px,-14px); } 38% { transform: translate(40px,0); } 52%,100% { transform: translate(0,0); } }"
bake $K/K10-lumaca.svg assets/mobs/snail "$TIMES" "$BG" ".travel { animation: none !important; }"
bake $K/K11-soffione.svg assets/mobs/dandelion "$TIMES" "$BG, .seed" ""
bake $K/K11-soffione.svg assets/mobs/seed 0 "$BG, svg > g[transform=\"translate(170 332)\"], .seed:not(:first-child)" ".seed $STILL"
bake $K/K12-secchiello.svg assets/mobs/sand_bucket "$TIMES" "$BG, svg > g[transform=\"translate(380 333)\"], svg > g[fill=\"#b8963e\"], .sand" \
  ".hop { animation: none !important; }"
bake $K/K12-secchiello.svg assets/mobs/sand_castle 0 "$BG" "$(ONLY '.castle')"

# K13 Sala Giochi. The card on the floor and the stolen loot are drawn by the game.
bake $K/K13-baule-mio-mio.svg assets/mobs/toy_chest "$TIMES" "$BG, svg > g[transform=\"translate(460 284) rotate(-8)\"], .loot" ""
