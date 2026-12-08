# Future Mode Ideas

This document records experimental ideas for possible future Holo Siege modes. Nothing here is approved for implementation unless it is later reviewed and explicitly promoted into the active design.

---

## Nerd Mode — Ward Off the Scaredy Cats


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

### Time Attack Extension — NASA Employee Difficulty

**Status:** Experimental extension to Nerd Mode — not approved, not implemented.

Add a time limit to the prediction phase. The player must submit every required answer before the countdown reaches zero.

- The battle remains frozen while the player calculates.
- The prediction timer runs independently of the battle timer.
- If time expires before all required answers are submitted, the player immediately loses the run.
- An incorrect answer still causes an immediate run loss.
- Day 1 should be reasonably doable because the Siege and calculations are relatively simple.
- As the run progresses, stronger items, accumulated buffs, Multicast, chains, and status-effect interactions make the calculations dramatically more complicated.
- The time limit could become more demanding on later days, but the calculations may grow much faster than the available time can reasonably accommodate.

The intended joke is that the mode starts as a maths exercise and gradually becomes a NASA entrance examination. Possible labels include **Nerd**, **NASA**, **NASA Elite**, and **Mission Impossible**. Example time limits previously floated — 10 minutes, 5 minutes, 2 minutes, and 30 seconds — are illustrations only, not finalized values.

### Time Attack questions still unresolved

- Whether one shared countdown covers the entire Siege or each occupied slot gets its own timer.
- How the available time scales by day.
- Whether the time limit should ever be generous enough to remain humanly achievable in a late run.
- Whether Time Attack is a selectable sub-mode or simply the harder version of Nerd Mode.

The intended difficulty curve is deliberately absurd: Day 1 may be manageable, while later days may become practically impossible even for players who enjoy mathematics. This is a joke-level challenge, not a balance target.

