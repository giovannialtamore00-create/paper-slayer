# PAPER SLAYER - Balance rules (decided 2026-11-07; built 2026-11-09, merged into main 2026-11-18)

The author's balance rules. Read before any balance, damage, mana, card-cost or deck work.
All numbers stay `PLACEHOLDER_*` constants.

## 1. Damage categories
Every attack (mobs, fighter, cards) belongs to one category:

| Category | Damage | Typical source |
|---|---|---|
| Scratch | 1 | big area attacks, swarms, flurries of blows. Smallest unit; Shield negates it fully |
| Small wound | 2 | quick attacks, weak mobs, area attacks, damage over time |
| Medium hit | 3 | the most common hit |
| Hard hit | 4 | strong attacks |
| Heavy hit | 5+ | specific mobs and bosses only |

## 2. Every buff has a limit
No passive boost lasts forever (for now).
- **Shield**: a pool of mitigation (default 10). Each hit taken is reduced by 1 and uses 1 from the pool; at 0 the shield breaks.
- **Rage**: ends after X s without fighting, or after Y s total, whichever comes first.
- **Weapons**: infinite uses (author, 2026-12-28: durability removed). The limit on a weapon is that she holds one at a time.
  - Duplicates: a card already on levels up instead (+20% damage per level, timed cards +1 full duration).
  - Each weapon grows its own way (author, 2026-12-28): Forbici damage +20% and attack speed +15%; Martellone and
    Spada di Gomma damage +20% only; Palline di carta and Pistola ad Acqua attack speed +15% and damage +10%;
    Paletta +1 damage per level (none at level 1). All numbers PLACEHOLDER.
- Every other passive / boost card gets a duration or a use count.

## 3. One mana pool for everything
- Cards, fighter attacks and dodges all use the same shared mana.
- Every fighter hit (attack swing) costs 0.5 mana, every dodge (dash, roll) 1 mana.
  (B5 mana fix, author 2026-11-20: "hits consume 50% less, and it's regenerated 20% faster".)
- Max mana 25, regen 1.2 per second.
- Card costs 3 to 10. Cards cheaper than 3 may exist only with a drawback.
- Drawing (buying) a card costs 3 mana.

## 4. Deck
- Starting deck: 12 cards.

## Milestones
- B1-B4 and B5 mana fix built; see CLAUDE.md Status.
- Open (B5): dodges (dash, roll, balloon) kept at 1 mana and the spin cut halved to 1 (Claude's reading of "hits").

## Author's answers (2026-11-08, built)
- Starting deck: generic cards only, no Law or History themed cards.
- Single-use cards stay single use (e.g. Obiezione keeps working as it does).
- The last hit of the scissor combo (spin cut) costs 2 mana instead of 1.
## Milestones (plan, not started)
- B1 Mana: max 25, regen 1/s, draw cost 3, every fighter attack swing and dodge (dash, roll) costs 1 mana
  (0 mana -> the action does not happen). Done when: tests prove each cost and the new regen.
- B2 Damage categories: `Damage` constants (SCRATCH 1, SMALL 2, MEDIUM 3, HARD 4, HEAVY 5); every mob attack
  assigned one. Done when: a test lists every mob attack with its category.
- B3 Limited buffs (PAUSE: changes how cards feel): Shield pool 10, Rage timeouts, weapon durability (removed 2026-12-28),
  a limit on every other lasting card. Done when: tests break the shield, end rage both ways, break a weapon (no longer).
- B4 Card costs 3-10 + 12-card starting deck (PAUSE: needs the author's card list and drawbacks).
  Done when: every card cost is in range or has a drawback, the deck starts with 12.
- B5 Mana fix (author, 2026-11-20, not built yet): "hits consume 50% less, and it's regenerated 20% faster".
  Applied on top of B1: each attack hit costs 0.5 mana instead of 1, regen 1.2 per second instead of 1.
  Done when: tests prove the half hit cost and the faster regen.
- B6 HP feedback + regen (author, 2026-11-20, not built yet): fix the HP UI. When the fighter is hit: a hit sound,
  the character blinks (VFX), and at the same time the HP bar shakes and blinks/pulses to show the loss.
  Passive HP regen 2% of max HP per second when out of combat = not attacking and not taking damage for 2 s.
  Done when: tests prove regen starts only after 2 s calm and stops on attack/damage; screenshot of blink + bar shake.

## Open questions
- Starting deck picked by Claude (placeholder, `CardLibrary.PLACEHOLDER_STARTING_DECK`): Panino x2, Rage x2,
  Shield x2, Greed, Fast Boost, Rotolata, Palla ombra, Martellone, Palline di carta. Is Panino OK as "generic"?
- Cards under 3 were raised to 3 with no drawback (Greed, Fast Boost, Anatrasportele, Rotolata, Cavillo, Obiezione,
  Appello, Prova schiacciante, Condono, Incoraggiamento). Appello now costs 3 + the card brought back.
- Use counts picked by Claude (placeholders): Palla ombra 5 shots, Rotolata 10 rolls, Richiamo 10 returns,
  Fast Boost 30 s. Gummy Sword (visual only) and followers (they have health) have no limit.
- Damage values unchanged in B2 (1 = Scratch, 2 = Small): no mob does Medium or more yet.
- Rage timeouts X (no fighting) and Y (total): placeholders 5 s and 20 s until the author sets them.
- Which drawbacks are allowed on cards cheaper than 3? (none built)

## Balance sim (2026-11-19, bot built, not committed)
Bot: `tests/sim_bot.gd` (untracked, in worktree `Papers Slayers-branches/Papers Slayers-main`). One process = one full act,
one `ROOM|...` line per room. Run: `$G --headless --path . --fixed-fps 60 -s res://tests/sim_bot.gd -- --act=1 --seed=N [--human]`
(~45 s per run; 5 in parallel is fine; seeds vary the bot's habits). `tests/playtest_bot.gd` is the older bot (its counters are broken).
Results (the "always swinging" bot, 20 games per act, 7-death cap per room): 5 clears out of 360 room tries; ~75-85% of a room's
mob health left on its last life; ~7 deaths per room; out of mana 25-75 s per room; 0-2 cards played per room.
Why: mob health per room is 44-84, scissors do 1 per hit, each swing costs 1 mana (spin cut 2), regen 1/s, so sustained damage is
~0.75/s, and one life lasts ~15 s. Auditorium (boss) never reached; Orto probably unreachable for the bot (bot problems, no data).
The author's point (2026-11-19): a human strikes only ~20% of the time and spends ~80% moving and dodging, so the bot's constant
swinging is unrealistic (it dies far more than a human). Mana income still caps damage, but dodging should cut deaths a lot.
Next (not done): the `--human` style (patch already in `sim_bot.gd`, untested: 1.5 s strike burst every 6 s, rest kiting + dash),
re-run 20 games per act, compare clear rate and deaths. Then try balance changes (not decided): scissor damage 2 or free first
two snips; mob health -1/3 or mana per kill; cheaper cards or a separate pool for the card player; deaths not resetting the room.
- Does Obiezione (blocks hits) count as a shield with a pool, or stay as it is?
- Which drawbacks are allowed on cards cheaper than 3?
- Does the spin cut still cost an extra mana on top of the 1 per hit?
- B5: do dodges (dash, roll) also get 50% cheaper, or only hits? (now: only hits)
- B6: what is broken in the HP UI now (besides the missing hit feedback)?
