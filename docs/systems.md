# Systems (first version, all values in data/*.json)

## Stats
Base attributes: **Strength** (physical damage, max HP), **Agility** (hit chance, dodge, critical), **Spirit** (skill damage, max Ki).
- Max HP = 60 + 8 x level + 4 x STR + gear
- Max Ki = 20 + 3 x SPI + gear
- Attack = 4 + 2 x STR + weapon;  Spirit power = 2 x SPI + charm
- Defence = armour + head;  damage taken = max(1, attack x random(0.9..1.1) - defence / 2)
- Hit chance = 90% + 1% x (AGI - enemy AGI), clamped 60-99%; critical = 5% + 0.5% x AGI, x1.5 damage
- Level up: +3 stat points, +1 skill point; XP needed = 20 x level^1.5

## Fights (classic turns)
Order each round: Ren -> spirit ally (automatic) -> each living enemy. Ren chooses **Attack**, **Skill** (costs Ki),
**Item** (potion) or **Flee** (not in boss stages; counts as defeat without gold loss).
1-3 enemies; Ren taps an enemy to target it. A stage ends when all enemies are down.
Rewards: XP and gold per enemy, sometimes an item.

## Skills (tree with 3 branches, 4 skills each; level requirements 1/3/6/10)
- **Blade**: heavy strikes, armour break, a multi-hit, bleed.
- **Shadow**: dodge buff, crit buff, poison, an attack on all enemies.
- **Spirit**: heal, Ki recovery, a spirit flame, a stronger ally.
Each skill has 3 ranks. Every skill choice is confirmed (tap to see, tap again, Yes).

## Gear
4 slots: **weapon**, **armour**, **head**, **charm**. Shop stock per area (tiers 1-5); bosses drop unique items.
Potions: Life (heal 50%), Ki (restore 50%); max 5 each in a fight.

## Spirit ally
Unlocked after the area 1 boss: a lantern spirit. It acts automatically each round (attack or heal when Ren is low).
Upgrades at the shrine with gold (3 ranks); a Spirit skill makes it stronger.

## Save
Automatic save after every fight, shop action and level-up (Godot user:// = IndexedDB in the browser).
