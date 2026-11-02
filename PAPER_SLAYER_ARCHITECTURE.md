# PAPER SLASHERS: ARCHITECTURE

Status: v0.1 proposal. Stack choices are proposals, not locked.

## Platform requirement
- Controller-first input for both players.
- Local 2-player on the same screen is primary. Online hosting is secondary.

## Stack proposal
| Area | Proposal | Why |
|---|---|---|
| Engine | Godot 4 | Free, 2D-strong, native controller input, built-in high-level multiplayer, one-project export to PC/Linux/Mac (and later others) |
| Language | GDScript | Fastest iteration in Godot; Claude Code writes it well |
| Online | Godot high-level multiplayer, host-authoritative (one player hosts) | No dedicated server needed; fits 2 players |
| Art | Hand-drawn style, 2D sprites + paper textures | See Art pipeline |

## Hard parts (honest)
1. **Online real-time with two live roles.** B's card effects land on A's character in real time, so latency matters. Host-authoritative with B's actions sent as events keeps it manageable. Still the riskiest feature: build last.
2. **Local view layout.** Two different views (A: character, B: big map overview) in one shared view on the same screen (decided, PAPER_SLAYER_OPEN_QUESTIONS #1): A's character lives inside B's map overview, so the camera must keep A readable while showing the wider map.
3. **Cut-paper-to-card mechanic.** Scissors cutting arbitrary shapes is hard; a cut on predefined shapes is much simpler.

## Phasing
1. Local only. No networking until the core loop is fun.
2. Online as a later phase. Design systems now so networking can be added: keep game state separate from input and rendering, and route all of B's actions through an event queue.

## Build order (dependency order)
0. Tooling: install and verify a Godot MCP bridge (community tools; check recency and compatibility before relying on one).
1. Project setup, controller input for 2 players, input mapping.
2. Character: movement, basic attack, scissors weapon (hardcoded). Feel target: Hades / Cult of the Lamb (see PAPER_SLAYER_DESIGN.md, Feel references).
3. Card data model: card definition, effect on A's skills/abilities.
4. B's UI: map overview, hand, play a card, effect applies to A live.
5. Scissors cut produces a paper piece, which becomes a card.
6. Craft cards.
7. Progression system on B's side.
8. Hand-drawn art pass.
9. Shareable local demo, then exports.
10. Online phase.

## Art pipeline (demo decided: AI-generated, option b; production route still open, PAPER_SLAYER_OPEN_QUESTIONS #6)
- Claude can generate simple SVG/doodle placeholders but not production-quality hand-drawn art.
- Options for production assets: (a) author or an artist draws a base sheet scanned on real paper, (b) AI image tool trained or prompted to one consistent doodle style, then cleaned up, (c) commissioned artist.
- Consistency of style across all assets matters more than any single image. Lock a style reference sheet first.
- Placeholder boxes and rough doodles are used until the style is locked.

## Open technical questions
- Same screen, one shared view for both (decided).
- Cut mechanic implementation (free-form vs predefined shapes).
