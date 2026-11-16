# PAPER SLASHERS: ACT II plan (L'Asilo, the kindergarten)

Status: plan written 2026-11-07 by Claude from the author's brief, reworked 2026-11-13 for the author's brief 2
(forget your cards, 13 found cards, cafeteria + big playground, birthday party instead of a boss, Act III stub);
A0-A7 built (section 8). Branch `act-2`, folder
`C:/Users/giova/Papers Slayers-branches/Papers Slayers-act2` (from main 4fde6a4).
Sketches: `sketches/act2/index.html` (K01-K15, 4 s loops). All numbers are `PLACEHOLDER_*`.
**Author's brief** (decided): exit door opens only after the boss; Proud Mom moves outside; her 3 lines -> black
screen -> "Lascia che ti racconti" -> kids playing far away -> ACT II. Kindergarten level with the same principles,
new cards and mobs, all toys allowed, worms as a mob, areas incl. toilet, garden, sandbox, road mat with cars.
Mini boss that steals cards / toys / weapons saying "mio mio". Scissors taken away (too sharp) with a pop-up "take
this instead" + a kid-friendly weapon. Hero becomes a little-girl version of herself, no graduation gown or theme.
The author makes the NPCs: leave NPC spots empty. Everything else below is Claude's proposal (author may change it).
**Author's brief 2 (2026-11-13, decided, replaces older text where they differ):**
- Act II starts with a "you forget your cards" segment: B keeps only 1 Law or History card "to remember"; the deck
  becomes the generic starter cards only.
- 10 new cards to find in Act II, followers included (can be toys like plushies).
- Each mob has a vignette (speech bubble) with something it says.
- Map = kindergarten rooms incl. cafeteria, toilet, nap room, playroom, and most of all the playground: the biggest
  area, with sub-areas.
- No final boss. The act ends with a birthday party in the entrance hall (empty at the start): every mob you fought
  is there with birthday hats or similar, confetti, tables with food, a big cake in the centre. Final sequence: a
  dialogue (author writes it), interact with the cake to "make a wish" (shown on a narration panel), blow the
  candles, screen goes black, more narration (author writes it), then ACT III starts: primary school (nothing to
  build there for now).
- Everything already designed (mobs K01-K13 etc.) goes into a playable Act II.
**Author's answers (2026-11-13, decided):**
- Capriccio, Pisolino and the sword come back: the sword is "Spada di Gomma" (not Gommapiuma) and replaces the old
  Gummy Sword card. Act II cards are now 13.
- Baule Mio-Mio stays, as a normal enemy (not a mini boss).
- All Act II mobs get a bit stronger, so each one feels like a mini boss.
- To do (not built yet): add History cards to Act I.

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
  Loops under the act break and plays softly in the Act II playground. Muted by default like every sound.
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
- **Forgetting the cards** (built in A3; `scripts/story/forget_cards.gd`, runs right after the act title, still in
  the Act I scene, before level 2 loads; game stopped, online: both see it, only B chooses).
  Author's rule (2026-11-14): "out of his deck only starter cards and generic cards remain and he must choose one
  of the specific Act 1 cards to keep".
  1. "Hai dimenticato le tue carte..." / "You forgot your cards..." (placeholder text). Every card B owns (deck,
     hand, played) is shown as a frame-A card; the Act I cards fade to blank paper one by one, the generic stay.
  2. "Ne ricordi solo una." / "You remember only one.": the Act I cards B owned, one of each, in a row. B picks 1
     (left / right + play, or click). No timer. B owns none -> the whole panel is skipped.
  3. New deck = every generic card B owned (not reset to the starter 12: generic cards found in Act I stay) + one
     copy of the remembered card, shuffled; new hand of 4; mana full.
  "Act I card" = `CardLibrary.act1_ids()`: the Law cards that are not in the starter deck (History cards join when
  they exist). Claude's default (author may change): the hammer set, the follower cards and the author's 5 cards
  count as generic and stay. Weapons, ability buttons, passives and pets are cleared (new body); stats and worn
  gear (Gummy Sword, boots) are kept. Debug / screenshot: `res://scenes/level_1.tscn -- --forget-cards`.

## 3. Level 2 layout (`scenes/level_2.tscn`, data in `scripts/level/level2_data.gd`, same format as level_data)
Same principles as Act I: rooms lock with mobs until cleared, one loot pile per room ("Mucchio di Giocattoli",
same smash rules as the Pile of Documents), gates that open when areas are cleared. Two floors joined by a door
instead of stairs. Kindergarten size: low furniture everywhere (physics layer 2, Rotolata rolls under it).
Toy piles are where most of the 13 new cards are found.

**Floor 0 "Dentro" (indoors)**
```
+------------------------------------------------------------------+
| Aula dei Colori    | Bagno               | Mensa                  |
| (art room) easels, | (toilets) tiny loos,| (cafeteria) long low   |
| low tables, paint  | sinks, puddles      | tables, benches, trays,|
| pots               |                     | serving hatch, spills  |
|----- corridor: coat hooks, cubbies, kids' drawings on the walls --|
| Ingresso         | Stanza della Nanna   | Sala Giochi            |
| (entrance hall)  | (nap room) dim, rows | (playroom) home of     |
| arrive here,     | of cots, blankets,   | Baule Mio-Mio, toy     |
| EMPTY and safe;  | mobile on the        | shelves, ball pit,     |
| front door shut; | ceiling              | road-mat rug. Door ->  |
| PARTY at the end |                      | playground             |
+------------------------------------------------------------------+
```
**Floor 1 "Il Cortile" (playground)**: the biggest area, about twice the indoor floor, one open space under the
sky split into 4 sub-areas by low fences, hedges and painted lines with gaps (a gap = a doorway, so the same lock
rule works):
- **Pista dei Tricicli**: painted road loop with zebra crossings, parked trikes, cones (road tiles).
- **Prato dei Giochi**: lawn with the slide, swings, see-saw, a big tree, worm holes.
- **Sabbiera**: big sandbox, wooden rim, toy moulds.
- **Orto**: vegetable patch, rows of lettuce, watering can, scarecrow made of a broom.
Middle: a small paved square with a drinking fountain and benches (safe, no mobs), where the playroom door arrives.

**Order**: Ingresso -> the 4 indoor rooms in any order -> Sala Giochi opens when all 4 are cleared
(`"unlock_when_cleared"`) -> Sala Giochi cleared opens the playground door -> the 4 sub-areas in any order -> all
cleared: a school bell rings and the party is ready in the Ingresso (section 6).

**New floor features** (each a tile or area type in the data, drawn in `FloorView`):
- Road mat: grey roads with dashed lines on the rug; the Macchinina only drives on them (road tiles).
- Puddles (Bagno): slippery, the fighter slides a bit after stopping (`PLACEHOLDER_SLIP`).
- Sand (Sabbiera): walk x`PLACEHOLDER_SAND_SLOW` 0.6, dash/roll normal.
- Slide (Prato): step on the ladder end -> whoosh down to the other end fast (a one-way shortcut).
- Nap room is dim (grey wash over the room, no mechanic).
- Spills (Mensa): juice puddles, same rule as the Bagno puddles (the Paperella can move on them).
- NPC spots: `"npcs": []` left empty with a comment in each room where one could stand; the author makes them.

**Mobs per room** (5 each like Act I, 45 in 9 rooms): Aula dei Colori 2 Colla, 2 Plastilina, 1 Torre;
Bagno 3 Paperella, 2 Bolle; Mensa 2 Torre, 1 Plastilina, 1 Paperella, 1 Colla; Nanna 3 Peluche, 2 Bolle;
Sala Giochi 1 Baule Mio-Mio, 2 Macchinina (they drive on the road-mat rug), 1 Torre, 1 Peluche;
Pista 3 Macchinina, 1 Torre, 1 Peluche; Prato 2 Lombrichi, 2 Soffione, 1 Lombricone;
Sabbiera 3 Secchiello, 1 Lombrichi, 1 Soffione; Orto 3 Lumaca, 1 Lombricone, 1 Lombrichi.
**All mobs are mini bosses** (author, 2026-11-13): every Act II mob is a bit stronger than an Act I mob, one
number for all, `PLACEHOLDER_ACT2_MOB_HEALTH_MULT` (health) and `PLACEHOLDER_ACT2_MOB_DAMAGE_STEP` (damage
category up by one); the author balances. Mobs per room stay 5 until the author says otherwise.

## 4. Mobs (sketches in `sketches/act2/`; bubble IT / EN, 2 s; every face system is different)
Vignette rule (author's brief 2): every mob has its line in the Bubble column, shown as a speech bubble when it
attacks (same `SpeechBubble` as Act I). At the party each guest says a friendly version when the fighter interacts.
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

## 5. Baule Mio-Mio (Sala Giochi, sketch K13): a normal enemy (author, 2026-11-13), not a mini boss
Changes from the text below: no top health bar, not `is_boss` (Campanella / Sciopero / Ordine / Sentenza / Tutti
Giù per Terra work on it), it is one of the 5 mobs of the Sala Giochi, and the playground door opens when the room
is cleared. Its steal, Capriccio, Shut and give-back rules stay.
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
  "...va bene, giochiamo insieme." / "...okay, let's share." (The playground door opens when the whole room is cleared.) Campanella/Sciopero/Ordine/
  Sentenza don't affect it (`is_boss`).
- Needs (shared contract, change on purpose): `Fighter.unequip_weapon(slot)`, `remove_ability(slot)`,
  `remove_passive()`; `Deck.take_random_from_hand()` / `give_back(id)`.

## 6. End of Act II: the birthday party (author's brief 2; no final boss)
L'Uomo Nero (sketch K14) is dropped as a boss; the sketch stays in the folder, unused.
- **Trigger**: all 4 playground sub-areas cleared -> school bell (`Sfx` ding x3) + bubble over the fighter
  "...musica?" (placeholder). Nothing else changes outside. `Game.party_ready = true` (saved in `main.progress()`).
- **The Ingresso changes** when the fighter next enters it (`scripts/story/birthday_party.gd`):
  - Decorations drawn by `FloorView`: paper bunting across the walls, balloons in the corners, a "BUON
    COMPLEANNO" banner (placeholder text), confetti falling all the time (pen-coloured paper bits, particles).
  - Tables with food along the walls (low furniture): pizza slices, crisps bowls, juice cartons, paper cups.
  - **Big cake** in the centre on a round table, candles lit (number of candles `PLACEHOLDER_CANDLES` 5).
  - **Guests**: one of each mob fought in Act II (K01-K12) + Baule Mio-Mio, standing around the cake in their
    idle loop, each with a party hat (cone hat / paper crown / party blower drawn game-side over the sprite, hat
    spot per mob in a small table; no re-bake). Not enemies: not in group "enemies", can't be hit, solid. Interact
    with a guest -> its friendly bubble (placeholder: its normal line; Mio-Mio "...giochiamo insieme.").
  - No fighting here: attacks do nothing in the party room; cards can't be played.
- **Final sequence** (inputs blocked except interact / confirm):
  1. Entering starts the **dialogue** (paper dialogue panel, confirm = next line). Text by the author:
     `PLACEHOLDER_PARTY_DIALOGUE` (array of lines, each with a speaker name), until then one line "(dialogo)".
  2. Interact with the cake -> **narration panel** "Esprimi un desiderio." + the wish text: `PLACEHOLDER_WISH`
     (author writes it).
  3. Confirm -> she blows: candles go out one by one (puff sound), everyone cheers (bubbles), confetti burst.
  4. Fade to black 1.5 s. **Narration** typed letter by letter like the act break: `PLACEHOLDER_ACT2_OUTRO`
     (author writes it; array of screens, confirm = next).
  5. "ATTO III" big + "La Scuola Elementare" under it, 2 s -> load `scenes/level_3.tscn`.
- **Act III stub**: `Game.act = 3`, `level_3.tscn` = one empty placeholder classroom, no mobs, no exit. Debug
  `--act3` starts there, `--party` starts in the decorated Ingresso. Nothing else is built for Act III.

## 7. Act II cards: 13 (`CardLibrary.KINDER_CARDS`, art in `sketches/cards.html` frame A, no eyes, chunky stickman)
Not in the deck at the start: **found** in Act II. Every toy pile gives 1 Act II card not found yet (9 rooms = 9
cards); clearing each playground sub-area drops 1 more (4 cards). A found card goes into B's deck (hand if there
is room).
Costs follow the balance rules (3..10, `PLACEHOLDER_*`); weapons have durability, buffs are limited.
| # | Card | Type | Effect |
|---|---|---|---|
| 1 | Merenda (Snack) | instant | heal `PLACEHOLDER_3`, +1 mana |
| 2 | Bacino sulla Bua (Kiss it better) | instant | heal 1, clears burned / frozen / soggy cards and glue on the fighter |
| 3 | Paletta (Sand shovel) | weapon | flings sand in a cone: hit mobs are blinded `PLACEHOLDER_2` s (wander, attacks miss) |
| 4 | Pistola ad Acqua (Water pistol) | weapon | hold: steady stream, small damage per tick, pushes; tank refills when not firing |
| 5 | Palloncino (Balloon) | ability | floats `PLACEHOLDER_3` s: ignores puddles, sand, glue, slime, holes and ground attacks; can't attack |
| 6 | Tutti Giù per Terra (All fall down) | instant | every enemy within `PLACEHOLDER_250` px falls down 2 s |
| 7 | Nascondino (Hide and seek) | 6 s | mobs can't see the fighter (they wander); the first hit out of hiding x2, she shouts "BUBUSETTETE!" |
| 8 | Orsetto (Teddy bear plush) | follower | plush teddy waddles behind her; every `PLACEHOLDER_8` s it hugs the nearest mob: held still `PLACEHOLDER_2` s. Lines "abbraccio?", "...", "ho sonno" |
| 9 | Dino di Pezza (Rag dinosaur plush) | follower | green plush dino; every `PLACEHOLDER_6` s it chomps the nearest mob for small damage. Not literate, so Ruggito fits it. Lines "GRR", "rawr", "(squeak)" |
| 10 | Amico Immaginario (Imaginary friend) | follower | dotted-outline kid, literate (Incoraggiamento works), does nothing alone. Lines "...", "lo vedo solo io", "giochiamo?" |
| 11 | Spada di Gomma (Rubber sword) | weapon | wide slow arc, low damage, big knockback; a mob knocked into a wall takes bonus damage. **Replaces the old Gummy Sword card** (`gummy_sword`, visual only): that card is removed from the game |
| 12 | Pisolino (Nap) | instant | she lies down 3 s (can't act, hits taken x2 and wake her), then full health and +`PLACEHOLDER_3` mana |
| 13 | Capriccio (Tantrum) | 8 s | every hit she takes makes her stomp: ring damage + push around her |
Followers use the `Follower` base from main (one follower at a time, a new one replaces the old).
Idea cut (not built yet, 2026-11-13, kept for later): Celo-Manca (see the top 3 deck cards, keep 1).
Baule Mio-Mio's "Capriccio" attack and the Capriccio card share a name: the mob's attack is called "Bizze" in code.

## 8. Milestones (one per session; each ends with headless tests + screenshot; commit `A<n>: <title>`)
- **A0 Bring the branch up to date.** Built (2026-11-13): `act-2` holds main + `balance` (B1-B4, starter deck).
- **A1 Front door + outside + Proud Mom moved.** Built (2026-11-13). Claude's defaults (author may change): the gate
  is on the yard's east wall with Mom beside it (same pose as by her old window), the street runs past it; you can walk
  back into the university; the door's bubble is Italian only for now.
- **A2 Act break + Act II shell.** Built (2026-11-13). Claude's defaults (author may change): Italian text only, default
  font, the deck and gear come along into Act II until A3 / A4 take them away.
- **A3 Forget your cards.** Built (2026-11-14), see section 2. Not tested online with two real games.
- **A4 Bimba + Pastellone + pop-up (PAUSE: author OKs the look).** Built (2026-11-15), see section 2. Claude's
  defaults (author may change): the pop-up shows line 1, then line 2 + the crayon after 1.2 s, and only then a button
  closes it; Italian text only; the Pastellone shoves every mob it hits 40 px; its sounds are "scribble" + "hit".
  Not tested online with two real games.
- **A5 Kindergarten layout.** Built (2026-11-15), see section 3; no mobs yet, so every room is open (a room
  without mobs counts as done). Claude's defaults (author may change): the playground door is in the Sala Giochi's
  bottom wall and arrives at the top of the playground, a path leads down to the square (a safe room, "Piazzetta");
  the front door answers "Sei ancora troppo piccola." (author's line, 2026-11-15); each sub-area has 1-2 gaps in its
  hedge; the slide runs left to right in 0.45 s; a puddle slide lasts about 70 px; toy piles still give the Act I
  reward offer until A10; worm holes come with the Lombrichi (A8); no worm holes, castles or NPCs placed.
- **A6 Mob art.** Built (2026-11-15); see Status in CLAUDE.md for the frame-set names.
- **A7 Indoor mobs** K01-K07 + bubbles + soggy cards + glue. Built (2026-11-15); see Status in CLAUDE.md. Claude's
  defaults (author may change): the Macchinina is in the Pista since A8 and comes to the Sala Giochi in A9; the Torre gets smaller with each block lost (the art has no block-by-block version), min 1 block;
  the Peluche holds until she escapes (no time limit), also freed when it is frozen, on strike, scared or beaten;
  the glue does no damage; a soap bubble pops by itself after 6 s, on walls and when its Flacone is beaten, and
  anything that hits enemies pops it (B's cards too); a Plastilina that merged back never splits again, and the
  `dough_half` still is unused (halves are the animated blob, smaller); soggy marks end on an online rejoin like
  burning / frozen ones. Bubbles are Italian only for now.
- **A8 Playground mobs** K08-K12 + bubbles + split / sprout / castle / puck rules. Built (2026-11-15); see Status
  in CLAUDE.md. The 4 areas have their 5 mobs (the Pista too: 3 Macchinina, Torre, Peluche). Claude's defaults
  (author may change): the Lombrichi's 3 holes sit around its spot, it says CUCÙ! as it pops out; a shorter
  Lombricone is the same drawing with its tail end cut away (not drawn smaller), a cut gives 4 + 2 segments, then
  2 + 2, health shared by segments, a hit by the head or on the tail end only hurts; minis are harmless but must be
  beaten to clear the area; the Lumaca's slime lasts 6 s and is left during the shell spin too, the puck slides
  0.9 s and hurts mobs only; seeds on the ground can be cut away and vanish when their Soffione is beaten, the minis
  stay and must be beaten, sand is not grass; with 3 castles standing a bucket builds no new one, castles stay
  after their bucket is beaten until the floor is rebuilt, and are not saved for an online rejoin (a rejoin
  rebuilds the area like a death, as for glue). Bubbles are Italian only. Not tested online with two real games.
- **A9 Baule Mio-Mio + Sala Giochi (PAUSE).** Normal enemy: steal order, give-back, death returns everything;
  clearing the room opens the playground door. Done when: tests cover each steal kind and the return; online rejoin
  keeps stolen items. Built (2026-11-16), see section 5 and `scripts/mobs/toy_chest.gd`. Claude's defaults (author
  may change): the grab does no damage and Obiezione blocks it; a weapon is stolen from slot 3 before slot 2, an
  ability from the last filled button; the Martellone takes its throw and Terremoto with it and brings them back;
  things come back with the uses they had left (slot filled meanwhile -> the card goes back to B: hand, or deck if
  the hand is full); the Shut ("NO!") comes right after each give-back; in a Bizze each of the 3 lid slams is a
  shockwave and the toys (8, in a ring) spill on the first; the lid slams of the sketch are only played in a Bizze;
  the slap is one hit of `Fighter.PLACEHOLDER_SLAP_DAMAGE` (1, same as the Pastellone: whole numbers) with no
  combo; stolen things stay with the chest when she dies (the new chest of the reset room holds them) and after a
  rejoin; with nothing left to steal a grab does nothing. Bubbles are Italian only. The rejoin is tested through
  `main.progress()` / `apply_progress()`, not with two real games.
- **A10 The 13 Act II cards + finding them.** Art from the template page, 3 followers on the `Follower` base, Spada
  di Gomma replaces the old Gummy Sword card, toy piles and playground clears hand them out. Done when: one test
  per card, a test that clearing the act gives all 13 once each; screenshot of the cards in frame A.
  Built (2026-11-16), see Status in CLAUDE.md. Claude's defaults (author may change): a pile gives its card however
  many hits it took; costs Merenda 3, Bacino 3, Paletta 3, Pistola 4, Palloncino 3, Tutti Giù 5, Nascondino 4,
  Orsetto 4, Dino 4, Amico 3, Spada 3, Pisolino 5, Capriccio 4; Paletta does no damage, bosses are not blinded; the
  Pistola hits every 0.4 s for 1, a burst (press to release) is 1 mana and 1 use, the tank holds 3 s; the Spada
  winds up 0.3 s, throws mobs 150 px, +2 damage on a wall; Palloncino has 5 uses and a 6 s cooldown, "ground
  attacks" = Gavel slam, Foot stomp, Secchiello slam, Tombstone hands, Paper Hole, Baule's Bizze shockwave;
  Nascondino's x2 is armed when played, the hit that uses it ends the hiding with the shout, bosses still see her;
  Capriccio's stomp is the Terremoto ring with damage 1; Pisolino: a hit wakes her and the nap is wasted (no heal,
  no mana); the Orsetto's hug and the Dino's chomp reach 260 px; a second follower card is refused while one lives
  (as on main; the plan said "replaces the old").
- **A11 Birthday party + wish + Act III stub (PAUSE: author's texts go in).** Section 6. Done when: a test clears
  the playground -> Ingresso decorated with 13 hatted guests that can't be hit -> dialogue -> cake -> wish panel ->
  candles -> black -> narration -> `level_3.tscn` with act 3 (stepped frames); screenshots of the party and each
  panel. Texts are placeholders until the author sends them.
- **A12 Sounds + web build + merge.** `Sfx.MOB_SOUNDS` / `CARD_SOUNDS` for everything new, launch.json `act2-web`
  (port 5341), merge into main after the author's playtest.
Online: every new input goes through `FighterInput` / card commands; new state (act, stolen items, castles, soggy
cards) goes into `main.progress()` for rejoin.

## 9. Open (do not build on these until the author answers)
- **To do, not built yet (author, 2026-11-13): add History cards to Act I.** None exist today (only Law cards);
  needs the author's card ideas in `PAPER_SLAYER_CARDS.md`. Until then the "remember 1 card" pick shows Law cards.
- **To do, not built yet (author, 2026-11-15): the Torre has block-by-block sketches when it shrinks.** Today the
  whole tower is just drawn smaller with each block lost (A7); it needs its own art with 3, 2 and 1 blocks
  (sketch K02), then a bake and `block_tower.gd` switching frame set per block count.
- Party guests: only the Act II mobs + Mio-Mio (plan), or the Act I mobs and the Book Golem too?
- "Remember 1 card" (A3 built): are the hammer set (Lancio, Richiamo, Terremoto) and the follower cards (Stagista,
  Ruggito, Incoraggiamento) generic (now: yes, they stay in the deck) or Act I cards (forgotten / pickable)?
- With every mob a mini boss, do rooms keep 5 mobs (plan) or fewer?
- A7 (built): should the Peluche's hug end by itself after some seconds? Should the glue hurt? Does a soap bubble
  trap her if a Peluche already holds her (now: no, it drifts through)?
- A8 (built): do the Lombricone's minis and the mini soffioni have to be beaten to clear an area (now: yes)? Does
  the Lumaca's puck hurt the fighter too (now: no)? When 3 castles stand, does the oldest crumble for a new one
  (now: no new castle)?
- A9 (built): when does the chest shut its lid (now: after each give-back)? Should a grab also hurt (now: no)?
  With nothing left to steal, should a grab do something else (now: nothing)? If she dies, do the stolen things
  come back (now: no, the chest keeps them until it is beaten)?
- A10 (built): should a new follower card replace the follower she has (now: refused, as in Act I)? Should a
  Pisolino cut short by a hit still give something (now: nothing)? The 3 followers are drawn in code: they need the
  author's sketches. Should followers come back after an online rejoin (now: no)?
- Balance note (A9): a full Pastellone combo is 3 quick hits, so every combo sets off a Bizze.
- Balance note (A8): the Sabbiera's 3 buckets leap together; standing still, their 3 slams take 9 of 10 health in
  the first 2 seconds.
- Pastellone damage (A4 built): the plan says "less than scissors", but scissors deal 1 and damage is whole numbers,
  so `PLACEHOLDER_CRAYON_DAMAGE` is 1 too (same as scissors) until the author sets the numbers.
- The starter deck list is still Claude's placeholder from balance B4 (Panino x2, Rage x2, Shield x2, Greed, Fast
  Boost, Rotolata, Palla ombra, Martellone, Palline di carta).
- Who speaks in the party dialogue (an NPC the author makes, the mobs, a narrator)? Needed to place them in the room.
- Which bubble language the game shows (both are kept, as in Act I).
- Author's texts still to come: party dialogue, the wish, the black-screen narration.
