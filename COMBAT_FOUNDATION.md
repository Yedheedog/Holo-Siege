# Holo Siege — Combat Foundation

**Status:** First combat-engine implementation committed; runtime testing pending  
**Engine:** Godot 4  
**Last consolidated:** 2026-12-08

This document records combat and item rules explicitly confirmed during design discussions. It is the reference for future implementation. It does not mean these systems have already been coded or tested.

- **Confirmed** means the rule has been agreed.
- **Pending** means a detail still needs a decision. Do not silently invent a rule to fill a gap.
- This document may be extended as decisions are made. Avoid asking the user to reconfirm rules already recorded here.

---

## 1. Battle structure and timing

### Confirmed
- A normal battle lasts **60 seconds**.
- Every battle starts with a fresh 60-second timer.
- The battle timer starts when Battle Phase begins. Every equipped item's cooldown timeline begins at Battle Phase start, but no item can launch an attack until the first timer tick's Battle Start priority sequence has completed.
- Each tower resolves its own attacks independently; there is no universal rule that one entire tower always acts first.
- If an item activation or other resolution reduces a tower to 0 HP, the battle ends immediately.
- If both towers reach 0 on the same damage tick, the player wins.
- At the start of every new battle:
  - Both towers restore to their full current Maximum HP.
  - Block resets to 0.
  - Poison, Burn, Bleed, and Shock reset to 0.
  - All temporary item buffs are removed.
  - Permanent item buffs remain.
  - All item Charges refill to their maximum.
  - Every item's cooldown elapsed time resets to 0.
  - The battle timer resets to 60 seconds.

### Battle Start resolution order
- Battle Start abilities trigger on the **first 1-second global timer tick**, after the battle timer has started.
- Battle Start has priority over every other combat action and effect on that first tick. No ordinary item attacks, cooldown launches, ailment ticks, or other combat effects resolve before Battle Start finishes.
- Battle Start abilities activate independently; they do not trigger ability chains.
- Resolve the Player's occupied Siege slots in order, Slot 1 through Slot 9, then resolve the Enemy's occupied Siege slots in order, Slot 1 through Slot 9.
- Empty slots and items without a Battle Start ability are skipped.
- Existing immediate-defeat handling still applies: if a Battle Start effect defeats a tower, the battle stops and remaining Battle Start activations do not resolve.

### Battle End
- When a battle-ending condition occurs, immediately stop normal combat and cancel every unresolved queued attack, Multicast attack, ability chain, and pending combat event. No cancelled event may resolve after Battle End begins.
- Determine the battle outcome from the event that ended combat before running Battle End abilities. Battle End effects do not reverse the win/loss result.
- Battle End abilities resolve independently in paired slot order: Player Slot 1, then Enemy Slot 1; Player Slot 2, then Enemy Slot 2; continue through Player Slot 9, then Enemy Slot 9. Empty slots and items without a qualifying Battle End ability are skipped.
- Trigger wording controls eligibility: **On Battle End** activates after either a win or loss; **On Battle Win** activates only for the side that won; **On Battle Lose** activates only for the side that lost. These checks are evaluated separately for the Player and Enemy.
- Battle End abilities run only in the Battle End phase. They cannot be invoked by normal combat or ability chains, and they do not start ability chains themselves.
- Battle End abilities may change Maximum HP and apply/remove permanent buffs. Maximum HP changes follow the rules in Section 2.
- Battle End ability data uses `max_hp_bonus` for the owning tower's Maximum HP change and `permanent_buffs` as a stat-name-to-amount dictionary for permanent bonuses applied to the source item. These effects do not trigger chains.
- Battle End abilities cannot heal, grant Block, apply ailments (Poison, Burn, Bleed, Shock), restore Charges, add/remove Item Types, or resurrect a defeated tower.
- Permanent buffs created or changed by Battle End abilities persist through subsequent battles until the run ends.
- Between battles, ailments and Block reset, temporary buffs disappear, both towers restore HP, and Charges refill as described above.

### Overtime
- If the normal 60-second timer reaches zero, overtime begins; the battle does not immediately end.
- Overtime damages both towers simultaneously.
- Overtime damage is calculated from each tower’s current HP immediately before that tick.
- Overtime damage is applied through Block first, then HP.
- Overtime damage schedule:
  - First 10 seconds: 1% of current HP per second.
  - After the first 10 seconds, damage increases by 5 percentage points every 10 seconds: 1%, 6%, 11%, 16%, and so on, always using current HP as the percentage base.
- Overtime ends immediately when either tower reaches 0 HP.
- If only the enemy tower reaches 0 first, the player wins.
- If only the player tower reaches 0 first, the enemy wins.
- If both towers reach 0 during the same overtime damage tick, the player wins.
- The percentage base is each tower's current HP immediately before the tick; Maximum HP is not used.

### Pending
- No overtime decisions remain pending.

---

## 2. HP, Maximum HP, and overcap

### Maximum HP
- Maximum HP has a minimum of 1 and no upper limit.
- Permanent Maximum HP increases and reductions persist until the run ends.
- Increasing Maximum HP by X also increases current HP by X, even if the tower is already overcapped.
  - Example: 140/100 becomes 160/120 after +20 Maximum HP.
- Decreasing Maximum HP by X also decreases current HP by X.
- If a Maximum HP reduction causes current HP to reach 0 or below, the tower is defeated immediately.
- If current HP exceeds the new 150% overcap limit after a Maximum HP reduction, current HP is immediately capped to that new limit.

### Overcap
- HP can exceed Maximum HP by up to 50%; the absolute limit is 150% of current Maximum HP.
- Overcap only exists once normal HP is full.
- Normal HP is represented by green; overcap HP is represented by a blue overlay drawn over the green bar.
- The bar's total width never increases for overcap.
- The blue overlay size represents the overcap amount as a percentage of Maximum HP:
  - 110/100 HP: 10% blue overlay.
  - 125/100 HP: 25% blue overlay.
  - 150/100 HP: 50% blue overlay.
- The blue overlay visually fills from right to left on both towers.
- Both towers use the same HP bar orientation.
- Both towers' HP bars drain from right to left for normal green HP.
- When overcap HP takes damage, the blue overcap portion drains from left to right.
- Damage removes overcap HP first; normal green HP is reduced only after overcap is depleted.
- Healing restores normal green HP first. Once normal HP is full, additional healing creates or increases blue overcap HP, up to 150% Maximum HP.
- HP bar changes update instantly; no drain animation.

### HP display
- Display current HP and Maximum HP numerically beside each tower's HP bar, including overcap (example: 160/120).
- HP uses shortened formatting only for values **above 1,000,000**.
- Use one decimal place for shortened values.
- Use uppercase suffixes: K, M, B. Further suffix decisions are pending.
- Example: 1.2M/1.0M.

---

## 3. Block

- Block is a temporary HP pool, not damage reduction or armor.
- Ordinary damage, Burn, and Bleed consume Block before HP.
- Poison bypasses Block.
- Shock does not deal damage.
- All Block sources combine into one shared Block pool; there is no cap.
- Block resets to 0 when a battle ends and at the start of the next battle.
- Block is displayed beneath the ailment icons with a shield icon and its current amount.
- When Block is 0, hide the shield icon and amount.
- A white glow around the HP bar reflects Block as a percentage of Maximum HP. The visual coverage is capped at 100%; brightness stays fixed and coverage changes with Block.
- The glow updates immediately when Block changes.
- Block number formatting:
  - Values below 1,000 are displayed normally.
  - From 1,000 onward, use shortened formatting.
  - Use one decimal place and uppercase suffixes K, M, B (further suffixes pending).

---

## 4. Ailments

Only four ailments exist in the initial system: **Poison, Burn, Bleed, and Shock**. There is no separate Fire/Water/other elemental damage taxonomy.

### Shared tick rules
- All ailments use one global timer that starts at Battle Phase start.
- Ailments trigger every 1 second at global ticks (1s, 2s, 3s, etc.).
- An ailment applied before the next tick triggers on that next tick. If applied exactly on a tick, it waits until the next global tick.
- Each ailment has its own independent stack counter; ailments can coexist.
- New stacks add to existing stacks.
- Each ailment loses 1 stack after its trigger.
- Burn, Bleed, and Shock resolve together at a global tick; Poison resolves last.
- Burn and Bleed always trigger on the same global tick. Their damage stacks are added together into one combined damage packet per tower, and that packet consumes Block once before HP.
- Burn and Bleed each lose 1 stack after contributing to the combined packet.
- If an ailment tick reduces a tower to 0 HP, the battle ends immediately and remaining ailments in that tick do not resolve.
- If both towers reach 0 on the same tick, the player wins.
- Ailment icons and stack counts appear beside each tower in the lower area. No countdown is displayed. Hide an ailment icon when its stack count reaches 0.
- There are no ailment resistances in the initial version.

### Poison
- Poison damage equals its current stack count on each tick, then Poison loses 1 stack.
- Poison bypasses Block and damages HP directly.

### Burn and Bleed
- On each global tick, calculate Burn damage from its current stack count and Bleed damage from its current stack count.
- Add those amounts together into one combined damage packet for that tower.
- Apply the combined packet once, consuming Block first and then HP.
- After the combined packet is applied, Burn and Bleed each lose 1 stack.
- Example: 5 Burn + 7 Bleed = one 12-damage packet. If the tower has 10 Block, Block falls to 0 and HP loses 2.

### Shock
- Shock deals no damage.
- Each Shock stack adds 0.01 seconds of delay before an enemy random item can successfully launch.
- The same enemy item may be delayed repeatedly.
- Shock can delay an item even if it is already ready.
- Accumulated Shock delay clears when the affected item next successfully launches.
- Shock loses 1 stack every second like the other ailments.

---

## 5. Damage, Crit, and Crit Resistance

### Damage
- Damage bonuses are added to base Damage before the Crit multiplier.
- Example: base Damage 10 plus 5 Damage becomes 15, then a 2x Crit deals 30.
- Negative Damage causes no physical damage (treated as 0), but all other item effects still resolve, including ailments, Heal, Block, and special abilities.
- An item with negative Damage can still Crit and apply Crit-scaled ailment stacks.
- A normal 0-damage hit displays a white 0. A critical 0-damage hit displays a red 0 and plays the normal Crit visuals and sound.

### Crit Chance
- Raw Crit Chance may be below 0% or above 100%.
- Effective Crit Chance is clamped to 0–100%.
- A negative raw value remains negative for display/calculation until bonuses raise it above 0.
- Example: 30% base minus 50% = -20% raw, effective 0%; then +30% gives 10% effective.
- Crit Chance bonuses add directly to base Crit Chance.
- Each Multicast attack rolls Crit independently.

### Crit Multiplier
- Default Crit Multiplier is 2x.
- Crit Multiplier bonuses are additive to the default 2x; e.g. +0.5 produces 2.5x.
- Crit Multiplier has a minimum effective value of 1.1x and no upper limit.
- Penalties can reduce it but never below 1.1x.

### Crit Resistance
- Crit Resistance reduces bonus Crit damage and bonus ailment stacks; it does not reduce the enemy's Crit Chance.
- Formula: Final Crit Damage = Base Damage + (Bonus Crit Damage × (1 - Crit Resistance)).
- Example: base damage 100 with default 2x Crit has 100 bonus damage; 50% Crit Resistance reduces final damage to 150.
- For ailments on Crit: multiply the normal ailment amount by Crit Multiplier, then reduce only the bonus stacks using Crit Resistance. Round the resulting fractional bonus reduction upward as agreed; a fractional result such as 0.1 rounds up to 1.
- Crit Resistance may be negative with no lower limit. Negative resistance increases the bonus portion of Crit damage and Crit ailment stacks.
- Raw Crit Resistance may exceed 100%; its effective reduction is capped at 100%.

---

## 6. Cooldown and Multicast

### Cooldown
- Each item has its own independent cooldown timer.
- Cooldown begins at the start of Battle Phase, not after the first attack.
- Example: a 5-second cooldown launches its first activation when 55 seconds remain on the normal battle timer.
- Cooldown has a minimum of 1 second, even after reductions, and no upper limit.
- Positive Cooldown bonus increases cooldown (slower); negative Cooldown reduces cooldown (faster).
- When an item's original activation launches, that item immediately enters cooldown.

### Multicast
- Total attacks per base activation = 1 + Multicast.
- Multicast 1 means 2 attacks; Multicast 2 means 3 attacks.
- Every Multicast attack is a full additional attack, including damage, independent Crit roll, ailments, healing, Block, Lifesteal, and special effects.
- Multicast attacks launch sequentially, 0.1 seconds apart.
- The first/original attack launches and starts cooldown immediately; additional Multicast attacks continue launching at 0.1-second intervals while cooldown runs.
- Each item is capped at 10 attacks per second (0.1-second interval); Multicast cannot bypass this cap.
- Items that become ready at the same time launch together, but effects resolve sequentially by slot order. Each item's full effects resolve before the next slot's effects.

---

## 7. Charges

- Charge is optional.
- An item without a Charge stat has unlimited activations.
- An item with Charge can activate only the defined number of times until Charges are restored.
- Charge is consumed once per original/base activation, not once per Multicast attack.
  - Example: 3 Charges with Multicast 2 gives 3 base activations and 9 total attacks.
- At 0 Charges, the item is inactive unless another source restores Charges.
- An item cannot restore its own Charges; restoration must come from another item/effect.
- When an item reaches 0 Charges, its remaining cooldown is cleared and its cooldown timer stops.
- When it receives Charge again, cooldown restarts from 0 elapsed time (full cooldown).
- Charge restoration can target an item already at full Charges; it cannot exceed maximum Charges, but the restoring effect still triggers normally.
- Temporary Charge increases add to current and maximum Charges and last for the current battle only.
- Permanent Charge increases add to current and maximum Charges for the remainder of the run.
- At battle end / next battle start, Charges refill to maximum.
- Permanent and temporary Charge increases must be tracked separately.

### Pending
- Exact handling when temporary Charge capacity expires at battle end, including any unused temporary Charges.
- Exact behavior of negative Charge bonuses: current Charges are reduced and may reach 0, but the effect on maximum Charges and temporary/permanent capacity needs a precise rule.

---

## 8. Healing and Lifesteal

### Healing
- Healing can raise HP to 150% of Maximum HP.
- Normal HP must be full before overcap HP exists.
- Healing below Maximum HP restores normal HP first.
- Once normal HP is full, additional healing creates or increases overcap HP, up to the 150% cap.
- If current HP is already above normal Maximum HP, healing adds to overcap until the cap.
- If current HP is already at the overcap cap, healing does not increase HP, but the item still triggers normally.
- Negative Heal is reverse healing: it damages the item's own tower, consuming its Block first and then HP.

### Lifesteal
- Lifesteal restores HP only up to normal Maximum HP; it cannot create overcap HP.
- Lifesteal is calculated from total damage dealt, including damage absorbed by enemy Block.
- Example: 20 damage dealt, 15 absorbed by Block and 5 to HP, with 50% Lifesteal heals 10 (subject to the normal Maximum HP cap).
- Negative Lifesteal does nothing: no healing and no self-damage.

### Negative Block
- Negative Block provides 0 Block and causes no self-damage.

---

## 9. Item identity, tags, rarity, and types

- Every item belongs to exactly one fixed Unit Tag. Its Unit Tag cannot be changed.
- Every item has one or more Item Types.
- Consumables may add Item Types to an item; there is no limit on how many types an item may have.
- Added Item Types last for the whole run.
- Unit Tag and Rarity are fixed and cannot be changed during a run.
- Rarity determines the item's rarity tier; Unit Tags determine which tag-specific item pools are eligible for the shop.
- Selecting Unit Tags determines which tag-specific pools can appear in offers and rerolls. Unselected tags must not appear in regular offers or rerolls.
- Each of the 17 Unit Tags has its own item pool containing all five rarities: Common, Uncommon, Rare, Epic, Legendary.
- An item may combine Damage, any of the four ailments, Heal, and Block.

---

## 10. Item abilities, targets, triggers, and positions

### Targets
Special effects may target:
1. The item itself.
2. Other friendly items.
3. The enemy Siege tower.
4. Multiple target categories, depending on the ability.

- A positional effect such as "to the left" targets only the immediately adjacent slot.
- If that adjacent slot is empty, the effect does nothing. It does not search for the nearest occupied slot.
- Items cannot move during Battle Phase.

### Supported triggers
- When the item activates.
- When the item deals damage.
- When the item Crits.
- When another item activates.
- When the item receives damage.
- At Battle Start.
- At Battle End.

### Ability condition system (confirmed 2026-12-05)

- Ability conditions are data-driven and reusable; do not hardcode each positional/tag/type check as a one-off item mechanic.
- Conditions support Unit Tag, Item Type, position, item stats, tower HP/Maximum HP/HP percentage, Block, tower ailment stacks, item active state/remaining Charges, item buffs/statuses, permanent-versus-temporary buff state, trigger counts, empty Siege slots, and whole-board counts.
- Rarity is not an ability condition; it is used by Shop Phase appearance rates only.
- Item Type conditions inspect the item's complete current Item Type set. A Type added by a Type Potion is treated exactly like an original Type.
- An item may have any combination of Item Types. AND conditions may require multiple Types on the same item. OR conditions succeed when any listed condition succeeds. NOT conditions invert the specified condition.
- AND requires every condition; OR requires at least one. Combined expressions must preserve explicit grouping rather than relying on ambiguous operator precedence.
- Positional checks follow each ability's exact wording. "To the left" checks only the immediately-left slot; "to the right" checks only the immediately-right slot; above/below check only that slot. "Adjacent" checks the four orthogonal slots (up, down, left, right), never diagonals. Other wording such as "to the side" is interpreted per that ability's explicit wording, not by a universal default.
- A specifically named single slot is checked once. If the ability says "adjacent" and applies an effect per matching item, each matching occupied orthogonal slot counts independently. Empty required slots fail their condition; never search for the nearest occupied item.
- Whole-board counts inspect only the owning player's own 3×3 Siege, not the enemy Siege. Conditions can count empty slots, items with a specified Item Type, and items with a specified Unit Tag.
- Conditions can inspect current item stats and tower state. Trigger counters are supported. Crit-count, ailment-infliction-count, consumable-use-count, and number-of-Types conditions are not supported.
- Conditions can check whether another item has Charges remaining or has run out, and can inspect its current statuses/buffs, distinguishing permanent from temporary buffs.
- Board-dependent effects recalculate during Shop Phase before Battle Phase. Once Battle Phase starts, the calculated values remain fixed until the next Shop Phase.
- Consumables are one-use Shop Phase items dragged and dropped onto a target item. They may target any item unless their own description restricts the target. Each use is permanently spent; selling the target never refunds a consumable.
- Consumable effects last for the entire run, move with the target item instance, and disappear if that item is sold. Multiple consumables may be applied to one item without a limit; identical numeric effects stack additively without a cap or diminishing returns unless an item's own rule says otherwise.
- Type Potions are separate one-Type consumables, usable only in Shop Phase. An item may gain every different Item Type. A Type already present is not added again and the potion is not consumed. Added Types count as original Types for all ability conditions.
- Type Potion additions and other consumable bonuses belong to the item instance, never the Siege slot. Moving the item preserves them; selling it removes them permanently.

### Ability chains and event propagation (confirmed 2026-12-05)

- An ability may immediately trigger another friendly item ability during Battle Phase, ignoring that item's normal cooldown.
- Chain activation resolves the target's ability only. It does not perform a normal attack, start/change its normal cooldown, consume a Charge, or activate Multicast.
- An item with 0 remaining Charges cannot be chain-activated. An item with unlimited Charges is eligible.
- Chain-triggered abilities are restricted to their owner's Siege. They cannot trigger Battle Start or Battle End abilities.
- An item instance cannot directly chain-trigger itself. This restriction is by item instance, not item name; duplicate copies are independent.
- A chain may revisit earlier item instances and may repeat indefinitely as an intentional combo mechanic. Different branches are independent. If one branch cannot continue, other branches continue.
- One source may trigger multiple target abilities. Targets resolve in Siege slot order. If multiple branches trigger the same target, it activates once for each branch; do not deduplicate.
- If a tower is defeated, all chain branches stop and all unresolved queued abilities are cancelled.
- If one branch's target ability conditions fail, only that branch ends; other branches continue.
- Chained abilities resolve immediately before the next normal item activation.
- Chain-triggered abilities may apply normal effects, including damage, healing, Block, ailments, buffs, cooldown reduction, Gold, and Maximum HP changes.
- Chain-triggered damage contributes to Lifesteal but does not emit a further damage event and cannot trigger abilities listening for damage dealt/HP loss. Poison, Burn, and Bleed ticks also do not emit HP-loss trigger events.
- Chain-triggered healing, Block gain, ailment application, stat increases, direct cooldown changes, Gold gain, Maximum HP changes, and HP-loss events from eligible non-ailment sources may trigger abilities listening for those event types.
- Charge restoration does not emit a Charge-gain trigger event. Shock's launch delay does not emit a cooldown-change event.
- Normal attacks and ordinary in-battle triggers remain governed by their existing combat rules; the event exclusions above specifically define chain propagation.

### Buff duration and stacking
- Buffs are temporary by default and last only for the current battle.
- If an ability explicitly says **Permanent**, its bonus lasts until the run ends.
- Permanent ability bonuses have no default stacking limit.
- Buffs from multiple sources stack additively.
- Damage bonuses add to base Damage before Crit multiplier.
- Temporary Damage bonuses apply to every attack, including Multicast, for the rest of the current battle.
- Repeated Damage buffs stack additively without a default limit.
- Permanent and temporary Damage bonuses combine.
- Temporary positional buffs apply to the immediately adjacent target item for the rest of the battle.
- Permanent positional buffs attach to the recipient item and remain with it if it is moved during Shop Phase.
- If the donor item is sold, bonuses it already granted remain on the recipient.
- If the recipient item is sold, buffs attached to that item disappear; they do not transfer to a replacement.
- Each copy of an item tracks its own stats and buffs independently.
- All temporary buffs are removed immediately when the battle ends.
- Permanent buffs persist across battles within the same run.

### Item detail panel
- Tapping an item shows its current combined stats, including permanent and current-battle temporary buffs.
- Show totals only; do not show source-by-source breakdown.
- Hide zero stats/icons.
- Show negative stats.
- There is no universal lower limit for stats; for example, Damage may reach -1,000,000.

---

## 11. Item copies and economy

### Player economy and progression (confirmed 2026-12-04)

- Starting Gold is **69** at the beginning of a new run.
- XP required to reach the next level is `Max_XP = 56 + (4 × Current Level)`.
- Remaining XP is `max(0, Max_XP - Current XP)`.
- Instant Level-Up costs `ceil(Remaining XP × 1.0)`; Gold Per XP is **1.0** (1 Gold = 1 XP).
- Daily income is `40 + (5 × Current Level)` Gold.
- No income is paid on Day 1. Income is awarded when entering the Shop Phase from Day 2 onward, after each completed battle, including losses.
- The income uses the player's level when entering that Shop Phase.
- Rerolls cost **3 Gold** for the first 15 rerolls in each Shop Phase. Beginning with reroll 16, the cost increases by **2 Gold per additional reroll**: 16th = 5, 17th = 7, 18th = 9, etc.
- The reroll counter resets on entering a new Shop Phase. Leveling up does not reset it.
- **Freeze:** tapping Freeze locks the current shop offers and carries those exact remaining offers into the next Shop Phase. While frozen, Reroll is blocked.
- **Unfreeze:** tapping Unfreeze unlocks the current offers without changing them. The player may then manually tap Reroll; offers never refresh merely because the player unfreezes.
- On entering the next Shop Phase after a battle, generate a fresh offer set only if the shop is not frozen. If frozen, preserve the remaining offers. The frozen state remains active until the player explicitly unfreezes.
- XP is awarded after every completed battle when entering the next Shop Phase: **15 XP for a win** and **11 XP for a loss**.
- XP carries over across level-ups. Battle XP automatically levels the player up whenever Current XP reaches the current level requirement; repeat as many times as the XP total allows. Each level-up subtracts that level's XP requirement from Current XP, then checks the next level's requirement. Do not reset XP to zero. The instant Level-Up button pays only the remaining XP gap, then applies the same carry-over subtraction.
- Item prices continue to increase by 3% compounded each day and round up, as specified above.
- Shop offer buttons now display the calculated purchase price. Purchase reads the existing catalogue `cost` as Base Cost, applies `ceil(Base Cost × 1.03^(Day - 1))`, checks available Gold, deducts the price only on successful purchase, and then moves the item into the backpack. An unaffordable purchase leaves Gold, offer, and backpack unchanged.

### Copies
- Multiple copies of the same item are allowed.
- Each copy has independent cooldown, Charges, stats, and effects.

### Prices
- Item Cost is a fixed base price on Day 1.
- Item prices increase by 3% compounded each day.
- Formula: Price = Base Cost × 1.03^(Day - 1).
- Price rounds up to the next whole number.
- A new day begins immediately upon entering Shop Phase.
- Selling refunds `ceil(actual purchase price × 0.60)`, rounded up to the next whole Gold. The actual purchase price is stored on each item instance, so later daily price increases do not affect its refund.

---

## 12. Battle UI rules

- Siege board has 9 slots in a 3×3 grid.
- Battle target is the enemy Siege tower's single shared HP and Block pool; attacks do not target individual enemy items.
- Both towers display HP bars and numeric current/max HP.
- Both HP bars use the same orientation and normal HP drains right-to-left.
- Overcap is a blue overlay drawn over green; its visual fill direction is right-to-left, while damage drains the blue overcap portion left-to-right.
- HP changes update instantly.
- Ailment icons with stack counts appear beside each tower in the lower area; no countdown is shown.
- Block appears beneath ailment icons with a shield icon and number; hide it at 0.
- White HP-bar glow indicates Block as a percentage of Maximum HP, with coverage capped at 100% and fixed brightness.
- Battle timer displays the 60-second normal phase, followed by overtime when applicable.

---

## 13. Run and ranking rules

- There is one game mode: Ranked. A run begins in the Ranked phase and transitions to Endless after ranked success.
- Each run starts with 5 shared lives.
- Every lost battle subtracts 1 life in both Ranked and Endless.
- Ranked objective: reach 10 wins before losing all 5 lives.
- If 10 wins are reached first, award +1 rank point exactly once and enter Endless with the remaining lives; do not reset lives.
- If lives reach 0 before 10 wins, subtract 1 rank point and end the run.
- In Endless, every loss still costs 1 life. Continue until lives reach 0; then end the run without another rank change.
- Example: reach 10 Ranked wins with 2 lives remaining, then lose twice in Endless; the run ends, and the earlier +1 rank point remains.
- Rank point floor has not been specified; do not assume a nonnegative floor.
- Result validation, lives, snapshots, and ranking are intended for trusted server-side handling later. The client must not write score directly.

---

## 14. Data-driven item content and live updates

### Permanent item IDs
- Every item has a unique, permanent ID using lowercase letters, numbers, and underscores (snake_case), for example `sora_mascot_001`.
- An item's ID never changes when its display name, stats, description, artwork, or ability data changes.
- Existing saves and item references use the permanent ID, never the display name or filename-derived display text.
- A deleted item ID must never be reused for a different item.

### Item file structure
- Item definitions are stored as individual JSON files, grouped by rarity.
- Item artwork is stored as individual PNG files, grouped by the same rarity and using the matching item filename.
- Planned content layout inside one Supabase Storage bucket:
  ```
  items/
    common/item1.json
    common/item2.json
    uncommon/item3.json
    rare/item4.json
    epic/item5.json
    legendary/item6.json

  pictures/
    common/item1.png
    common/item2.png
    uncommon/item3.png
    rare/item4.png
    epic/item5.png
    legendary/item6.png

  patches/
    manifest.json
    patch_notes.json
  ```
- The JSON file is the source of truth for item identity, Unit Tag, Rarity, Item Types, stats, Charges, and special ability data.
- The PNG is the item's artwork. Matching rarity folder and filename connect the image to its JSON definition.
- Item special abilities must also be described in JSON using reusable effect types already supported by the combat engine.
- The game should load item definitions from the content files rather than requiring a hardcoded item catalogue entry for every new item.
- The game should use the patch manifest as the authoritative file index, rather than depending on an unverified assumption that Storage folder listing will discover every item.
- Adding an item that uses existing supported effect types should require only new content files and a manifest/patch update, not a game-code change.
- A genuinely new effect mechanic or unsupported effect type may still require a game-code/APK update.

### First playable item set
- The first playable prototype uses the 10 Mascot items supplied in the item spreadsheet: Sora, Roboco, Suichan, Miko, AZKi, Hachama, Oyaku, Korone, Mel, and Aki.
- All 10 are Common rarity and Item Type Mascot.
- Sora, Roboco, Suichan, Miko, and AZKi belong to JP: Gen 0.
- Hachama, Oyaku, Korone, Mel, and Aki belong to JP: Gen 1.
- Their prototype definitions are currently stored in `item_catalogue.gd` with permanent IDs, costs, base stats, and structured ability metadata. The unused generated 85-item placeholder catalogue and unused shop placeholder-name list have been removed.
- The first shop pool therefore contains only these real Mascot definitions, filtered by the player's selected Unit Tags. Other Unit Tag item pools will be added later.
- The original 10 Mascot items have first-pass implementations in `combat_engine.gd`; the reusable condition/chain system and expanded item set are being added in the 2026-12-05 combat update. Runtime verification remains pending.
- The future Supabase JSON content pipeline remains planned and is not implemented by this prototype catalogue change.

### Supabase Storage and access
- Use one Supabase Storage bucket for game content: item JSON, item pictures, patch manifest, and patch notes.
- Game content is publicly readable/downloadable by players.
- Uploading, replacing, and deleting content is restricted to the developer through authenticated management access; players receive read-only access.
- Supabase Storage is the selected live content delivery source for this project.

### Automatic patch delivery
- The game automatically checks for content updates when it starts.
- Automatic downloads work over both Wi-Fi and mobile data.
- Download only new or changed content files where possible; do not redownload the entire catalogue for every small patch.
- The game validates all downloaded item files and associated patch data before accepting a patch.
- Validation checks include required fields, field formats, stat validity, duplicate item IDs, valid Unit Tags and rarities, supported effect types, and valid ability data.
- **Atomic patch rule:** if even one item file or required patch component fails validation or download, reject the entire patch and preserve the last known-good content version.
- Downloaded content is staged separately and becomes active only after the player exits and restarts the game. An ongoing run/session must continue using the content version it started with.
- Cache the active content and patch notes locally so previously downloaded content and historical notes remain readable offline.
- Ordinary item additions, stat changes, and ability data using existing effect types should not require a new APK.

### Patch versions and notes
- Use semantic version numbers such as `1.0.1`, `1.0.2`, `1.1.0`, and `2.0.0`.
- Patch Notes are accessible only through a button in the main menu; do not automatically open a popup.
- Show a red notification dot on the Patch Notes button when unread patch notes are available. Clear the unread indicator after the player opens/reads the notes.
- Display patch notes as one chronological list, newest first; do not divide them into categories.
- Players can browse older patch notes.
- Store downloaded patch notes locally so all previously downloaded versions remain readable offline.
- The patch manifest identifies the current content version and the files included/changed in a patch. Patch notes describe the changes for that version.

### Implementation status
These are agreed architecture and product requirements, not completed implementation. The Supabase bucket, JSON loader, manifest, validator, downloader, local cache, patch-notes UI, and live update workflow still need to be built and tested.

---

## 15. Remaining design decisions

Do not ask again about rules already marked confirmed above. Ask one focused question at a time only when a pending decision is needed for the next implementation step.

Current known pending items:
1. Negative Charge effect on maximum/current capacity.
2. Expiration behavior for temporary Charge increases and unused temporary Charges.
3. ~~Selling-price rounding.~~ Confirmed: refunds round up to the next whole Gold.
4. Number suffixes beyond B (T or another convention).
5. Any further implementation details discovered while building and testing combat.


---

## 16. Combat engine and expanded catalogue implementation (2026-12-05)

- The original ten Mascot entries remain in the catalogue.
- Added the supplied JP Gen2, JP GAMERS, JP Gen3, and JP Gen4 items, including the two consumable definitions Asacoco Injections and Ebifrion. New item IDs are permanent snake_case IDs; new entries currently use Common as a provisional rarity because the supplied expanded CSV did not include a Rarity column; confirm rarity assignments before treating shop appearance rates as final.
- Added first-pass combat implementations for the new non-consumable item effects: Aqua's Block gain, Shion's left-Magic condition and enemy Poison, Ayame's Crit-triggered Bleed, Choco's Poison-scaled healing, Subaru's right-side Charge restoration, Mio/Rushia's side-Magic healing, Pekora's bottom-Mascot Multicast buff, Noel's Block, Marine's battle Gold tracking, Watame's side-Weapon Block, Towa's adjacent JP Gen4 Burn count, Luna's cooldown reduction, and Kanata's left-item Damage buff. Items with no supplied special ability retain an empty ability definition.
- Consumable definitions are present in the catalogue and excluded from random enemy battle lineups. A first-pass Shop Phase tap/detail, 1-second hold-drag/drop, confirmation, run-long item-instance bonus, and battle handoff implementation is now committed. Type Potion catalogue/UI behavior remains excluded from Version 1.0 and unimplemented.
- Added ability_condition_system.gd as a reusable first-pass evaluator for positional checks, Unit Tags, Item Types (including multiple Types on one item), stat comparisons, tower HP/HP percentage/ailments, Charges, active state, buffs, trigger counts, empty slots, and own-board Type/Tag counts. Its schema and edge cases still need expansion and Godot validation.
- Added first-pass chain-target resolution in combat_engine.gd: explicit chain targets resolve by Siege slot order; chain activations run the target ability without a normal attack, cooldown start, Charge spend, or Multicast; zero-Charge items are ineligible; Battle Start/End abilities are excluded; self-targeting is blocked; branches are not deduplicated; tower defeat cancels further processing. A high emergency execution budget prevents accidental runaway loops; this is a software safety circuit, not an intended gameplay chain cap.
- The full event-propagation matrix (healing, Block, ailments, stat changes, cooldown, Gold, Maximum HP, and excluded damage/Charge/Shock events) is documented as the target behavior but is not yet fully wired into engine events.
- The 60-second timer and overtime logic remain first-pass implementation only. The engine, new items, condition evaluator, and chain behavior have not been parsed, run, or tested in Godot. Runtime testing, balancing, event propagation, consumable application, item-instance persistence, and edge-case verification remain required.


## Version 1.0 shop interaction and consumables (implementation pass)

- Item buttons on the Siege board and in the backpack support tap-to-open-details and a 1-second hold-to-drag gesture.
- The detail panel shows the item's name, Unit Tag, Item Type(s), rarity, and nonzero current stats. Run-long consumable bonuses are included in the displayed stat totals.
- Tapping another item switches the detail panel to that item. Tapping elsewhere closes the panel. Beginning a drag closes the panel.
- Normal items use the same drag interaction to move or swap between Siege slots and backpack positions. Moving an item preserves its unique item-instance ID.
- A purchased consumable enters the backpack. Dragging it onto a non-consumable item opens a confirmation dialog showing the consumable name, effect, and target item name.
- **Yes** applies the supported effect immediately during Shop Phase and removes the consumable. **No** closes the dialog without moving or consuming the item; it remains in its original backpack position.
- If the target is invalid or the effect cannot be applied, the consumable is not consumed.
- Item-instance records are stored separately from catalogue definitions. The current instance record stores run-long stat bonuses and an added_item_types array for future compatibility. Instance IDs travel with items between the backpack and Siege.
- The Battle Phase passes player instance data to the combat engine, which merges run-long stat bonuses into the corresponding battle item while preserving the board's 3×3 slot positions.
- Version 1.0 includes the supplied Asacoco Injections (+3 Burn, +3 Bleed) and Ebifrion (+6 Heal) consumables. Type Potions are excluded from Version 1.0 and remain a possible post-launch feature.
- This is a code implementation pass only. Godot parsing, touch-device behavior, drag target geometry, dialog behavior, scene transitions, and consumable combat results still require in-engine testing.


## Version 1.0 item selling (implementation pass, 2026-12-05)

- During Shop Phase, tapping an owned item in either the Siege grid or backpack opens its item detail panel. The panel includes a **Sell** button and displays only the calculated selling refund; it does not display the original purchase price.
- Tapping **Sell** opens a Yes/No confirmation dialog naming the item and showing the Gold refund. **Yes** sells the item; **No** cancels without changing the item or Gold.
- Refund is calculated from the item's actual recorded purchase price: `ceil(purchase_price × 0.60)`. The refund rounds up to the next whole Gold.
- The purchase price is stored on the individual item-instance record at purchase time. Day-based catalogue price increases after purchase do not change that item's refund.
- A successful sale immediately removes the item from either inventory location, frees its Siege slot if applicable, and adds the refund to Gold. Gold has no maximum limit.
- Selling is available even while the shop is frozen. The Sell button exists only in the Shop Phase; it is not available during Battle Phase.
- Permanent bonuses are stored on recipient item instances. Selling a donor does not remove bonuses already granted to recipients. Selling a recipient removes that item's own instance record and therefore its attached bonuses; bonuses do not transfer to another item.
- Holo Siege has not been released and has no real legacy player purchases or released player saves to migrate. No purchase-price migration or fallback is needed for Version 1.0. Every purchase records the exact Gold paid on its item instance, and every sale refund is calculated from that recorded amount.
- This is a code implementation pass only. Godot parsing, touch interaction, confirmation behavior, Gold updates and sale behavior still require in-engine testing.


## Shop Freeze and offer refresh correction (implementation pass, 2026-12-05)

- Tapping Freeze locks the current remaining offers and preserves them across the next Battle Phase into the following Shop Phase.
- While frozen, manual Reroll is blocked.
- Tapping Unfreeze unlocks the current offers but does not alter them. The player must manually tap Reroll to replace them.
- When returning from a battle, a fresh offer set is generated automatically only if the shop is not frozen. The frozen toggle remains active until the player explicitly unfreezes.
- This is a code implementation pass only. Godot parsing, scene-transition behavior, and Android interaction still require in-engine testing.
