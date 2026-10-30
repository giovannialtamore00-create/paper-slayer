# PAPER SLAYER: DESIGN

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

Behaviour details beyond the concept are not decided yet. Sketches: `sketches/index.html`.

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
