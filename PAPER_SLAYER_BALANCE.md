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
- **Weapons**: durability (default 10). Each use costs 1; at 0 the weapon breaks and its slot empties; the card must be played again. The starting weapon (scissors, slot 1) never breaks.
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
