# PAPER SLASHERS: ACT II plan (L'Asilo, the kindergarten)

Status: plan written 2026-11-07 by Claude from the author's brief; nothing built yet. Branch `act-2`, folder
`C:/Users/giova/Papers Slayers-branches/Papers Slayers-act2` (from main 4fde6a4).
Sketches: `sketches/act2/index.html` (K01-K15, 4 s loops). All numbers are `PLACEHOLDER_*`.
**Author's brief** (decided): exit door opens only after the boss; Proud Mom moves outside; her 3 lines -> black
screen -> "Lascia che ti racconti" -> kids playing far away -> ACT II. Kindergarten level with the same principles,
new cards and mobs, all toys allowed, worms as a mob, areas incl. toilet, garden, sandbox, road mat with cars.
Mini boss that steals cards / toys / weapons saying "mio mio". Scissors taken away (too sharp) with a pop-up "take
this instead" + a kid-friendly weapon. Hero becomes a little-girl version of herself, no graduation gown or theme.
The author makes the NPCs: leave NPC spots empty. Everything else below is Claude's proposal (author may change it).

## 1. End of Act I (exit and outside)
- **Front door**: new doorway in the ground-floor hall's bottom wall (centre), drawn as a big double door.
  Before the Book Golem is dead: walking into it (or interact) -> bubble on the door, 2 s:
  "Non sei pronta per uscire." / EN "You're not ready to leave." The fighter is pushed back, door stays shut.
  After the golem dies: the door swings open (chime), the doorway leads to the outside area.
- **Outside the university** ("Fuori dall'Università"): small outdoor floor: steps, two lamp posts, a bench, a gate,
  the university front drawn as a backdrop line. No mobs, no loot. Arrival point at the top of the steps.
- **Proud Mom moves here** (remove her and her window from the Statue Gallery): near the gate, still seen from
  behind, facing the street. Same 3 lines, same interact rules ("Mia figlia non c'è più." / "A me non è mai
  importato dei voti." / "Volevo solo che fosse felice."). The interact after the 3rd line starts the act break
  instead of closing.
- **Act break** (`scripts/story/act_break.gd`, a CanvasLayer over everything, inputs blocked):
  fade to black 1 s -> handwritten white text "Lascia che ti racconti..." (EN "Let me tell you a story...") types in
  letter by letter, holds 2.5 s -> kids-playing ambience fades in -> text fades -> "ATTO II" big + "L'Asilo" under
  it, 2 s -> load `scenes/level_2.tscn`. Debug: `--act2` starts straight in Act II; `--act-break` plays the break.
- **Kids playing in the distance**: `Sfx` sound "playground", made in code like the others (no files): low filtered
  noise murmur + random short high pitch-wobbling "giggle" blips + a slow swing creak every few s, all quiet.
  Loops under the act break and plays softly in the Act II garden. Muted by default like every sound.
- `Game.act` (1 or 2) so everything can ask which act it is; online rejoin progress (`main.progress()`) saves it.

## 2. Act II start: new body, no scissors
- **Hero**: "Bimba" = V1 Pigtails as a little girl (sketch `K15-bimba-pigtails.svg`): big head, short limbs, same
  brown pigtails and red bows, pink checked kindergarten smock with white collar, big red bow and a blank name tag,
  red shoes. No cap, gown, tassel or diploma. Bake like the hero (`tools/bake_hero.sh` copy -> `assets/hero/bimba/`
  idle / walk / attack). Collision and Fighter API unchanged; only the sprite set changes with `Game.act`.
- **Pop-up at the very start** (paper panel, game paused, any button closes it; online: both see it):
  "Le forbici sono troppo appuntite e pericolose!" / "Scissors are too sharp and dangerous!"
  then "Prendi questo invece." / "Take this instead." with the Pastellone drawn in the panel.
- **Pastellone** (big red wax crayon) replaces the scissors in weapon slot 1 for all of Act II. Same combo shape as
  the scissors so the controls stay the same: swipe, swipe, Scarabocchio spin (spin still costs the combo mana).
  Blunt: less damage than scissors (`PLACEHOLDER_CRAYON_DAMAGE`), more knockback; trails are red scribbles, the
  spin leaves a scribble ring that fades. It still hits loot piles. Scissors never come back in Act II.
- **What carries over** (default, author can change): B's deck and mana carry over. Equipped weapons, ability
  buttons and the passive are cleared (new body). Scissors-only cards (none yet) would be removed.

## 3. Level 2 layout (`scenes/level_2.tscn`, data in `scripts/level/level2_data.gd`, same format as level_data)
Same principles as Act I: rooms lock with mobs until cleared, one loot pile per room ("Mucchio di Giocattoli",
same smash rules as the Pile of Documents), gates that open when areas are cleared. Two floors joined by a door
instead of stairs. Kindergarten size: low furniture everywhere (physics layer 2, Rotolata rolls under it).

**Floor 0 "Dentro" (indoors)**
```
+------------------------------------------------------------------+
| Spogliatoio      | Aula dei Colori        | Bagno                 |
| arrive, cubbies, | (art room) easels,     | (toilets) tiny loos,  |
| coat hooks, safe | low tables, paint pots | sinks, puddles        |
|----- corridor: coat hooks, kids' drawings on the walls ------------|
| Tappeto delle Strade                 | Salone dei Giochi          |
| (road mat room): big rug with roads, | MINI BOSS Baule Mio-Mio,   |
| zebra crossings, little houses,      | toy shelves, ball pit.     |
| parked toy cars (low obstacles)      | door -> garden (opens when |
|                                      | Mio-Mio is beaten)         |
|---------------- Stanza della Nanna (nap room, BOSS) --------------|
|  locked until every garden room is cleared                        |
+------------------------------------------------------------------+
```
**Floor 1 "Fuori" (garden)**: Prato (lawn: slide, swings, a tree, worm holes), Sabbiera (sandbox), Orto (vegetable
patch with rows of lettuce and a watering can), fence + gate drawn around it. Back door to the play hall.

**New floor features** (each a tile or area type in the data, drawn in `FloorView`):
- Road mat: grey roads with dashed lines on the rug; the Macchinina only drives on them (road tiles).
- Puddles (Bagno): slippery, the fighter slides a bit after stopping (`PLACEHOLDER_SLIP`).
- Sand (Sabbiera): walk x`PLACEHOLDER_SAND_SLOW` 0.6, dash/roll normal.
- Slide (Prato): step on the ladder end -> whoosh down to the other end fast (a one-way shortcut).
- Nap room is dark (overlay with light holes) with 4 night-lights (see boss).
- NPC spots: `"npcs": []` left empty with a comment in each room where one could stand; the author makes them.

**Mobs per room** (5 each like Act I): Aula dei Colori 2 Colla, 2 Plastilina, 1 Torre; Bagno 3 Paperella,
2 Bolle; Tappeto 3 Macchinina, 1 Torre, 1 Peluche; Prato 2 Lombrichi, 2 Soffione, 1 Lombricone;
Sabbiera 3 Secchiello, 1 Lombrichi, 1 Soffione; Orto 3 Lumaca, 1 Lombricone, 1 Lombrichi.

## 4. Mobs (sketches in `sketches/act2/`; bubble IT / EN, 2 s; every face system is different)
| # | Mob | Look | Signature attack | Quirk | Bubble |
|---|---|---|---|---|---|
| K01 | Macchinina a Carica | red tin car, wind-up key on the roof, one headlight eye with a cross lid, grille grin | stops, key winds (3 turns, wheels spin, smoke), then zooms in a straight line down the road lane; hit = damage + push | drives only on roads; spins out at a corner/wall and is dazed `PLACEHOLDER_1.5` s (free hits) | BRUM BRUM! / VROOM VROOM! |
| K02 | Torre di Mattoncini | 4 stacked letter blocks, face on the top one: sewn-button eyes, gap-tooth grin | sways, leans back, topples flat in a straight line (red dashed warning line first), hops back up | each hit knocks one block off: shorter tower, shorter line | A, B, C... CADE! / A, B, C... TIMBER! |
| K03 | Peluche Scucito | saggy teddy, one blue button eye + one X stitch, patched ear, stuffing out of a torn seam | arms open wide (1 s tell), lunges: caught = held (rooted) and squeezed each 0.5 s; mash attack `PLACEHOLDER_5` times, or B plays any card, to escape; dash avoids | puffs of stuffing when hit | ABBRACCIONE! / BIG HUUUG! |
| K04 | Paperella di Gomma | yellow rubber duck, dot eye, smile wider than its beak | puffs up, squirts a straight water jet, recoils backwards | moves only on puddles; a hit makes 1 random card in B's hand **soggy** (`Bagnata`, +1 cost for `PLACEHOLDER_6` s; new hand state next to burned/frozen) | QUA QUA! / QUACK QUACK! |
| K05 | Flacone delle Bolle | bubble-soap bottle, red cap hat, googly eyes, wand arm | breathes in, blows 3 big slow bubbles; a bubble that touches traps the fighter `PLACEHOLDER_1.5` s (floats, can't act) | attacks/dash pop bubbles | PLOP PLOP! / BLOOP BLOOP! |
| K06 | Colla Vinilica | white glue bottle, orange nozzle hat, sleepy half-lids, glue drool | tips forward, squirts a glue arc onto where the fighter stood (shadow tell) | glue puddle: walk x0.3, no dash, `PLACEHOLDER_8` s, then dries | NON TI STACCHI PIÙ! / STUCK ON YOU! |
| K07 | Plastilina | swirled red/blue/green clay blob, finger-poke dent eyes, smushed mouth | flattens into a pancake, slides under the fighter, pops up (bump + push) | a combo finisher splits it into 2 halves (half HP, split once); halves touching for 1 s merge back | UNO, ANZI DUE! / ONE... NO, TWO! |
| K08 | Lombrichi | 3 holes; pink striped worm, tiny eyes, big smile, leaf hat | pops out of a random hole, spits a dirt clod (arc), dives, pops out elsewhere | can only be hit while out (whack-a-worm); holes get a flower when it dies | CUCÙ! / PEEKABOO! |
| K09 | Lombricone | 6-segment big worm, earnest face, bushy frown | crawls in a wave (body hurts to touch), rears and lunges head first in a line | a hit on a middle segment cuts it into 2 worms, the back half grows a new face; down to 2-segment minis that flee | ADESSO SIAMO IN DUE! / NOW THERE'S TWO OF US! |
| K10 | Lumaca | fat snail whose shell is a house (window, smoking chimney), eyes on stalks looking two ways | hides, the shell spins across the floor, bounces off walls twice, pops out | very slow; slime trail is slippery; hitting the hidden shell does no damage but knocks it like a puck into other mobs (hurts them) | CON CALMA... / NO RUSH... |
| K11 | Soffione | dandelion clock on two leaf legs, tiny face in the yellow middle | breathes in, blows a wide fan of drifting seeds (small damage each) | seeds left on grass sprout a mini soffione after `PLACEHOLDER_10` s (max 2 per mob) | ESPRIMI UN DESIDERIO! / MAKE A WISH! |
| K12 | Secchiello | upside-down red sand bucket, eyes peeking under the rim, spade arm, handle on top | shadow marks the spot, leaps, slams down, hops off: a sand castle is left there | castles are solid, 2 hits to break, max 3 per bucket: they wall the fighter in | IL MIO CASTELLO! / MY CASTLE! |

## 5. Mini boss: Baule Mio-Mio (Salone dei Giochi, sketch K13)
- Look: wooden toy chest with painted star and "A", lid = mouth hinged at the back, knot-hole eyes on the lid,
  jump-rope tongue, a scissor-lift grabber arm (toy pincer) on its side. Top health bar like the golem.
- **Grab (Arraffa)**: lid opens (tell `PLACEHOLDER_0.6` s), the arm shoots out in a straight line. Hit = steals, in
  this order: a weapon in slot 2/3 -> an ability button -> the passive -> a random card in B's hand -> the
  Pastellone itself (then the fighter only does a weak slap, `PLACEHOLDER_SLAP_DAMAGE`). Bubble "MIO! MIO!" /
  "MINE! MINE!". Stolen things circle above the chest as icons.
- **Capriccio**: after 3 hits in a short time it slams its lid repeatedly: shockwave ring + toys spill out in a ring
  (blocks and balls as projectiles).
- **Shut**: closes the lid "NO!" and can't be hurt `PLACEHOLDER_1.5` s.
- Every `PLACEHOLDER_4` hits it spits out the newest stolen thing (weapon re-equips, card returns to hand or deck).
  Half health: two grabs in a row, bubble "È TUTTO MIO!" / "IT'S ALL MINE!". Death: everything comes back, bubble
  "...va bene, giochiamo insieme." / "...okay, let's share." Then the garden door opens. Campanella/Sciopero/Ordine/
  Sentenza don't affect it (`is_boss`).
- Needs (shared contract, change on purpose): `Fighter.unequip_weapon(slot)`, `remove_ability(slot)`,
  `remove_passive()`; `Deck.take_random_from_hand()` / `give_back(id)`.

## 6. Act II boss (proposal, needs the author's OK): L'Uomo Nero (Stanza della Nanna, sketch K14)
- Nap room is dark; 4 night-lights in the corners. The fighter hits a night-light to switch it on for
  `PLACEHOLDER_10` s (then it flickers off).
- In the dark he is an ink-scribble shadow with two white eyes: can't be hurt, drifts, reaches with long arms (grab =
  dragged into the dark + damage). In a light's glow he becomes a solid paper cut-out: squints, takes x2 damage.
- Attacks: shadow hands rise under the cots in a line; "lullaby" pulses: each makes the fighter drowsy (slower),
  3 stacks = she falls asleep `PLACEHOLDER_1.5` s, a dash clears one stack; he blows out the nearest light.
- Half health: blows out a light every `PLACEHOLDER_8` s, bubble "È ORA DELLA NANNA!" / "IT'S NAP TIME!".
  Main bubble "CHI NON DORME...?" / "WHO ISN'T SLEEPING...?"; when lit "LA LUCE NO!" / "NOT THE LIGHT!".
- Death: morning light floods the room, he shrinks to a tiny scribble that hides under a cot ("...buonanotte").
  End of Act II = placeholder panel "Fine dell'Atto II" (what comes next is not designed).

## 7. Act II cards (`CardLibrary.KINDER_CARDS`, art in `sketches/cards.html` frame A, no eyes, chunky stickman)
| Card | Type | Effect |
|---|---|---|
| Merenda (Snack) | instant | heal `PLACEHOLDER_3`, +1 mana |
| Bacino sulla Bua (Kiss it better) | instant | heal 1, clears burned / frozen / soggy cards and glue / drowsy on the fighter |
| Paletta (Sand shovel) | weapon | flings sand in a cone: hit mobs are blinded `PLACEHOLDER_2` s (wander, attacks miss) |
| Pistola ad Acqua (Water pistol) | weapon | hold: steady stream, small damage per tick, pushes; puts out fire projectiles; tank refills when not firing |
| Spada di Gommapiuma (Foam sword) | weapon | wide slow arc, low damage, big knockback; a mob knocked into a wall takes bonus damage |
| Palloncino (Balloon) | ability | floats `PLACEHOLDER_3` s: ignores puddles, sand, glue, slime, holes and ground attacks; can't attack |
| Tutti Giù per Terra (All fall down) | instant | every enemy within `PLACEHOLDER_250` px falls down 2 s; bosses ignore it |
| Nascondino (Hide and seek) | 6 s | mobs can't see the fighter (they wander); the first hit out of hiding x2, she shouts "BUBUSETTETE!" |
| Pisolino (Nap) | instant | she lies down 3 s (can't act, hits taken x2 and wake her), then full health and +`PLACEHOLDER_3` mana |
| Celo-Manca (Got it, need it) | instant | B sees the top 3 deck cards, keeps 1 in hand, the others go back |
| Amico Immaginario (Imaginary friend) | follower | dotted-outline kid, literate (Incoraggiamento works); lines "...", "lo vedo solo io", "giochiamo?" |
| Capriccio (Tantrum) | 8 s | every hit she takes makes her stomp: ring damage + push around her |
New cards join the deck when Act II starts (B's deck carries over). Toy pile rewards draw from all cards.

## 8. Milestones (one per session; each ends with headless tests + screenshot; commit `A<n>: <title>`)
- **A1 Front door + outside + Proud Mom moved.** Done when: tests show the door refuses with the bubble while the
  golem lives and opens after (debug kill), the outside floor loads, Mom says her 3 lines there and is gone from the
  Statue Gallery; screenshot of the outside.
- **A2 Act break + Act II shell.** Black screen, typed text, "playground" sound (muted by default, checked at volume 0),
  "ATTO II" title, `level_2.tscn` placeholder room, `Game.act`, `--act2` / `--act-break`. Done when: a test runs Mom's
  3rd line -> break -> level 2 loaded with act 2 (stepped frames, no real-time waits); screenshot of each card.
- **A3 Bimba + Pastellone + pop-up (PAUSE: author OKs the look).** Bake K15, sprite swap by act, crayon combo,
  scissors gone, pop-up. Done when: tests show slot 1 = Pastellone in act 2, scissors in act 1, combo hits; screenshot.
- **A4 Kindergarten layout.** Both floors, all rooms, props, road mat, puddles, sand, slide, dark nap room, toy
  piles, gates. No mobs. Done when: the walk test visits every room through every door; screenshots of both floors.
- **A5 Mob art (PAUSE: author approves or redraws the K01-K12 sketches first).** Bake + crop -> `assets/mobs/`.
- **A6 Indoor mobs** K01-K07 + soggy cards + glue. Done when: each mob's signature has a test; rooms lock and clear.
- **A7 Garden mobs** K08-K12 + split / sprout / castle / puck rules. Same Done check.
- **A8 Baule Mio-Mio (PAUSE).** Steal order, give-back, death returns everything, garden door opens. Done when: tests
  cover each steal kind and the return; online rejoin keeps stolen items.
- **A9 Act II cards** (12, art from the template page). Done when: one test per card; screenshot of the hand.
- **A10 L'Uomo Nero (PAUSE: needs the author's yes on section 6 first)** + "Fine dell'Atto II" panel.
- **A11 Sounds + web build + merge.** `Sfx.MOB_SOUNDS` / `CARD_SOUNDS` for everything new, launch.json `act2-web`
  (port 5341), merge into main after the author's playtest.
Online: every new input goes through `FighterInput` / card commands; new state (act, stolen items, castles, soggy
cards) goes into `main.progress()` for rejoin.

## 9. Open (do not build on these until the author answers)
- Does Act II reuse Act I's hall/stairs feel, or should the play hall be one huge open room? (plan: rooms + door)
- Boss L'Uomo Nero and the end of Act II (section 6).
- Which bubble language the game shows (both are kept, as in Act I).
- What the hero keeps between acts (plan: deck + mana yes, equipped gear no).
