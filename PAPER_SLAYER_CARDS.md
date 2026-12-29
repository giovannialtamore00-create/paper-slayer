# PAPER SLASHERS: Card design

Cards decided by the author. Numbers not given by the author are not set yet (placeholders).
The 8 test cards already in code (`scripts/cards/card_library.gd`) are not listed here.

## Cards

- **Greed** (changed 2026-12-28, built): when you get a kill, draw a card (wasted if the hand is full), max 1 per 10 s.
  Level 2 onwards cuts the seconds cap by 2 s per level, up to level 5.
- **Mudino**: summons a pet follower that follows the fighter. By default it only makes its sound in a speech bubble ("muu, muu"), but eventually it will get boosts. Its lines: "mu", "muu", "mu mu", "muuuu", "muu mu", at random intervals.
- **Devastazione**: for 15 s, the fighter's basic hits deal piercing damage in the area they hit, and cost no mana.
- **Rilassamento**: if the fighter does not move, regenerates 1 mana per second.
- **Pioggia graffette**: paper clips fall from the sky and impale all enemies, 50 damage each. Single effect (one-shot).
- **Rotolata**: the fighter can roll. Works like a dash, lets the fighter pass under some obstacles or enemies, and damages the enemies hit along the way.
- **Martellone**: equippable weapon. Slower attack with a wind-up, more damage.
  - Author 2026-12-28: slower and a bit weaker (it outclassed the others). Stays at university: from Act II the hammer and
  its cards (Lancio, Terremoto, Richiamo) leave the deck and are never offered.
- **Lancio del martello**: ability 1. Lets the fighter throw the hammer.
- **Richiamo**: passive. Makes thrown weapons return to the fighter. Activated by B with a card, used by the fighter.
- **Terremoto**: the hammer hit deals area damage where it lands, even when it misses a target, and knocks enemies back. VFX: earthquake on the card with paper folds.
- **Palline di carta**: weapon. The fighter shoots paper balls. Holding the button sets distance and power. No arc, always straight.
- **Forbici** (3): back to the scissors; played again, levels them up. In Act II the card is the Pastellone.
- **Cambio arma** (3): equips a random weapon from her back; no level.
- **Weapon upgrades** (author OK 2026-12-28): never equip, work on the weapon even on her back, need it owned.
  15 s each (the time runs with the weapon away); played again: +15 s and a level. Cost 3, rewards only.
  - **Filo Affilato**: scissor (Pastellone) hits +1. **Filo di Fuoco**: they burn.
  - Paper balls: **Trapassanti** (pierce), **Infuocate** (burn), **Oliate** (enemies slip, walk at 60% for 2 s).
  - **Lancio del martello**, **Terremoto** and **Richiamo** are the hammer upgrades: they last 20 hammer hits (swings and
    throws, misses too), then they are gone (author 2026-12-28).
- **Weapon-switch powers** (author OK 2026-12-28): the power stays 30 s; every weapon change by card (weapon card or
  Cambio arma) gives a short burst. Bursts don't stack. Rewards only.
  - **Slancio** (3): move faster, 3 s. **Colpo Fresco** (4): more weapon damage, 3 s.
  - **Copertina** (4): blocks the next hit, 2 s. **Resto** (3): 1 mana back.
  - Burn: 2 s, 1 damage every 0.5 s, does not stack (Book Golem: fire x2).
- **Principio**: if you run out of cards, xxx. ⚠ TO FILL IN (effect not decided).
- **Ingiustizia**: if xxxx, then y. ⚠ TO FILL IN (condition and effect not decided).
- **Risarcimento**: gains mana equal to the damage taken.
- **Cavillo** (Loophole): the next ability costs 0 mana. PLACEHOLDER_USES = 1.
- **Obiezione** (Objection): cancels the next hit the fighter would take. Single use.
- **Appello** (Appeal): B chooses a card already played; it returns to the hand. Costs more than that card.
- **Ordine** (Order): B chooses an enemy; it freezes for PLACEHOLDER_3 s.
- **Sentenza** (Verdict): B chooses an enemy under PLACEHOLDER_30% health; it dies instantly. Marks it with a stamp.
- **Prova schiacciante** (Damning evidence): the next hit on an enemy deals double damage.
- **Condono** (Amnesty): removes all negative effects from the fighter and refunds PLACEHOLDER_2 mana.
- **Panino al Prosciutto**: replaces Heal.
- **Ruggito**: power for followers. Every 10 s it roars and scares enemies.
- **Stagista** (Intern): follower. Dialogue options: "ok", "posso andare in bagno", "non ho capito".
- **Gomma da masticare**: reduces stress by 5 points.
- **Incoraggiamento**: power for followers. Unlocks dialogue options: "grande", "forte", "sublime", "potente" (also "peso", "gusoso", only in gift mode). Only for literate followers (for now only the Stagista). Triggers when the fighter kills an enemy and gives +1 confidence each.
- **Campanella**: all enemies stop for PLACEHOLDER_3 s, like at break time.
- **Sciopero**: small enemies stop attacking for PLACEHOLDER_5 s. Bosses are not affected.
- **Pausa Pranzo**: heals the fighter and removes stress. PLACEHOLDER amounts.

## History cards (Claude's placeholder designs, 2026-11-18, built in M13)
Author asked for "as many history themed cards as there are law cards" (11). Names and effects are Claude's, not the
author's: change freely. Numbers are `PLACEHOLDER_*`. Act I cards (Act II forgets them).
- **Catapulta** (5): drag onto any spot: a paper boulder falls there (0.8 s), 4 damage + shove around it.
- **Damnatio Memoriae** (4): drag onto an enemy (not a boss): it forgets her for 6 s.
- **Annibale alle Porte** (4): enemies near her panic and run for 4 s.
- **Peste Nera** (6): 8 s, enemies near her lose 2 health every 2 s.
- **Rinascimento** (5): 12 s, she heals 1 every 2 s.
- **Testuggine** (4): 4 s, hits do nothing to her, but she can't attack.
- **Panem et Circenses** (4): 15 s, each kill she makes gives +1 health and +2 mana.
- **Vesuvio** (7): ash on enemies near her: 2 damage and still for 3 s.
- **Corsi e Ricorsi** (3): the last 2 played cards go back on top of the deck.
- **Nota a piè di Pagina** (3): draw 1 card, +2 mana.
- **Polvere da Sparo** (3): her next scissor hit (within 20 s) explodes around her.
- Heal removed from the game (Panino al Prosciutto already replaced it in the deck).

## Ideas (name only)
- Cauzione
- Testimone
- Nota a piè di pagina
- Zaino Senza Fondo
- Nonna con la Pasta al Forno
- Gnomo da giardino
