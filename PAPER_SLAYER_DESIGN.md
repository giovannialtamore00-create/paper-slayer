# PAPER SLASHERS: DESIGN

Status: v0.1. Only author-stated facts below. Anything inferred lives in PAPER_SLAYER_OPEN_QUESTIONS.md (⚠).

## Concept
2-player asymmetric co-op. Player A plays a hack-and-slash character. Player B plays a roguelike card game whose cards boost and progress A's skills and abilities in real time. The world exists on paper; everything is hand/doodle drawn.

## Pillars (in priority order)
1. **The gimmick**: asymmetric co-op, two genres driving one character.
2. **Theme/aesthetic**: a paper world, hand-drawn doodles.

## Roles
| | Player A: Slasher | Player B: Card player |
|---|---|---|
| Genre | Hack and slash | Roguelike card game |
| Controls | Movement and actions of the character | Cards, progression system, abilities (real time) |
| View | Character's view | Bigger map overview |
| Also | | Guides A |

- A controls the character. B does not move the character directly.
- B's cards boost and progress A's skills and abilities.
- B handles the progression system.
- B draws A's weapons (reference: Draw a Stickman: EPIC).

## Feel references (Player A)
- **Hades** and **Cult of the Lamb**: movement fluidity and POV.
- **Hyper Light Drifter**: movement (and environments, see Art and mechanic references).
- Fixed, angled top-down camera that follows the player.
- Snappy movement with almost no wind-up; attacks can be cancelled into a dash/roll.

## Core mechanic: scissors
- Scissors are a core mechanic **and** a weapon.
- Scissors cut pieces of paper out of the world.
- Cut pieces become **cards**.
- B can **use** or **craft** those cards.

## Platform and input
- **Controller-first**: all commands designed for controller.
- **Primary mode: local** co-op, both players on the **same screen, one shared view** (B's map overview with A inside it).
- **Also**: hosted online.

## Fighter controls (Player A, PlayStation-style names)
- **One weapon in hand** (Square / left click). The others are on her back, in a backpack (author 2026-12-28).
  A weapon card equips its weapon; played again it also levels it up. **Cambio arma** equips a random one from the back.
  Weapons never break. About 20% of offered cards are weapon cards.
- **Weapon upgrades** (author 2026-12-28): a card upgrade never equips; it applies to the weapon even while it is in the backpack.
- **Weapon traits** (author 2026-12-28): Spada di Gomma makes the enemy jelly (Gelatinoso): attack rate -10% for
  2 s, stacks to -30%. Pistola ad Acqua makes it wet (Bagnato): the same for movement speed. Paletta's sand
  blinds (Accecato): no attacks for 0.8 s, not stackable, can't be blinded again for 2.3 s. Bosses: no blinding.
- **Weapons are equally strong** (author 2026-12-28) and the player is pushed to switch often (weapon-switch power
  cards). Damage has one decimal (2.5, 1.8); mob health is decimal too. Weapon levels: about +20% each (fast weapons
  +10% damage and +10% speed, slow ones +20% damage).
- **Weapon mana** (author 2026-12-28): hammer, sword, shovel 1.5 a swing; pistol 0.75 per tick of the stream;
  scissors, Pastellone and paper balls as before (0.5, spin cut 1).
- **Hit areas** follow the enemy's size; a paper ball flies from her hand through the cursor.
- **Triangle and Circle**: abilities.
- **Dash**: X.
- **Abilities 1, 2, 3, 4** (max 4): L2 / Triangle, R2 / Circle, L1, R1.
- **Passives**: shared between the players for now. 1 slot by default, up to 3 slots.
- A passive is switched on by B with a card, but used by the fighter.

## Followers
- **Up to 2 followers at the same time** (author 2026-11-29; was one). Obtained by activating a card.
- A follower does nothing by default. It gets abilities from other cards ("powers").
- Powers for followers last **forever** (for as long as the follower exists).
- Followers have HP (half the fighter's, author 2026-11-29) and die at 0. Enemies never target them: they only take
  damage from mob bullets and attacks when they stand in the area.
- A dead follower's powers are lost.
- Powers can only be played on a valid follower (no follower, no power).
- Mudino is a follower (counts toward the 2-follower limit).
- Followers talk in speech bubbles, like mobs. Every random 15 to 60 s (PLACEHOLDER range) they say one line picked at random from their available dialogue list. Specific triggers will be added later.
- Mudino's lines: "mu", "muu", "mu mu", "muuuu", "muu mu".
- **Literate followers**: only these can use dialogue unlocked by Incoraggiamento. For now only the Stagista.
- **Gift mode**: a version of the game with extra homemade content and specific references. Chosen at the start of a match. Not the default.

## Stats and resources
- Four bars: **HP, mana, confidence, stress**. Everyone sees mana.
- **Mana** is paid automatically when the fighter uses an attack or ability that costs mana (e.g. Palla ombra fired with Triangle) or when B plays a card. It drops visibly for everyone.
- **Stress**: a bar. Rises when the fighter is hurt often, at low mana, at low confidence, and near specific enemies. Benefits and effects of stress are still being designed.
- **Confidence**: no cap, can be lost or consumed. Benefits still being designed.
- **Killer**: the fighter is always the killer, except for effects the card triggers alone (e.g. Pioggia graffette: the fighter does nothing). Palla ombra counts as the fighter's kill because the fighter uses it.
- **Taking a hit** means being hit by a mob.
- **Moving**: attacking, dashing and rolling all count as moving, so Rilassamento does not work during them (attacking swings the arms).

## Visual style
- World is paper; everything hand/doodle drawn.
- Asset source: made in-house if possible, otherwise a quality image/asset maker is found and used (see PAPER_SLAYER_ARCHITECTURE.md).
- **Demo art: AI-generated.**

## Heroes (Player A)
- Theme: graduating student (mortarboard cap + diploma roll); scissors as weapon. Paper-doll cut-out style, big shiny eyes.
- **Selectable now (female):** V1 Pigtails (`sketches/hero-a2-pigtails.svg`) and V2 Ponytail (`sketches/hero-a2-ponytail.svg`). Both have separate animated legs.
- **Later (male):** Hero B Ink-Blob (`sketches/hero-b-ink-blob.svg`) and Hero C Lanky Sketch (`sketches/hero-c-lanky-sketch.svg`).

### Attack pattern library (all kept)
| Pattern | From sketch |
|---|---|
| Two snips + spin cut ("cut here" trails) | Hero A |
| Crouch, lunge-thrust, SNIP, hop back | V1 Pigtails |
| Leap + overhead chop that cuts the page | V2 Ponytail |
| Scissor boomerang throw and catch | V3 Bob |
| Ink dash + diploma paper whip | Hero B |
| Scribble dash + X-slash with 2 blades | Hero C |

## Level 1: University (demo)
- Background is a paper sheet; all locations are doodle/hand-drawn on it.
- Coloring like Doodle Jump: uneven, scribbled filling of spaces.
- Several floors with rooms by topic. Demo floors: **Law** and **History**.
- Mob tone: fantastic and a bit satirical (Adventure Time / Munchkin).

### Mob roster
| Floor | Mob | Concept |
|---|---|---|
| Law | Goblin Judges | 3 goblins stacked under one judge's coat (goblins-in-a-trenchcoat); small ears |
| Law | Floating Gavel | Just the gavel, roaming and trying to crush the player |
| Law | Paper Hole | Just a hole in the paper for now |
| Law | Appeal Ghost | Bored see-through lawyer with briefcase; comes back once at half health ("I appeal") |
| History | Pencil Knight | Knight charging with a pencil lance |
| History | Foot Monster | A foot creature (pun on "footnote") |
| History | Spinning Globe | A globe monster that spins |
| History | Tombstone | Tombstone with carved dates (decorative, not meant to be read) |
| History | Revisionist | Tiny hooded scribe (only spectacles and a long nose show) holding a giant eraser; erases walls |
| History | Bust of Some Emperor | Smug marble bust on chicken legs with laurel crown; slow, tanky, summons mini-busts |

Sketches: `sketches/index.html` (one animated SVG per mob).

### Mob attack patterns (from the sketches)
| Mob | Attack pattern | Bubble EN (2 s) | Bubble IT (2 s) |
|---|---|---|---|
| Goblin Judges | Tower sways forward on 6 feet; the middle goblin pops out of the coat gap, points and fires the shouted word as a pushback projectile, then hides | OBJECTION! | OBIEZIONE! |
| Floating Gavel | Hovers toward the player, winds up, slams down: shockwave ring + impact star | ORDER! | SILENZIO IN AULA! |
| Paper Hole | Slides under the sheet (wrinkle trail), tears open wider and sucks things in | (none) | (nessuna) |
| Appeal Ghost | Floats, swings the briefcase open and throws 3 legal papers | I appeal... | Faccio ricorso... |
| Pencil Knight | Winds back, charges with the pencil lance; the tip draws a graphite line on the page | CHAAARGE! | ALLA CARICAAA! |
| Foot Monster | 3 hops closer, leaps off screen (its shadow tracks the player), stomps down, cracks the floor | SEE BELOW! | VEDI SOTTO! |
| Spinning Globe | Spins faster and faster, wobbles toward the player, flings continent chunks | THE WORLD IS FLAT! | LA TERRA È PIATTA! |
| Tombstone | Waddles forward, slams down; skeleton hands erupt one after another in a line toward the player | REST IN PIECES! | RIPOSA IN PEZZI! |
| Revisionist | Tiptoes to a wall, scrubs it away with the eraser (wall AND notebook lines vanish, grey smudge left), checks nobody saw, tiptoes off | THAT NEVER HAPPENED! | NON È MAI SUCCESSO! |
| Bust of Some Emperor | Slow heavy strut, puffs chest, summons 2 mini-busts in smoke that run at the player | KNEEL, PEASANT! | IN GINOCCHIO, PLEBEO! |

Numbers (damage, speed, ranges, cooldowns) are not set yet. Both bubble languages are kept; which one the game shows (or a language setting) is not decided.

### Mob ideas (not decided yet)
| Floor | Mob | Concept | Bubble IT |
|---|---|---|---|
| Law | Goblin Giudici in Appello | Variant of Goblin Judges: 5 goblins; each hit knocks one out, it runs away screaming | RICUSAZIONE! |
| Law | Martelletto d'Oro | Variant of Floating Gavel: smaller, faster, 3 slams in a row, drops ink coins | AGGIUDICATO! |
| History | Busto Decaduto | Variant of Bust of Some Emperor: cracked, crooked crown, summons 1 mini-bust, splits into 3 running shards on death | IO ERO QUALCUNO! |
| Law | Timbro Burocratico | Hopping stamp; stamped floor slows the fighter | MANCA UN MODULO! |
| Law | Codice Civile Ambulante | Huge tome on legs, slow and armored, opens and shoots sharp pages | ARTICOLO 2043! |
| Law | Cancelliere Dormiente | Usher asleep standing; idle until hit, then wakes up angry and chases | ZZZ... CHI È?! |
| History | Mummia di Carta Igienica | Unrolls toward the fighter and wraps it; mash a button to escape | AVVOLGIMENTO STORICO! |
| History | Cartina Geografica Strappata | Map scrap that folds into shapes (boat, plane, frog), each with a different attack | QUI CI SONO DRAGHI! |
| History | Clessidra Ansiosa | Runs around; if not killed in time it explodes and gives the fighter stress | NON C'È TEMPO! |
| History | Data Sbagliata | Badly written date ("1492?"), teleports between notebook lines, throws question marks | O ERA IL 1493? |

### Faces
- No shared "base face": each mob gets its own eye system and inspiration (e.g. Doodle Jump bean eyes, wood-knot eye, googly eyes, hidden face with spectacles).
- Some mobs have no eyes at all: Paper Hole, Tombstone, Spinning Globe.

### Keywords (for speech bubbles or ability cards)
Objection, Order, Fine print, Loophole, Appeal, Footnote, Citation needed, Revisionism, Erase.

## Mobs: text and dialogue
- Mobs are too small for readable text on their bodies or armor.
- Instead they say combat lines in small speech bubbles that appear, then disappear after **2 s**.

## Art and mechanic references
| Reference | Use it for |
|---|---|
| Draw a Stickman: EPIC | Drawing-your-weapons mechanic (Player B draws) |
| Ballpoint Universe | UI style and main environments |
| Doodle Jump 1 and 2 | Monster and character style |
| Hyper Light Drifter | Environments and movement |
| Cuphead | Content, plus mob projectiles and attacks |

## Not yet defined
Core loop, card types, card categories, crafting rules, enemies, progression structure, win/loss, economy. See PAPER_SLAYER_OPEN_QUESTIONS.md.

## Scope guardrails
- IN: everything under Roles, Scissors, Platform, Visual style.
- OUT until named by author: any mechanic not listed above.
