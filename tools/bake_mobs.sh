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

# NPCs (bash tools/bake_mobs.sh npc = only these): idle loop with its music notes and the tiny chick's swing.
# The chick's own sway, squash and nod are frozen and there is no shadow: the game bobs it (headset_chick.gd).
bake_npcs() {
  rm -rf assets/mobs/headset_chick
  node tools/bake_svg_frames.mjs sketches/11-headset-chick.svg assets/mobs/headset_chick "$TIMES" "$BG, .walk > ellipse" \
    ".sway, .bob, .nod { animation: none !important; }"
  # Bidello: sweep, rock and dust stay baked in; the game walks him and draws his shadow (bidello.gd).
  rm -rf assets/mobs/bidello
  node tools/bake_svg_frames.mjs sketches/16-bidello-a-sweeper.svg assets/mobs/bidello "$TIMES" "$BG, svg > ellipse" ""
  # Proud Mom: breath, head lean, strand and handbag stay baked in; the game draws her shadow (proud_mom.gd).
  rm -rf assets/mobs/proud_mom
  node tools/bake_svg_frames.mjs sketches/19-proud-mom.svg assets/mobs/proud_mom "$TIMES" "$BG, .walk > ellipse" ""
}
if [ "$1" = "npc" ]; then bake_npcs; exit 0; fi

if [ "$1" != "history" ]; then
rm -rf assets/mobs
node tools/bake_svg_frames.mjs sketches/01-goblin-judges.svg assets/mobs/goblin_judges "$TIMES" "$BG, .shot" "$FREEZE"
node tools/bake_svg_frames.mjs sketches/01-goblin-judges.svg assets/mobs/objection_shot 1.6 "$BG" "$ONLY_SHOT"
node tools/bake_svg_frames.mjs sketches/02-floating-gavel.svg assets/mobs/floating_gavel "$TIMES" "$BG" "$FREEZE"
node tools/bake_svg_frames.mjs sketches/03-paper-hole.svg assets/mobs/paper_hole "$TIMES" "$BG, svg > g[fill=\"#fffdf6\"], .trail" "$FREEZE"
node tools/bake_svg_frames.mjs sketches/04-appeal-ghost.svg assets/mobs/appeal_ghost "$TIMES" "$BG, .p" "$FREEZE"
node tools/bake_svg_frames.mjs sketches/04-appeal-ghost.svg assets/mobs/legal_paper 0 "$BG" "$ONLY_PAPER"
fi

# History floor (bash tools/bake_mobs.sh history = only these). The game moves the mobs, draws the
# graphite line, the Foot Monster's hops/leap/shadow/crack and the erased patch itself.
HFREEZE='.run, .mx, .my, .move, .walk { animation: none !important; }'
STILL='{ animation: none !important; opacity: 1 !important; }'
rm -rf assets/mobs/{pencil_knight,foot_monster,spinning_globe,continent_chunk,tombstone,skeleton_hand,revisionist,emperor_bust,mini_bust}
node tools/bake_svg_frames.mjs sketches/05-pencil-knight.svg assets/mobs/pencil_knight "$TIMES" "$BG" "$HFREEZE"
node tools/bake_svg_frames.mjs sketches/06-foot-monster.svg assets/mobs/foot_monster "$TIMES" "$BG, .shadow, .crack" "$HFREEZE"
node tools/bake_svg_frames.mjs sketches/07-spinning-globe.svg assets/mobs/spinning_globe "$TIMES" "$BG, .chunk" "$HFREEZE"
node tools/bake_svg_frames.mjs sketches/07-spinning-globe.svg assets/mobs/continent_chunk 0 "$BG, .tilt, .c2, .move > ellipse" ".chunk $STILL"
node tools/bake_svg_frames.mjs sketches/08-tombstone.svg assets/mobs/tombstone "$TIMES" "$BG, .h, .m" "$HFREEZE"
node tools/bake_svg_frames.mjs sketches/08-tombstone.svg assets/mobs/skeleton_hand 0 "$BG, .walk > ellipse, .stone, .dust, .h2, .h3, .m2, .m3" ".h, .m $STILL"
node tools/bake_svg_frames.mjs sketches/09-revisionist.svg assets/mobs/revisionist "$TIMES" "$BG, svg > g[mask], .crumbs" "$HFREEZE"
node tools/bake_svg_frames.mjs sketches/10-emperor-bust.svg assets/mobs/emperor_bust "$TIMES" "$BG, .mini" "$HFREEZE"
node tools/bake_svg_frames.mjs sketches/10-emperor-bust.svg assets/mobs/mini_bust 0 "$BG, .walk > ellipse, .boss, .mini2, .smoke" ".walk, .minirun { animation: none !important; } .mini $STILL"
if [ "$1" != "history" ]; then bake_npcs; fi
