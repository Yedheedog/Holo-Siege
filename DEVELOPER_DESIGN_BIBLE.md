# HOLO SIEGE — DEVELOPER DESIGN BIBLE

**Document type:** Internal design and mechanics reference  
**Project:** Holo Siege  
**Engine:** Godot 4  
**Purpose:** Preserve the complete agreed design: player flow, economy, item data, combat rules, triggers, edge cases, implementation notes, and pending decisions.

This document is intentionally detailed. It is the source for deep design decisions and implementation work, not a tutorial players should be expected to read. Sections may describe confirmed requirements that are not yet implemented or runtime-tested; implementation status is called out where known.

## 1. The basic idea

Holo Siege is a board-building auto-battler. You assemble a Siege of up to nine items, arrange them in a 3×3 formation, improve your build during Shop Phases, and send it into automated battles against a randomly generated enemy Siege.

Your decisions happen mainly between battles:

- Choose which Hololive Unit Tags can supply items to your shop.
- Choose trait candidates and let the trait machine determine your run's active traits.
- Buy, sell, arrange, and preserve items.
- Decide when to reroll, freeze the shop, or spend gold on levels.
- Build combinations around item stats, types, positions, triggers, and abilities.

Once a battle begins, your Siege fights automatically. Item positions and build choices matter because abilities can check neighboring slots, item types, stats, and other board conditions.

The current run structure is **Ranked first, then Endless** if you survive long enough.

## 2. Starting a run

Every new run starts fresh:

- Run mode: **Ranked**
- Ranked wins: **0 / 10**
- Shared lives: **5**
- Player Maximum HP: **800**
- Starting Gold: **69**
- Starting level: **Level 1**
- Starting XP: **0**
- Starting day: **Day 1**

A new run clears the previous run's shop state, board, backpack, item-instance records, selected Unit Tags, selected traits, battle rewards, and run-long bonuses. Run-long buffs are not meant to leak into a later run.

### Run setup sequence

1. **Main Menu** — start a new run.
2. **Unit Tag Selection** — choose which Hololive groups are eligible to appear in your item shop.
3. **Trait Selection** — choose 15 candidates from the available trait list, then spin three independent winning slots.
4. **Shop Phase** — build and improve your Siege.
5. **Battle Phase** — your Siege automatically fights an enemy Siege.
6. Return to the Shop Phase, receive the applicable income, and prepare for the next battle.
7. Reach 10 Ranked wins to unlock the choice to continue into Endless or leave for the Main Menu.

## 3. Unit Tag selection

There are **17 selectable Unit Tags**:

- JP: Gen 0
- JP: Gen 1
- JP: Gen 2
- JP: GAMERS
- JP: Gen 3
- JP: Gen 4
- JP: Gen 5
- JP: Gen 6
- DEV_IS: RG
- DEV_IS: FG
- EN: Gen 1
- EN: Gen 2
- EN: Gen 3
- EN: Gen 4
- ID: Gen 1
- ID: Gen 2
- ID: Gen 3

Choose at least **10** and at most **17** tags.

### What choosing a tag does

Each Unit Tag owns a separate item pool. Each tag's pool is intended to contain all five rarities:

1. Common
2. Uncommon
3. Rare
4. Epic
5. Legendary

Only the tags you select are eligible to supply items to your regular shop offers and rerolls. Unselected tags are excluded from those shop draws.

An item's Unit Tag and Rarity are fixed. They do not change during a run. Selecting a tag does not guarantee that a particular item will appear; it only makes that tag's pool eligible.

**Important:** The 17-tag / five-rarity pool structure is a confirmed design requirement. The active catalogue is still being populated; not all tag pools and rarities are currently available in the game build.

## 4. Trait Selection

The Trait Selection screen currently presents **20 trait candidates**.

- Select exactly **15 candidates**.
- The machine then rolls **three independent winning slots**.
- Each winning slot is drawn separately from the selected candidates.
- The same trait can win more than once because draws are with replacement.
- All three winning results are active for that run.
- Duplicate results are allowed; if a trait wins more than once, its effect is intended to apply repeatedly/stack according to that trait's rules.

Example: If a trait grants +10% damage and appears in all three winning slots, its effect is applied three times. For a multiplicative effect, the exact result follows that trait's defined stacking rule; do not assume every trait stacks additively.

Trait effects are still being designed and await the user's feedback. Until those effects are finalized, this section explains the selection procedure only and does not invent trait bonuses.

## 5. The Siege board and item storage

Your Siege is a **3×3 grid with nine slots**.

- Each occupied slot holds one item.
- Empty slots are allowed.
- Slot position matters: abilities can refer to items above, below, left, right, adjacent positions, or other explicitly defined positions.
- Items do not move during Battle Phase.
- Items can be moved between your backpack and Siege during the Shop Phase.
- The backpack is temporary storage for items you are keeping but not currently placing on the Siege.

An item has a persistent item identity while you own it. This matters because run-long bonuses and purchase-price information belong to that particular item instance, not merely to its catalogue entry. Two copies of the same catalogue item are still separate owned instances.

### Item identity and types

Each item has:

- A permanent item ID.
- A display name.
- Exactly one fixed Unit Tag.
- One fixed Rarity.
- One or more Item Types.
- A base shop cost.
- Combat stats, abilities, or both.

Examples of Item Types include Mascot, Gear, Magic, Weapon, and Food. Items can have multiple types.

Consumable effects may add Item Types to an item. Added types last for the rest of the run and are treated like original types by ability conditions. There is no defined cap on how many types an item can have.

## 6. Shop Phase

The Shop Phase is where you build your Siege and manage your economy.

The shop presents **10 item offers**, arranged in a 4–3–3 layout. The Siege board is on the left side of the screen, with the shop on the right. The backpack opens over the shop area.

During the Shop Phase you can:

- Buy available offers.
- Move owned items between the backpack and Siege.
- Sell owned items.
- Reroll the available offers.
- Freeze or unfreeze the current offers.
- Spend gold to level up.
- Exit the Shop Phase and begin the next battle.

You choose when to leave the shop. The game does not force you into battle simply because you have finished a purchase.

### Buying and owning items

Buying an offer creates an owned item instance. That instance can be placed on the Siege or kept in the backpack. Its identity and relevant ownership data should remain attached when moved between those locations.

### Selling items

Selling an owned item returns **60% of the actual price paid**, rounded up.

Formula:

`Sell refund = ceil(actual purchase price × 0.60)`

The refund is based on what you actually paid for that instance, not simply the item's current displayed base price. This is important because item prices increase over the course of a run.

### Rerolling

Rerolling replaces the current shop offers with a new draw from the eligible selected-tag pools.

The reroll price during each Shop Phase is:

- First 15 rerolls: **3 Gold each**.
- Starting with reroll 16: the price increases by **2 Gold for each additional reroll**.

In other words:

- Rerolls 1–15 cost 3 Gold each.
- Reroll 16 costs 5 Gold.
- Reroll 17 costs 7 Gold.
- Reroll 18 costs 9 Gold.
- The cost continues increasing by 2 Gold per additional reroll.

The reroll counter resets when a new Shop Phase begins. Leveling up does not reset it.

### Freeze

Freeze preserves the remaining shop offers for the next Shop Phase.

- Frozen offers carry over.
- Rerolling is blocked while the shop is frozen.
- Unfreezing does not change the current offers.
- When the shop is not frozen, fresh offers are generated on entering the next Shop Phase.

Freeze is useful when the current shop contains items you want to buy later but you do not have enough Gold yet.

### Item prices over time

An item's base cost increases by **3% per day**, compounded and rounded up.

The intended calculation is:

`Today's cost = ceil(base cost × 1.03^(day - 1))`

Day 1 uses the listed base cost. The price rises on later days. A purchased item's sell refund remains based on its actual paid price.

## 7. Gold, XP, levels, and daily income

Gold is the main Shop Phase resource. It is used for purchases, rerolls, and instant level-ups.

### Starting resources

- Start with 69 Gold.
- Start at Level 1 with 0 XP.
- Gold and XP use a 1:1 conversion for instant leveling: **1 Gold = 1 XP**.

### XP required for the next level

The XP requirement is:

`XP to next level = 56 + (4 × current level)`

Examples:

| Current level | XP needed for next level |
|---:|---:|
| 1 | 60 |
| 2 | 64 |
| 3 | 68 |
| 4 | 72 |
| 5 | 76 |

The requirement is based on the level you are currently on.

### Instant level-up

You can spend Gold to gain the exact amount of XP still needed for the next level.

`Level-up cost = ceil(remaining XP)`

Because 1 Gold equals 1 XP, the cost is the remaining XP amount rounded up. Leveling up does not reset the Shop Phase reroll counter.

### Daily income

Daily income is:

`Daily income = 40 + (5 × current level)`

There is no daily income on Day 1.

Starting from Day 2, income is awarded when you enter the Shop Phase after a battle. It is awarded after both wins and losses. The amount uses the current level at the time income is calculated.

Example:
- Level 1 income: 45 Gold.
- Level 2 income: 50 Gold.
- Level 3 income: 55 Gold.

## 8. Battle Phase

When you press the control to leave the Shop Phase, the Battle Phase begins.

Your Siege fights a randomly generated enemy Siege containing up to nine item positions. Enemy lineups are generated from non-consumable items; duplicate items are allowed.

Combat is automatic. Your items attack and resolve their effects according to their individual cooldowns, stats, triggers, and abilities. You do not manually select attacks during battle.

### Battle timer

- A normal battle lasts 60 seconds.
- The timer begins when Battle Phase starts.
- Each item has its own cooldown timeline.
- A 5-second cooldown launches its first activation when 55 seconds remain on the normal timer.
- Cooldowns have a minimum of 1 second.
- When an item launches its original activation, its cooldown begins immediately.
- Items that become ready at the same time launch together, but their effects resolve sequentially by Siege slot order. One item's full effects resolve before the next slot's effects.
- Each item is capped at 10 attacks per second. Multicast cannot bypass this cap.

### Battle Start abilities

Battle Start abilities trigger on the **first 1-second global timer tick**, after the timer has started.

Their priority is higher than every other combat action on that first tick:

1. The battle timer starts.
2. Player Battle Start abilities activate in Slot 1 through Slot 9 order.
3. Enemy Battle Start abilities activate in Slot 1 through Slot 9 order.
4. Each activation resolves independently. Battle Start does not automatically trigger ability chains.
5. Only after Battle Start has finished can ordinary combat effects proceed.

Empty slots and items without a qualifying Battle Start ability are skipped.

### Battle End abilities

When a battle-ending condition occurs, normal combat stops immediately. Unresolved attacks, Multicast attacks, ability chains, and pending combat events are cancelled. They do not get to resolve after Battle End begins.

The battle outcome is determined by the event that ended combat before Battle End abilities run. Battle End effects cannot change that win/loss result.

Battle End abilities resolve independently in paired slot order:

1. Player Slot 1, then Enemy Slot 1.
2. Player Slot 2, then Enemy Slot 2.
3. Continue through Player Slot 9, then Enemy Slot 9.

Trigger wording decides when an ability qualifies:

- **On Battle End:** activates after either a win or a loss.
- **On Battle Win:** activates only for the side that won.
- **On Battle Lose:** activates only for the side that lost.

Battle End abilities only activate during the Battle End phase. They do not activate during ordinary combat, cannot be invoked by ability chains, and do not start ability chains themselves.

Their permitted effects are limited to:
- Changing Maximum HP.
- Applying or removing permanent stat buffs.

They cannot heal, grant Block, apply Poison/Burn/Bleed/Shock, restore Charges, add/remove Item Types, or resurrect a defeated tower.

Permanent buffs from Battle End abilities carry into subsequent battles and remain until the run ends.

### Overtime

If the normal 60-second timer reaches zero, overtime begins instead of immediately ending the battle.

Overtime damages both towers simultaneously, based on each tower's current HP immediately before that tick:

- First 10 seconds: 1% of current HP per second.
- After that, damage increases by 5 percentage points every 10 seconds.
- The sequence is 1%, 6%, 11%, 16%, and so on.
- Overtime damage consumes Block first, then HP.
- Overtime ends when a tower reaches 0 HP.
- If both towers reach 0 during the same overtime tick, the player wins.

## 9. Combat stats and effects

An item can have any combination of Damage, Poison, Burn, Bleed, Shock, Heal, and Block. It may also have special abilities.

### Damage and Critical Hits

Damage bonuses are added to base Damage before the Critical Hit multiplier.

- Default Crit Multiplier: 2×.
- Crit Chance is effectively clamped between 0% and 100% for the roll.
- Each Multicast attack rolls Crit independently.
- Crit Multiplier bonuses add to the default 2×.
- Crit Multiplier cannot fall below 1.1×.
- Crit Resistance reduces bonus Crit damage and bonus Crit ailment stacks; it does not reduce Crit Chance.

Negative Damage causes no physical damage, but other effects on that activation can still resolve. A negative-damage item can still Crit and apply Crit-scaled ailment stacks.

### Multicast

Total attacks per original activation:

`Total attacks = 1 + Multicast`

Examples:
- Multicast 0 = 1 attack.
- Multicast 1 = 2 attacks.
- Multicast 2 = 3 attacks.

Every Multicast attack is a full additional attack. It can independently deal damage, Crit, apply ailments, heal, grant Block, Lifesteal, and resolve applicable special effects.

Multicast attacks launch sequentially 0.1 seconds apart. The original activation starts cooldown immediately; additional Multicast attacks continue while that cooldown is running.

### Charges

Charges are optional.

- An item without a Charge stat has unlimited activations.
- An item with Charges can activate only that many times until its Charges are restored.
- Charges are consumed once per original activation, not once per Multicast attack.
- Example: 3 Charges and Multicast 2 means 3 original activations and up to 9 attacks.
- At 0 Charges, the item is inactive unless another effect restores Charges.
- An item cannot restore its own Charges.
- When Charges reach 0, the remaining cooldown is cleared and its cooldown timer stops.
- When Charges are restored, cooldown restarts from 0 elapsed time (a full cooldown).
- At the start of each battle, Charges refill to their maximum.
- Temporary Charge increases last for the current battle; permanent Charge increases last for the rest of the run.

Some edge cases for temporary and negative Charge changes remain pending in the detailed combat specification.

### Block

Block is a temporary shared HP pool for the tower.

- Ordinary damage, Burn, and Bleed consume Block before HP.
- Poison bypasses Block.
- Shock deals no damage.
- All Block sources combine into one pool with no cap.
- Block resets to 0 when a battle ends and at the start of the next battle.

### Ailments

The initial game has four ailments: Poison, Burn, Bleed, and Shock.

All ailments use a shared global 1-second timer. Each ailment has its own stack counter. New stacks add to existing stacks, and each ailment loses 1 stack after its tick.

- **Poison:** deals damage equal to its current stack count, then loses 1 stack. Poison bypasses Block.
- **Burn:** contributes damage equal to its current stack count.
- **Bleed:** contributes damage equal to its current stack count.
- **Burn + Bleed:** resolve on the same tick and combine into one damage packet. That packet consumes Block once before HP. Example: 5 Burn + 7 Bleed = 12 combined damage.
- **Shock:** deals no damage. Each stack adds 0.01 seconds of launch delay before an enemy random item can successfully launch. The accumulated delay clears when that item next successfully launches.

Burn, Bleed, and Shock resolve together at a global tick; Poison resolves last. If an ailment tick defeats a tower, the battle ends immediately and the remaining ailments in that tick do not resolve.

### Healing, overcap, and Lifesteal

Maximum HP has a minimum of 1 and no upper limit. HP can reach up to 150% of Maximum HP.

- Healing restores normal HP first.
- Once normal HP is full, additional healing creates overcap HP up to 150% Maximum HP.
- Damage removes overcap HP before normal HP.
- Lifesteal can restore HP only up to normal Maximum HP; it cannot create overcap.
- Lifesteal is based on total damage dealt, including damage absorbed by enemy Block.
- Negative Heal damages the item's own tower, consuming its Block first and then HP.
- Negative Lifesteal does nothing.
- Negative Block grants 0 Block and causes no self-damage.

Maximum HP changes affect both Maximum HP and current HP by the same amount. A reduction cannot lower Maximum HP below 1. If the reduction causes HP to reach 0 or below, that tower is defeated immediately. HP is capped to the new 150% overcap limit if necessary.

## 10. Abilities, triggers, and board positions

Special abilities are data-driven. Their conditions can inspect such things as:

- Unit Tag.
- Item Type, including types added during the run.
- Siege position.
- Item stats and status.
- Tower HP, Maximum HP, HP percentage, and Block.
- Tower ailment stacks.
- Item active state and remaining Charges.
- Temporary or permanent buff state.
- Trigger counts.
- Empty slots and counts across the board.

Ability conditions can combine requirements using AND, OR, and NOT logic. A condition that requires multiple Item Types checks that the same item has all required types.

Positional wording is literal. For example, an ability that checks the item immediately to the left checks only that adjacent slot. If it is empty, the ability does not search farther left for another item.

Items cannot move during battle. Their arrangement in the Shop Phase determines which positional abilities can work.

### Adjacent positions and trigger priority

The 3×3 Siege uses fixed slot positions numbered 1 through 9. Whenever an ability needs to check or activate multiple friendly items, resolve eligible targets in **Slot 1 → Slot 9 order**. Do not use random order or the order in which items were purchased or placed.

- **Adjacent** means the four orthogonal neighboring slots: up, down, left, and right. Diagonal slots are not adjacent.
- A positional instruction such as left, right, above, or below checks only that immediately neighboring slot.
- If a required neighboring slot is empty, it does nothing. The ability does not skip the empty slot to find another item.
- If an Adjacent effect applies to multiple matching items, each matching occupied adjacent slot is a separate target. Resolve those targets in Slot 1 → Slot 9 order.
- A specifically named single slot is checked only once.

### Chain Trigger priority and resolution

An ability can Chain Trigger another friendly item ability during normal Battle Phase combat. Chain Trigger is an immediate ability activation, not a normal attack.

1. The source ability identifies all eligible target items on its own Siege.
2. If there are multiple targets, resolve them in **Slot 1 → Slot 9 order**.
3. Each target's ability resolves immediately. Any new chain it creates resolves before the next normal item activation.
4. Each branch is independent. If one branch fails its conditions or cannot continue, the other branches still resolve.
5. If separate branches reach the same target, that target activates once for each branch. Targets are not deduplicated.

Chain Trigger rules:
- A chain can activate an item even while its normal cooldown is running.
- A chain activation resolves the target ability only. It does not perform a normal attack, start or change normal cooldown, consume a Charge, or activate Multicast.
- An item with 0 remaining Charges cannot be chain-activated. Items without a Charge limit are eligible.
- An item cannot directly Chain Trigger itself. This restriction is by item instance, so another copy of the same item can be triggered.
- Chains are restricted to the source item's own Siege; they cannot trigger enemy items.
- A chain may revisit an earlier item and may repeat indefinitely as an intentional combo. There is no gameplay chain-count cap.
- If a tower is defeated, all chain branches stop and unresolved queued abilities are cancelled.
- Chain-triggered abilities can apply their normal eligible effects. However, chain-triggered damage does not create another damage event, so it cannot trigger abilities that listen for damage dealt or HP loss. Other eligible events, such as healing, Block gain, ailment application, stat increases, cooldown changes, Gold gain, and Maximum HP changes, may trigger their corresponding listeners.
- Battle Start and Battle End abilities are exceptions: they resolve independently, cannot be activated by Chain Trigger, and do not start chains themselves.

## 11. Ranked mode, lives, and Endless

A run begins in Ranked mode with 5 shared lives.

### Ranked

The goal is to win **10 battles** before losing all 5 lives.

- Each Ranked victory adds 1 Ranked win.
- Each Ranked defeat removes 1 life.
- Wins do not restore lives.
- If you reach 10 wins before running out of lives, Ranked is completed.
- If all 5 lives are lost before 10 wins, the Ranked run fails.

After the 10th Ranked win, the game presents a choice:

- **Continue to Endless:** enter Endless with the lives you have left. Lives are not reset.
- **Exit to Main Menu:** end the run and return to the Main Menu.

### Endless

Endless begins after choosing to continue from a completed 10-win Ranked run.

- Your remaining lives carry over.
- Each defeat removes 1 life.
- Endless continues until all lives are lost or the player chooses to leave through an available exit flow.
- Endless defeats do not apply another Ranked result.

The client-side run flow is implemented as local state, but final Ranked score/result verification is reserved for trusted server-side handling later.

## 12. Between battles

When a battle finishes and you return to the Shop Phase:

- The battle result is recorded for the run flow.
- The player's battle Gold reward is carried back to the shop.
- Starting from Day 2, daily income is awarded when entering the Shop Phase.
- The player's tower restores to its full current Maximum HP for the next battle.
- Block and ailments reset.
- Temporary buffs disappear.
- Permanent buffs remain.
- Permanent Maximum HP changes remain.
- Charges refill at the next battle start.
- The shop generates fresh offers unless it was frozen.
- The player can rearrange items, shop, level up, and decide when to begin the next battle.

Permanent bonuses belong to the specific item instance that earned them. Moving that item between the Siege and backpack should not remove its run-long bonuses.

## 13. What is implemented, planned, or still pending

This is a living design reference. A rule being documented does not automatically mean it is implemented.

### Implemented in the current project structure (static review / commits)

- Main Menu → Unit Tag Selection → Trait Selection → Shop Phase → Battle Phase flow.
- Unit Tag selection screen and selection limits.
- Trait candidate selection and three-slot draw flow; trait effects remain unfinished.
- Shop and Siege UI foundations, item storage, and instance identity/recovery work.
- Local Ranked / Endless run progression, 5-life system, 10-win transition choice.
- Core combat-engine foundations and several combat systems.
- Battle Start / Battle End resolution work and player Maximum HP handoff between battles.

### Design requirements not yet fully implemented or verified

- All 17 Unit Tag pools populated across all five rarities.
- Final trait definitions and effects.
- Complete item catalogue and ability coverage.
- Full end-to-end validation of every combat trigger and ability condition.
- Complete visual presentation of all combat stats, HP overcap, Block, ailments, and other battle feedback.
- Trusted server-side Ranked result validation and persistent ranking.
- Full Godot parser, runtime, and Android testing.

### Testing limitation

GitHub static inspection can confirm that code and documentation were committed. It cannot prove that Godot parses every script, that scenes run correctly, or that the game behaves correctly on an Android device. Those checks must be performed in Godot and on-device when the main phone is available.

---

## 14. Quick reference

| Mechanic | Rule |
|---|---|
| Siege size | 3×3, up to 9 items |
| Selected Unit Tags | 10–17 of 17 |
| Rarities | Common, Uncommon, Rare, Epic, Legendary |
| Trait candidates | Choose 15 from 20 |
| Winning traits | 3 independent draws; duplicates allowed |
| Starting Gold | 69 |
| Starting level | Level 1 |
| XP per Gold | 1:1 |
| XP to next level | 56 + (4 × current level) |
| Daily income | 40 + (5 × current level), from Day 2 |
| Shop offers | 10 |
| Rerolls | First 15 cost 3; then +2 per extra reroll |
| Item price growth | 3% compounded per day, rounded up |
| Sell refund | 60% of actual paid price, rounded up |
| Normal battle timer | 60 seconds |
| Overtime | 1% current HP per second for first 10s, then +5 percentage points each 10s |
| Starting Maximum HP | 800 |
| HP overcap | Up to 150% of Maximum HP |
| Starting lives | 5 |
| Ranked goal | 10 wins before all lives are lost |
| After 10 Ranked wins | Choose Endless or Main Menu |

---

**Rule authority:** This document summarizes the current agreed player-facing rules. For low-level combat timing, formulas, and implementation details, see [COMBAT_FOUNDATION.md](COMBAT_FOUNDATION.md). When a rule changes, update both documents so the player guide and technical specification stay consistent.
