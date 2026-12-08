# Future Mode Ideas

This document records experimental ideas for possible future Holo Siege modes. Nothing here is approved for implementation unless it is later reviewed and explicitly promoted into the active design.

---

## Nerd Mode — Ward Off the Scaredy Cats

<badge-placeholder>

**Status:** Experimental idea only — not approved, not implemented.

### Concept

Nerd Mode challenges the player to calculate the combat output of their own Siege instead of relying entirely on the CPU to do the thinking.

The mode is intentionally extreme: it asks players to predict the results of a complete battle, not merely calculate an item's base damage.

### Proposed flow

1. The battle scene opens, but the screen and battle countdown remain frozen.
2. The player taps each **occupied** item slot in their own 3×3 Siege.
3. Each selected item opens a prediction panel containing empty answer fields for the results relevant to that item.
4. The player must fill in the predicted totals for the full 60-second battle. Examples include:
   - Total damage dealt
   - Total healing
   - Total Block gained
   - Total Poison, Burn, Bleed, and Shock applied
   - Multicast and other applicable ability results
5. Empty Siege slots do not require answers. Only occupied slots are included.
6. Once every occupied item has all required answers submitted, the battle countdown resumes.
7. Combat then resolves normally using the existing CPU combat engine.
8. When the battle ends, the game compares the player's submitted predictions against the actual results.
9. If **any answer for any occupied slot is incorrect**, the player immediately loses the run.

### Intended challenge

The player must account for the full interaction of their Siege over the entire battle, including cooldown timing, Multicast, buffs, critical hits, ability chains, ailments, healing, Block absorption, and interactions between items.

This becomes especially intimidating in later days. An item might deal five- or six-digit damage per activation and have 10 Multicast, while also benefiting from buffs and triggering other abilities. The player would need to calculate the combined result rather than simply multiply its base damage.

### Design warning

This may be far too demanding for most human players. A late-run Siege could require dozens of answers and extensive multi-step calculations. The challenge risks feeling like an accounting examination rather than a fun strategy game.

The idea is deliberately preserved as a joke-level, high-difficulty experimental mode — a challenge to **ward off the Scaredy Cats** — not as a commitment to build it.

### Current decisions and open questions

- Only occupied player Siege slots require predictions.
- The battle remains frozen until all required predictions are submitted.
- The actual battle is still resolved by the CPU.
- Verification happens after the battle ends.
- One incorrect answer causes an immediate run loss.
- No rounding tolerance, answer format, exact field schema, or detailed scoring rules have been decided.
- Whether this should be a separate optional mode and how it interacts with Ranked/Endless remain undecided.

### Implementation rule

Do not add this mode to the active game, alter normal combat, or change the existing CPU calculation flow based on this document. Revisit only if the concept is deliberately approved and redesigned to be enjoyable and practical for humans.
