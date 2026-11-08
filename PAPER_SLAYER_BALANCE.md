# PAPER SLAYER - Balance rules (decided 2026-11-07, not built yet)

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
- Every fighter hit (attack swing) and every dodge (dash, roll) costs 1 mana.
- Max mana 25, regen +1 per second.
- Card costs 3 to 10. Cards cheaper than 3 may exist only with a drawback.
- Drawing (buying) a card costs 3 mana.

## 4. Deck
- Starting deck: 12 cards.

## Milestones (plan, not started)
- B1 Mana: max 25, regen 1/s, draw cost 3, every fighter attack swing and dodge (dash, roll) costs 1 mana
  (0 mana -> the action does not happen). Done when: tests prove each cost and the new regen.
- B2 Damage categories: `Damage` constants (SCRATCH 1, SMALL 2, MEDIUM 3, HARD 4, HEAVY 5); every mob attack
  assigned one. Done when: a test lists every mob attack with its category.
- B3 Limited buffs (PAUSE: changes how cards feel): Shield pool 10, Rage timeouts, weapon durability 10,
  a limit on every other lasting card. Done when: tests break the shield, end rage both ways, break a weapon.
- B4 Card costs 3-10 + 12-card starting deck (PAUSE: needs the author's card list and drawbacks).
  Done when: every card cost is in range or has a drawback, the deck starts with 12.

## Author's answers (2026-11-08, not built yet)
- Starting deck: generic cards only, no Law or History themed cards.
- Single-use cards stay single use (e.g. Obiezione keeps working as it does).
- The last hit of the scissor combo (spin cut) costs 2 mana instead of 1.

## Open questions
- Which 12 cards make the starting deck? (generic only, see above)
- Rage timeouts X (no fighting) and Y (total): placeholders 5 s and 20 s until the author sets them.
- Which drawbacks are allowed on cards cheaper than 3?
