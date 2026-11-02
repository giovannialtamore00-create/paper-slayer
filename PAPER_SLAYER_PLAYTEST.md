# PAPER SLASHERS: Playtest notes (UI pass, 2026-11-01)

How it was played: a short live session of the web build in a browser (muted), screenshots of every floor and the
boss, and a capped headless bot (`tests/playtest_bot.gd`) playing all 8 Law and History rooms: a so-so fighter
(walks in, snip combo, dashes when hurt) and a card player who plays an affordable card every 2 s.
Balance numbers (damage, HP, costs) are for the balancing session: listed here only as what a player feels.

## Fixed in this pass (branch `ui-enhance`)
- Game renamed Paper Slashers (window title, menu, docs headings).
- Start menu redrawn as a notebook page, with Options (sound on/off, volume down to 0.1%, fullscreen, cheat keys
  on screen). Sound still always starts off.
- Esc / pad Start opens a pause menu (Resume, Options, Restart, Back to menu, cheat key list). Pad Start used to
  restart the run at once: one stray press lost all progress. Restart on the pad is now in the pause menu (R still works).
- Mana = tall bar on the left edge, health = tall bar on the right edge with one notch per point and the number.
- The F-key cheat list was always printed over the map: now off by default (Options).
- HUD showed raw ids ("gummy_sword, rotolata"): now card names, and a second line says which key does what
  ("J Scissors   U Rotolata"). Before, a played ability gave no hint which button fires it.
- Mudino walked around as a whole blank card shrunk to 40 px: now a little trotting cow (sketch 20).
- Gummy Sword (pink line) and Fast Boots (two orange boxes) drawn as real gear (sketch 22); training dummies too.
- Anatrasportele could land in walls, furniture, outside the map, and jump past locked doors (out of a fight or
  into the locked Great Auditorium). Now: lands on the nearest free floor within 56 px, else "Can't teleport there"
  (red cross while aiming, card stays, no mana spent); locked doors: "That room is locked".
- Desks (wood, papers, ink pot, chair), judge's bench / tables (panelled front, chairs), pews (backrest),
  bookcases (coloured book spines), filing cabinets (drawers), columns and pedestals redrawn.
- Health number was half off screen in small windows.
- Palla ombra's cooldown ring and the timed-effect rings (Devastazione, Rilassamento, Risarcimento) were drawn
  at the old stub's head height, right on the hero's face: now above her cap.

## Issues found (not fixed here)

### Serious
1. **The card player starves.** Spin cuts spend the shared mana, so the pool sits at 0-2 for most of a fight.
   Bot data: mana was at 2 or less for 16-71 s per room (about 85% of fight time); the card player managed
   0-4 plays per room, mostly 0 ("no affordable card" 7-35 times per room). Player B has nothing to do.
   (Balance session.)
2. **No goal on screen.** The run starts in an empty hall with no hint to take the stairs, and nothing says the
   Great Auditorium opens after Law and History are cleared. A first-time player wanders.
3. **The hand hides the map.** The bottom ~200 px of the screen is cards; mobs and loot under them are invisible
   (seen in the Archive: a ghost hidden behind the hand). Ideas: fade cards while not selecting, or a smaller hand.

### Medium
4. Card text is tiny: readable at 1280x720, unreadable in a small browser window (800x600 tested).
5. Two weapon systems: Gummy Sword is "equipment" (+damage on the scissors) while Martellone / Palline take attack
   slots. Players will expect the sword in a slot.
6. Cooldowns are small coloured rings around the hero (Palla ombra above, Rotolata under her feet) with no
   label: hard to tell which ring is which ability once several are active.
7. The boss health bar sits over the Book Golem when he floats to the top of the auditorium (camera can't scroll
   higher there).
8. The deck is 52 cards and a draw costs 2 mana; with the mana starved, most of the deck is never seen.
9. Language mix: mob bubbles in English, NPC lines in Italian (already an open question).
10. Ember Imp and Frost Imp (debug-only, F7/F8) are still plain pen blobs.

### Small
11. Rooms read empty: lots of blank paper, Law and History floors only differ by props. Floor identity
    (a tint, a border doodle, a room title banner) would help.
12. Room names are faint in the corners; easy to miss which room you are in.
13. Training dummy damage numbers are small.
14. There is no sound on this branch (the sound effects live on branch `sfx`, not merged): the Sound option does
    nothing audible yet.
15. Online, Esc opens the menu but the game keeps running (both games must stay in step). Fine, but a player may
    expect a pause.

## Bot run (seed random, 2026-11-01)
| Room | Result | Time | Deaths | Cards played |
|---|---|---|---|---|
| Courtroom | cleared | 29 s | 0 | 4 |
| Law Library | cleared | 30 s | 0 | 0 |
| Archive | cleared | 46 s | 0 | 0 |
| Moot Court | cleared | 34 s | 0 | 0 |
| Museum Hall | cleared | 49 s | 1 | 1 |
| Map Room | cleared | 35 s | 0 | 1 |
| Crypt | cleared | 79 s | 1 | 0 |
| Statue Gallery | cleared | 77 s | 1 | 0 |
Total 379 s of game time, 3 deaths, 6 cards played in 8 rooms.
