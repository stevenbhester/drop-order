# Level scores

Written by `tools/engine/review.py` from `build/lm score`. What the numbers mean is in `design/level_engine.md`.
They come from a model of a player, not from players: use them to compare levels with each other.

## Before and after

Medians. **Partial plans**: what an experienced player has to hold in their head. **Wrong plans**: how many they'd work
through before the answer. **First plan**: how often the first idea is right. **Drives**: failed drives for the player
the level is scored for (someone who has to drive it to find out).

| Levels | OG 100: answers | partial plans | wrong plans | first plan | drives | Now: answers | partial plans | wrong plans | first plan | drives |
|---|---|---|---|---|---|---|---|---|---|---|
| 5–20 | 1 | 8 | 0.6 | 38% | 1.2 | 1 | 15 | 1.7 | 17% | 2.2 |
| 21–40 | 1 | 16 | 1.8 | 25% | 2.9 | 1 | 45 | 4.7 | 5% | 7.3 |
| 41–68 | 1 | 11 | 0.8 | 39% | 0.8 | 1 | 51 | 5.9 | 3% | 8.6 |
| 69–90 | 1 | 13 | 1.2 | 27% | 0.9 | 1 | 56 | 6.5 | 2% | 9.0 |
| 91–100 | 1 | 196 | 11.8 | 2% | 19.5 | 1 | 201 | 14.0 | 0% | 22.5 |

## By zone

| Zone | Levels | Difficulty | Devious | Complexity | Fun | Flavours |
|---|---|---|---|---|---|---|
| The Suburbs | 1–20 | 2.2 | 2.2 | 3.3 | 5.0 | intro, longcon, decoy, practice, twodoor, melter, gauntlet, breather, knot |
| The City | 21–40 | 4.7 | 4.3 | 4.6 | 7.4 | intro, restock, melter, decoy, twodoor, gauntlet, longcon, sorter, twin |
| Frostbite Pass | 41–47 | 4.7 | 4.2 | 5.1 | 6.5 | intro, decoy, twodoor, melter, breather, longcon |
| Harbour Lights | 48–54 | 5.4 | 4.9 | 5.0 | 7.6 | restock, twodoor, melter, longcon, breather, knot |
| Neon Alley | 55–61 | 5.5 | 5.2 | 4.6 | 7.8 | intro, park, melter, twodoor, breather, gauntlet |
| Orchard Hills | 62–68 | 6.0 | 5.4 | 5.2 | 8.3 | decoy, melter, twodoor, restock, knot, park |
| Detour City | 69–75 | 5.7 | 5.1 | 5.1 | 6.8 | intro, longcon, melter, sorter, twodoor, breather, gauntlet |
| Thunder Mesa | 76–83 | 6.2 | 5.6 | 5.2 | 8.1 | decoy, park, melter, twodoor, breather, longcon |
| Skyline Summit | 84–90 | 6.1 | 5.3 | 5.6 | 7.7 | restock, longcon, hoard, twodoor, melter, twin, gauntlet |
| The Long Haul | 91–95 | 8.7 | 6.9 | 6.7 | 8.6 | decoy, longcon, melter, sorter, gauntlet |
| Death Valley | 96–100 | 8.9 | 6.2 | 8.0 | 7.1 | hoard, gauntlet, twodoor, sorter |
| Wreckers' Row | 101–111 | 5.6 | 5.1 | 5.0 | 7.2 | intro, decoy, twodoor, breather, melter, longcon, knot, restock, gauntlet |
| Tipping Point | 112–122 | 6.3 | 5.5 | 5.5 | 8.1 | intro, decoy, longcon, breather, melter, restock, sorter, twin, gauntlet |
| Rickety Wharf | 123–133 | 6.0 | 5.1 | 5.9 | 7.8 | intro, restock, decoy, park, melter, hoard, longcon, breather, knot, gauntlet |
| Duplex Heights | 134–144 | 6.3 | 5.5 | 5.4 | 8.0 | intro, decoy, twodoor, breather, melter, restock, sorter, park, gauntlet |
| Ring Road | 145–156 | 6.3 | 5.5 | 5.7 | 7.7 | intro, decoy, knot, breather, melter, twodoor, restock, sorter, twin, gauntlet |
| The Extra Mile | 157–169 | 8.8 | 6.9 | 6.9 | 8.7 | decoy, twodoor, melter, restock, knot, sorter, hoard, longcon, gauntlet |

## Series checks

- Level 13 (Second Thoughts) has 2.8 wrong plans to work through; the plan wanted 4.5–7.0.
- No spike between levels 4 and 13.
- Level 14 (Downtown) has 1.6 wrong plans to work through; the plan wanted 2.6–4.2.

## Every level

Drives are failed drives for a new player / a regular / an expert who each have to drive it to find out.
Doors: houses with a single door, of all houses. ★ is a hazard-tape challenge level; ◆ a mind-melter.

| # | Title | Tier | Kind | Answers | Partial plans | Wrong plans | First plan | Drives (new / regular / expert) | Doors | Packages | Difficulty | Devious | Complexity | Fun | Melt |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | First Drop | tutorial | intro | 1 | 2 | 0.0 | 100% | 0.0 / 0.0 / 0.0 | 1 of 1 | 1 | 0.0 | 0.0 | 1.0 | 1.4 | 0.0 |
| 2 | Next In Line | tutorial | intro | 1 | 3 | 0.0 | 100% | 0.0 / 0.0 / 0.0 | 1 of 2 | 2 | 0.0 | 0.0 | 1.4 | 1.4 | 0.0 |
| 3 | Burning Rubber | tutorial | intro | 1 | 3 | 0.0 | 100% | 0.1 / 0.0 / 0.0 | 2 of 2 | 2 | 0.0 | 0.0 | 1.6 | 1.4 | 0.0 |
| 4 | Save the Road | tutorial | intro | 1 | 3 | 0.0 | 100% | 0.6 / 0.6 / 0.6 | 1 of 2 | 2 | 0.0 | 0.0 | 1.6 | 1.4 | 0.0 |
| 5 | Shortcut | easy | longcon | 2 | 6 | 0.8 | 15% | 1.3 / 1.3 / 1.3 | 1 of 3 | 3 | 1.2 | 1.4 | 2.1 | 4.3 | 0.0 |
| 6 | Rush Hour ★ | easy | decoy | 1 | 14 | 1.9 | 17% | 2.0 / 1.9 / 1.1 | 0 of 5 | 5 | 2.5 | 2.6 | 3.5 | 5.1 | 0.0 |
| 7 | Victory Lap | tutorial | practice | 1 | 8 | 1.1 | 28% | 1.2 / 1.2 / 1.2 | 1 of 4 | 4 | 1.6 | 1.8 | 2.2 | 5.2 | 0.0 |
| 8 | Wrong Turn Lane | tutorial | practice | 1 | 11 | 1.1 | 22% | 1.8 / 1.6 / 1.6 | 2 of 5 | 5 | 1.5 | 1.7 | 2.7 | 5.7 | 0.0 |
| 9 | Double Order | easy | intro | 2 | 7 | 0.5 | 50% | 1.5 / 1.5 / 1.5 | 0 of 4 | 7 | 0.7 | 0.8 | 3.6 | 4.3 | 0.0 |
| 10 | Seconds, Please | tutorial | practice | 1 | 9 | 1.3 | 23% | 2.1 / 2.1 / 2.1 | 1 of 4 | 7 | 1.8 | 1.8 | 4.0 | 5.2 | 0.0 |
| 11 | Bulk Buyer | medium | twodoor | 1 | 16 | 1.8 | 13% | 2.9 / 2.9 / 2.9 | 1 of 5 | 6 | 2.4 | 2.4 | 4.0 | 5.8 | 0.0 |
| 12 | One Way | easy | intro | 2 | 11 | 1.3 | 25% | 1.7 / 1.7 / 1.5 | 1 of 4 | 4 | 1.8 | 1.9 | 3.1 | 6.2 | 0.0 |
| 13 | Second Thoughts ◆ | melter | melter | 1 | 30 | 2.8 | 6% | 4.6 / 4.5 / 2.8 | 2 of 6 | 6 | 3.5 | 3.5 | 4.2 | 7.4 | 0.0 |
| 14 | Downtown | medium | longcon | 1 | 16 | 1.6 | 22% | 2.7 / 2.7 / 2.2 | 0 of 5 | 6 | 2.1 | 2.0 | 4.6 | 5.1 | 0.0 |
| 15 | Overpass | easy | intro | 1 | 8 | 1.5 | 16% | 2.1 / 1.8 / 1.6 | 2 of 4 | 4 | 2.0 | 2.1 | 3.4 | 5.3 | 0.0 |
| 16 | Flyover ★ | hard | gauntlet | 1 | 49 | 6.6 | 3% | 10.4 / 9.5 / 9.3 | 0 of 8 | 8 | 6.4 | 5.8 | 5.2 | 7.4 | 3.9 |
| 17 | Spaghetti Junction | easy | breather | 2 | 15 | 1.7 | 19% | 2.6 / 2.2 / 2.2 | 1 of 5 | 5 | 2.4 | 2.3 | 4.3 | 5.5 | 0.0 |
| 18 | Rainbow Row ◆ | melter | melter | 1 | 42 | 4.6 | 6% | 4.8 / 4.1 / 4.1 | 1 of 7 | 7 | 5.1 | 5.0 | 4.4 | 8.0 | 1.7 |
| 19 | Long Haul | medium | knot | 1 | 21 | 3.2 | 5% | 3.8 / 3.5 / 2.9 | 2 of 7 | 7 | 3.9 | 4.0 | 3.7 | 6.1 | 0.1 |
| 20 | Last Mile ★ | hard | knot | 1 | 46 | 5.6 | 2% | 12.4 / 10.8 / 9.0 | 0 of 8 | 10 | 5.8 | 5.2 | 5.4 | 8.2 | 3.7 |
| 21 | Return to Sender | easy | intro | 1 | 11 | 1.2 | 20% | 2.7 / 2.7 / 2.7 | 3 of 4 | 4 | 1.8 | 1.9 | 3.1 | 5.7 | 0.0 |
| 22 | Pick Up, Drop Off | medium | restock | 1 | 51 | 3.8 | 6% | 7.4 / 6.4 / 6.3 | 2 of 7 | 7 | 4.4 | 4.2 | 4.6 | 7.8 | 0.8 |
| 23 | Corner Shops ◆ | melter | melter | 1 | 62 | 5.7 | 3% | 9.8 / 8.9 / 8.9 | 1 of 7 | 7 | 5.9 | 5.5 | 4.9 | 7.7 | 4.1 |
| 24 | High Street | easy | decoy | 1 | 17 | 1.7 | 19% | 3.9 / 3.9 / 3.9 | 0 of 5 | 5 | 2.3 | 2.3 | 3.9 | 6.5 | 0.0 |
| 25 | Checkpoint | easy | intro | 1 | 10 | 1.6 | 13% | 1.6 / 1.6 / 0.7 | 2 of 4 | 4 | 2.2 | 2.4 | 2.9 | 4.9 | 0.0 |
| 26 | Toll Road | medium | twodoor | 1 | 42 | 5.3 | 3% | 7.8 / 7.3 / 6.3 | 0 of 7 | 7 | 5.6 | 5.2 | 5.0 | 8.1 | 3.5 |
| 27 | Colour Coded | medium | restock | 1 | 37 | 4.7 | 5% | 8.9 / 8.9 / 8.9 | 2 of 6 | 6 | 5.1 | 4.9 | 4.4 | 8.0 | 1.8 |
| 28 | Border Control ★ | hard | gauntlet | 1 | 80 | 8.1 | 0% | 11.7 / 11.3 / 11.0 | 0 of 8 | 11 | 7.1 | 5.9 | 6.4 | 7.9 | 3.9 |
| 29 | Clocking Off | easy | intro | 1 | 10 | 1.9 | 16% | 2.1 / 1.8 / 1.8 | 1 of 3 | 3 | 2.5 | 2.7 | 3.0 | 5.9 | 0.0 |
| 30 | Round Trip | easy | twodoor | 1 | 16 | 2.6 | 7% | 3.6 / 3.0 / 3.0 | 1 of 5 | 5 | 3.3 | 3.4 | 3.7 | 7.0 | 0.0 |
| 31 | Overtime ◆ | melter | melter | 1 | 50 | 6.4 | 2% | 12.6 / 12.0 / 11.8 | 0 of 6 | 6 | 6.3 | 5.6 | 5.4 | 8.3 | 4.7 |
| 32 | Night Shift ★ | hard | longcon | 1 | 86 | 10.2 | 1% | 12.7 / 12.7 / 12.6 | 1 of 7 | 7 | 7.9 | 7.3 | 5.0 | 8.8 | 9.9 |
| 33 | Turntable | easy | intro | 2 | 13 | 1.1 | 30% | 1.9 / 1.9 / 1.9 | 1 of 4 | 4 | 1.5 | 1.6 | 3.1 | 5.6 | 0.0 |
| 34 | Mix-Up | medium | sorter | 1 | 39 | 3.8 | 2% | 6.9 / 6.7 / 5.7 | 0 of 7 | 7 | 4.4 | 4.2 | 4.8 | 7.7 | 1.3 |
| 35 | Shuffle | medium | twodoor | 1 | 56 | 5.0 | 3% | 7.8 / 7.7 / 7.6 | 1 of 7 | 7 | 5.4 | 4.9 | 5.3 | 8.2 | 2.7 |
| 36 | Sorting Office ★ | hard | sorter | 1 | 107 | 8.5 | 2% | 16.7 / 16.6 / 16.3 | 0 of 8 | 8 | 7.3 | 6.4 | 5.6 | 8.6 | 6.8 |
| 37 | Rush Order | easy | decoy | 1 | 16 | 2.0 | 12% | 4.2 / 3.9 / 3.9 | 1 of 4 | 4 | 2.7 | 2.6 | 4.2 | 6.5 | 0.0 |
| 38 | Mixed Bag | medium | twin | 2 | 45 | 4.2 | 10% | 5.2 / 5.2 / 4.9 | 1 of 7 | 7 | 4.8 | 4.4 | 5.1 | 7.3 | 0.2 |
| 39 | Black Friday ◆ | melter | melter | 1 | 55 | 5.9 | 3% | 14.0 / 13.5 / 11.6 | 1 of 7 | 7 | 5.9 | 5.5 | 5.1 | 8.2 | 4.2 |
| 40 | Christmas Eve | hard | gauntlet | 1 | 82 | 8.4 | 1% | 14.7 / 14.1 / 14.1 | 0 of 8 | 8 | 7.3 | 6.0 | 6.3 | 8.5 | 4.5 |
| 41 | First Frost | easy | intro | 2 | 11 | 1.5 | 21% | 3.7 / 3.5 / 3.0 | 0 of 4 | 4 | 2.1 | 2.1 | 3.8 | 5.8 | 0.0 |
| 42 | Black Ice | easy | decoy | 1 | 19 | 2.3 | 20% | 3.6 / 3.6 / 2.9 | 0 of 4 | 5 | 2.9 | 2.9 | 4.4 | 6.2 | 0.0 |
| 43 | Snowplough | medium | twodoor | 1 | 51 | 6.1 | 5% | 6.6 / 6.5 / 4.4 | 1 of 7 | 8 | 6.1 | 5.3 | 5.8 | 7.2 | 2.4 |
| 44 | Avalanche ◆ | melter | melter | 1 | 70 | 7.3 | 3% | 7.4 / 7.0 / 6.2 | 0 of 7 | 7 | 6.7 | 6.1 | 5.2 | 7.5 | 4.4 |
| 45 | Hot Chocolate | easy | breather | 2 | 15 | 1.9 | 10% | 1.8 / 1.8 / 1.8 | 0 of 4 | 7 | 2.5 | 2.4 | 4.3 | 4.6 | 0.0 |
| 46 | Unmarked | medium | decoy | 1 | 51 | 5.1 | 4% | 9.7 / 8.6 / 8.4 | 1 of 7 | 10 | 5.5 | 4.7 | 5.8 | 7.0 | 2.0 |
| 47 | Whiteout ★ | hard | longcon | 1 | 72 | 8.6 | 1% | 9.4 / 8.8 / 6.7 | 0 of 8 | 12 | 7.3 | 6.0 | 6.4 | 7.2 | 3.1 |
| 48 | Low Tide | medium | restock | 1 | 51 | 6.6 | 1% | 8.7 / 7.7 / 7.1 | 0 of 6 | 6 | 6.4 | 5.8 | 5.1 | 8.4 | 5.6 |
| 49 | Fish Market | easy | twodoor | 2 | 26 | 3.2 | 8% | 3.4 / 3.2 / 2.7 | 2 of 5 | 5 | 3.9 | 3.7 | 4.6 | 6.6 | 0.1 |
| 50 | Lighthouse Keeper ◆ | melter | melter | 1 | 66 | 7.0 | 3% | 7.6 / 6.5 / 5.3 | 0 of 7 | 7 | 6.6 | 6.0 | 5.2 | 8.4 | 5.5 |
| 51 | Seagulls | medium | longcon | 1 | 43 | 5.3 | 3% | 12.8 / 12.7 / 12.7 | 1 of 7 | 7 | 5.6 | 5.1 | 5.2 | 8.6 | 3.0 |
| 52 | Ferry Crossing | medium | twodoor | 1 | 45 | 5.1 | 6% | 8.7 / 8.3 / 8.2 | 1 of 6 | 6 | 5.4 | 5.0 | 5.1 | 8.1 | 2.2 |
| 53 | Same Street, Again | easy | breather | 2 | 19 | 1.8 | 17% | 1.3 / 1.1 / 0.8 | 3 of 5 | 5 | 2.4 | 2.4 | 4.0 | 5.4 | 0.0 |
| 54 | Storm Surge ★ | hard | knot | 1 | 88 | 8.4 | 0% | 8.4 / 8.0 / 6.9 | 1 of 7 | 7 | 7.3 | 6.4 | 5.5 | 7.6 | 5.4 |
| 55 | Park It | easy | intro | 2 | 16 | 1.7 | 13% | 4.9 / 3.4 / 3.4 | 1 of 4 | 4 | 2.3 | 2.3 | 3.7 | 5.4 | 0.0 |
| 56 | Arcade | medium | park | 1 | 47 | 6.0 | 1% | 12.1 / 10.4 / 10.1 | 1 of 7 | 7 | 6.1 | 5.9 | 4.4 | 8.1 | 5.1 |
| 57 | Night Owls ◆ | melter | melter | 1 | 79 | 8.0 | 0% | 13.6 / 12.7 / 11.8 | 1 of 7 | 7 | 7.1 | 6.7 | 4.7 | 8.6 | 8.3 |
| 58 | Last Train | medium | park | 1 | 57 | 5.8 | 1% | 13.2 / 8.7 / 7.4 | 2 of 7 | 7 | 5.9 | 5.5 | 4.9 | 8.0 | 4.6 |
| 59 | Vending Machine | medium | twodoor | 1 | 53 | 5.9 | 1% | 13.0 / 10.8 / 10.8 | 1 of 7 | 7 | 5.9 | 5.4 | 5.3 | 8.4 | 4.2 |
| 60 | Karaoke | easy | breather | 2 | 28 | 2.7 | 9% | 3.5 / 3.0 / 3.0 | 2 of 5 | 5 | 3.4 | 3.3 | 4.3 | 7.3 | 0.0 |
| 61 | Neon Nightmare ★ | hard | gauntlet | 1 | 108 | 10.7 | 0% | 16.8 / 13.1 / 12.4 | 1 of 7 | 7 | 8.1 | 7.3 | 5.2 | 8.8 | 9.0 |
| 62 | Apple Cart | medium | decoy | 1 | 48 | 4.9 | 2% | 11.8 / 10.0 / 10.0 | 1 of 7 | 7 | 5.3 | 4.9 | 5.0 | 8.0 | 3.0 |
| 63 | Cider Run ◆ | melter | melter | 1 | 74 | 8.3 | 1% | 15.4 / 15.1 / 15.1 | 0 of 7 | 7 | 7.2 | 6.3 | 5.6 | 8.8 | 6.5 |
| 64 | Scarecrow | medium | twodoor | 1 | 45 | 6.1 | 1% | 12.8 / 11.5 / 11.5 | 0 of 6 | 6 | 6.1 | 5.8 | 4.6 | 8.8 | 5.2 |
| 65 | Hay Bales | easy | decoy | 1 | 18 | 2.6 | 4% | 6.4 / 4.6 / 4.2 | 3 of 5 | 5 | 3.3 | 3.2 | 4.2 | 6.9 | 0.0 |
| 66 | Pumpkin Patch | medium | restock | 1 | 68 | 5.8 | 2% | 13.1 / 10.8 / 10.5 | 1 of 6 | 6 | 5.9 | 5.2 | 5.6 | 8.2 | 3.5 |
| 67 | No Return Address | medium | knot | 1 | 45 | 6.5 | 0% | 12.3 / 11.5 / 11.0 | 2 of 7 | 7 | 6.3 | 5.5 | 5.7 | 8.3 | 4.3 |
| 68 | Harvest Moon ★ | hard | park | 1 | 114 | 10.3 | 0% | 19.8 / 17.5 / 17.5 | 1 of 7 | 7 | 8.0 | 6.9 | 5.8 | 9.2 | 7.0 |
| 69 | Men at Work | easy | intro | 2 | 11 | 1.4 | 19% | 1.2 / 0.7 / 0.7 | 0 of 4 | 4 | 1.9 | 1.9 | 3.7 | 4.7 | 0.0 |
| 70 | Diversion | medium | longcon | 1 | 53 | 6.8 | 1% | 10.1 / 9.0 / 8.9 | 1 of 7 | 7 | 6.5 | 5.8 | 5.4 | 7.6 | 5.3 |
| 71 | Rush Hour, Again ◆ | melter | melter | 1 | 92 | 10.4 | 1% | 10.9 / 9.9 / 8.7 | 0 of 7 | 7 | 8.0 | 7.3 | 5.1 | 7.3 | 7.3 |
| 72 | Traffic Cone | medium | sorter | 1 | 57 | 6.0 | 6% | 11.9 / 11.0 / 10.8 | 0 of 7 | 7 | 6.1 | 5.4 | 5.4 | 6.2 | 1.2 |
| 73 | The Other Van | medium | twodoor | 1 | 53 | 6.1 | 2% | 9.6 / 8.4 / 7.7 | 1 of 7 | 7 | 6.1 | 5.5 | 5.3 | 7.5 | 4.6 |
| 74 | Lunch Break | easy | breather | 2 | 23 | 2.6 | 19% | 3.5 / 3.2 / 2.7 | 2 of 5 | 5 | 3.3 | 3.2 | 4.6 | 5.9 | 0.0 |
| 75 | Gridlock Deluxe ★ | hard | gauntlet | 1 | 110 | 10.2 | 1% | 19.9 / 18.9 / 18.8 | 0 of 8 | 8 | 7.9 | 6.5 | 6.4 | 8.1 | 3.3 |
| 76 | Dust Devil | easy | decoy | 1 | 21 | 2.7 | 5% | 5.3 / 4.5 / 3.9 | 1 of 5 | 5 | 3.4 | 3.2 | 4.8 | 6.8 | 0.0 |
| 77 | Flash Flood | medium | park | 1 | 52 | 5.8 | 1% | 11.4 / 10.1 / 10.1 | 1 of 6 | 6 | 5.9 | 5.5 | 4.9 | 8.2 | 4.6 |
| 78 | Tumbleweed ◆ | melter | melter | 1 | 104 | 11.2 | 0% | 19.7 / 17.5 / 16.8 | 0 of 7 | 7 | 8.2 | 7.5 | 5.2 | 8.5 | 9.4 |
| 79 | Cactus Mail | medium | twodoor | 1 | 68 | 6.7 | 0% | 13.6 / 11.5 / 10.5 | 1 of 7 | 7 | 6.4 | 5.6 | 5.6 | 8.1 | 4.6 |
| 80 | Lightning Rod | medium | decoy | 1 | 51 | 7.1 | 1% | 12.5 / 11.2 / 10.8 | 1 of 7 | 7 | 6.7 | 5.9 | 5.5 | 8.9 | 5.5 |
| 81 | Siesta | easy | breather | 2 | 29 | 2.6 | 11% | 4.2 / 3.8 / 3.8 | 0 of 5 | 5 | 3.3 | 3.2 | 4.3 | 6.9 | 0.0 |
| 82 | Mirage ◆ | melter | melter | 1 | 118 | 8.8 | 1% | 14.8 / 11.2 / 11.1 | 1 of 7 | 7 | 7.4 | 6.7 | 5.3 | 8.6 | 8.6 |
| 83 | Thunderclap ★ | hard | longcon | 1 | 133 | 12.7 | 2% | 17.6 / 15.4 / 14.2 | 1 of 7 | 7 | 8.6 | 7.4 | 5.9 | 8.8 | 6.4 |
| 84 | Cloud Nine | medium | restock | 1 | 56 | 5.4 | 5% | 7.4 / 7.1 / 7.1 | 0 of 7 | 7 | 5.6 | 5.1 | 5.3 | 8.1 | 2.5 |
| 85 | Penthouse | medium | longcon | 1 | 52 | 6.3 | 1% | 8.0 / 7.4 / 7.4 | 0 of 7 | 7 | 6.2 | 5.5 | 5.5 | 8.0 | 4.5 |
| 86 | Crane Lift | medium | hoard | 1 | 53 | 6.5 | 3% | 10.2 / 9.3 / 9.0 | 1 of 6 | 13 | 6.3 | 5.2 | 6.4 | 7.1 | 2.3 |
| 87 | Thin Air | easy | twodoor | 2 | 20 | 2.1 | 8% | 3.5 / 3.3 / 3.1 | 0 of 5 | 5 | 2.8 | 2.7 | 4.4 | 6.2 | 0.0 |
| 88 | Window Washer ◆ | melter | melter | 1 | 90 | 8.7 | 3% | 14.2 / 13.4 / 13.2 | 0 of 7 | 7 | 7.4 | 6.4 | 5.7 | 8.1 | 5.7 |
| 89 | Mile Zero | medium | twin | 4 | 62 | 5.6 | 3% | 6.9 / 6.8 / 6.8 | 2 of 7 | 7 | 5.8 | 5.1 | 5.6 | 8.1 | 0.0 |
| 90 | Top of the World ★ | hard | gauntlet | 1 | 110 | 12.8 | 0% | 18.3 / 16.6 / 15.2 | 1 of 8 | 8 | 8.6 | 7.1 | 6.4 | 8.3 | 4.5 |
| 91 | Needle in a Haystack | end | decoy | 1 | 182 | 13.1 | 1% | 25.4 / 23.6 / 23.5 | 0 of 10 | 10 | 8.7 | 7.3 | 6.1 | 8.8 | 5.6 |
| 92 | Last Orders | end | longcon | 1 | 187 | 12.2 | 0% | 21.8 / 20.6 / 18.4 | 2 of 11 | 11 | 8.5 | 6.3 | 7.3 | 8.6 | 0.6 |
| 93 | The Long Way Round ◆ | melter | melter | 1 | 112 | 11.8 | 0% | 16.4 / 16.0 / 15.5 | 0 of 7 | 7 | 8.4 | 7.4 | 5.5 | 8.8 | 8.0 |
| 94 | Night Freight | end | sorter | 1 | 201 | 12.9 | 0% | 24.2 / 23.1 / 22.7 | 0 of 10 | 10 | 8.6 | 6.8 | 6.8 | 8.7 | 2.7 |
| 95 | Grand Tour ★ | end | gauntlet | 1 | 264 | 18.2 | 0% | 29.6 / 28.0 / 27.3 | 2 of 11 | 14 | 9.4 | 6.8 | 7.7 | 8.3 | 0.0 |
| 96 | Bulk Order | end | hoard | 2 | 187 | 14.4 | 1% | 24.9 / 21.0 / 19.6 | 2 of 9 | 25 | 8.9 | 6.3 | 7.9 | 6.9 | 0.0 |
| 97 | Peak Season | end | gauntlet | 2 | 322 | 14.0 | 1% | 25.5 / 24.4 / 23.6 | 2 of 11 | 25 | 8.8 | 6.0 | 8.2 | 7.5 | 0.0 |
| 98 | Overstock | end | twodoor | 1 | 211 | 14.9 | 0% | 26.0 / 25.0 / 22.5 | 1 of 10 | 25 | 9.0 | 6.2 | 8.1 | 7.2 | 0.0 |
| 99 | Cyber Monday | end | sorter | 2 | 187 | 13.1 | 1% | 21.7 / 18.8 / 18.6 | 1 of 11 | 25 | 8.7 | 6.1 | 7.9 | 6.2 | 0.0 |
| 100 | The Last Mile ★ | end | hoard | 2 | 273 | 14.8 | 0% | 22.9 / 21.3 / 21.3 | 2 of 11 | 26 | 9.0 | 6.3 | 8.0 | 7.8 | 0.0 |
| 101 | Armor Up | easy | intro | 2 | 12 | 2.0 | 12% | 1.4 / 1.4 / 1.4 | 0 of 4 | 4 | 2.6 | 2.7 | 3.6 | 4.1 | 0.0 |
| 102 | Bash | easy | decoy | 2 | 21 | 2.2 | 8% | 2.2 / 2.2 / 1.9 | 2 of 5 | 5 | 2.9 | 3.0 | 3.9 | 4.8 | 0.0 |
| 103 | Road Closed | easy | intro | 1 | 12 | 1.9 | 13% | 2.2 / 2.2 / 1.9 | 0 of 4 | 4 | 2.5 | 2.5 | 4.1 | 5.0 | 0.0 |
| 104 | Demolition Derby | medium | twodoor | 1 | 63 | 6.7 | 1% | 10.5 / 10.1 / 9.7 | 2 of 7 | 7 | 6.4 | 5.7 | 5.5 | 8.6 | 4.9 |
| 105 | False Alarm | easy | breather | 2 | 20 | 2.9 | 14% | 3.1 / 3.1 / 2.7 | 2 of 5 | 5 | 3.6 | 3.6 | 4.2 | 7.1 | 0.0 |
| 106 | Crumple Zone ◆ | melter | melter | 1 | 82 | 11.7 | 1% | 16.4 / 15.4 / 15.3 | 0 of 7 | 7 | 8.3 | 7.4 | 5.5 | 7.5 | 5.9 |
| 107 | Pothole Season | medium | longcon | 1 | 58 | 6.2 | 1% | 13.3 / 13.1 / 13.1 | 2 of 6 | 6 | 6.2 | 5.6 | 5.3 | 8.3 | 4.7 |
| 108 | Double Back | medium | knot | 1 | 60 | 6.2 | 2% | 9.4 / 8.9 / 8.6 | 2 of 7 | 7 | 6.1 | 5.3 | 5.8 | 8.2 | 3.6 |
| 109 | Rubble Trouble | medium | restock | 1 | 68 | 6.1 | 2% | 10.7 / 10.2 / 10.1 | 0 of 7 | 7 | 6.1 | 5.3 | 5.7 | 7.7 | 3.8 |
| 110 | Hard Hat Area ◆ | melter | melter | 1 | 87 | 11.7 | 0% | 18.6 / 17.1 / 17.1 | 0 of 6 | 6 | 8.4 | 7.8 | 5.0 | 9.4 | 10.0 |
| 111 | Wrecking Ball ★ | hard | gauntlet | 1 | 133 | 10.6 | 0% | 22.2 / 21.9 / 20.9 | 1 of 7 | 7 | 8.0 | 6.9 | 6.0 | 8.7 | 6.2 |
| 112 | Tipping Point | easy | intro | 1 | 12 | 1.4 | 19% | 2.6 / 2.6 / 2.6 | 0 of 4 | 4 | 1.9 | 1.9 | 4.0 | 6.7 | 0.0 |
| 113 | Bottoms Up | medium | decoy | 1 | 54 | 7.0 | 1% | 16.1 / 14.7 / 14.3 | 1 of 7 | 7 | 6.6 | 5.6 | 6.1 | 8.5 | 3.8 |
| 114 | Flip Side | medium | longcon | 1 | 86 | 6.7 | 5% | 9.9 / 9.7 / 9.7 | 0 of 7 | 7 | 6.4 | 5.6 | 5.7 | 8.0 | 3.0 |
| 115 | Upside Town | easy | breather | 2 | 20 | 2.8 | 9% | 1.6 / 1.6 / 1.6 | 0 of 5 | 5 | 3.5 | 3.4 | 4.2 | 6.5 | 0.0 |
| 116 | Topsy-Turvy ◆ | melter | melter | 1 | 86 | 11.1 | 2% | 14.6 / 13.8 / 13.7 | 1 of 7 | 7 | 8.2 | 7.4 | 5.2 | 8.5 | 9.1 |
| 117 | Pancake Stack | medium | restock | 1 | 75 | 6.8 | 1% | 10.1 / 10.0 / 9.9 | 2 of 7 | 7 | 6.5 | 5.8 | 5.4 | 8.1 | 5.2 |
| 118 | Shake and Stir | medium | sorter | 1 | 54 | 5.6 | 3% | 11.3 / 11.0 / 10.5 | 1 of 6 | 6 | 5.7 | 5.1 | 5.6 | 8.1 | 2.9 |
| 119 | Somersault | hard | decoy | 1 | 114 | 9.9 | 0% | 19.6 / 19.3 / 19.3 | 1 of 8 | 8 | 7.8 | 6.6 | 6.1 | 8.6 | 5.7 |
| 120 | Overturned ◆ | melter | melter | 1 | 110 | 11.5 | 0% | 16.9 / 15.8 / 15.8 | 1 of 7 | 7 | 8.3 | 7.6 | 5.1 | 8.9 | 9.5 |
| 121 | Heads or Tails | medium | twin | 2 | 56 | 6.7 | 2% | 7.9 / 7.6 / 7.6 | 2 of 7 | 7 | 6.4 | 5.4 | 6.1 | 8.0 | 1.8 |
| 122 | Head Over Wheels ★ | hard | gauntlet | 1 | 131 | 10.4 | 1% | 14.0 / 13.7 / 13.4 | 1 of 8 | 8 | 8.0 | 6.3 | 6.8 | 9.1 | 3.0 |
| 123 | Travel Light | easy | intro | 1 | 21 | 2.3 | 10% | 3.8 / 3.3 / 3.1 | 1 of 4 | 4 | 3.0 | 2.9 | 4.7 | 6.6 | 0.0 |
| 124 | One Too Many | medium | restock | 1 | 61 | 5.3 | 3% | 9.7 / 9.4 / 9.4 | 1 of 7 | 7 | 5.6 | 4.8 | 5.9 | 7.8 | 2.2 |
| 125 | Dead Weight | easy | decoy | 2 | 31 | 2.6 | 17% | 3.8 / 3.5 / 3.3 | 2 of 5 | 5 | 3.3 | 3.0 | 5.2 | 6.8 | 0.0 |
| 126 | Left Luggage | medium | park | 1 | 69 | 7.4 | 0% | 14.2 / 13.3 / 13.3 | 0 of 7 | 7 | 6.8 | 5.8 | 5.9 | 8.1 | 4.6 |
| 127 | Featherweight ◆ | melter | melter | 1 | 87 | 12.3 | 1% | 13.6 / 13.6 / 13.4 | 1 of 7 | 7 | 8.5 | 7.2 | 6.0 | 8.8 | 6.2 |
| 128 | Heavy Goods | medium | hoard | 1 | 55 | 6.2 | 1% | 10.1 / 9.9 / 8.5 | 2 of 6 | 12 | 6.1 | 4.8 | 6.9 | 7.1 | 1.4 |
| 129 | Plank Walk | medium | longcon | 1 | 61 | 5.8 | 2% | 7.7 / 7.7 / 7.7 | 0 of 7 | 7 | 5.9 | 5.0 | 6.1 | 8.1 | 2.7 |
| 130 | Low Tide, Again | easy | breather | 2 | 36 | 3.4 | 7% | 4.2 / 4.1 / 4.1 | 2 of 5 | 5 | 4.1 | 3.6 | 5.4 | 7.0 | 0.1 |
| 131 | Ballast ◆ | melter | melter | 1 | 93 | 10.4 | 0% | 14.5 / 14.4 / 14.4 | 0 of 7 | 7 | 8.0 | 6.7 | 6.2 | 8.7 | 5.2 |
| 132 | Tip the Scales | medium | knot | 1 | 53 | 5.9 | 2% | 7.4 / 7.4 / 7.4 | 1 of 7 | 7 | 6.0 | 5.1 | 6.0 | 7.9 | 2.8 |
| 133 | Breaking Point ★ | hard | gauntlet | 1 | 186 | 13.1 | 0% | 22.6 / 18.8 / 18.3 | 1 of 8 | 8 | 8.7 | 6.8 | 6.8 | 8.7 | 2.7 |
| 134 | Either Or | easy | intro | 1 | 12 | 1.3 | 33% | 1.9 / 1.7 / 1.7 | 2 of 4 | 4 | 1.8 | 1.8 | 4.0 | 5.6 | 0.0 |
| 135 | Split Decision | medium | decoy | 1 | 54 | 6.1 | 2% | 12.9 / 12.5 / 12.4 | 2 of 7 | 7 | 6.1 | 5.4 | 5.4 | 8.3 | 4.1 |
| 136 | Two Minds | medium | twodoor | 1 | 57 | 6.7 | 2% | 11.0 / 10.5 / 10.3 | 2 of 7 | 7 | 6.4 | 5.8 | 5.2 | 8.4 | 5.7 |
| 137 | Both Sides Now | easy | breather | 2 | 24 | 2.3 | 13% | 2.4 / 2.2 / 1.6 | 2 of 4 | 4 | 3.0 | 3.0 | 4.0 | 6.2 | 0.0 |
| 138 | Mixed Signals ◆ | melter | melter | 1 | 99 | 11.8 | 1% | 14.4 / 13.5 / 12.9 | 1 of 7 | 7 | 8.4 | 7.6 | 5.3 | 8.8 | 8.9 |
| 139 | Half and Half | medium | restock | 1 | 61 | 5.5 | 7% | 7.9 / 7.9 / 7.9 | 1 of 6 | 6 | 5.7 | 5.0 | 5.7 | 7.6 | 1.4 |
| 140 | Odd Couple | medium | sorter | 1 | 56 | 6.0 | 5% | 9.0 / 8.8 / 8.6 | 1 of 6 | 6 | 6.0 | 5.2 | 5.7 | 8.2 | 2.5 |
| 141 | Coin Toss | hard | decoy | 1 | 136 | 12.4 | 0% | 26.1 / 25.2 / 23.4 | 1 of 8 | 8 | 8.5 | 7.0 | 6.3 | 8.8 | 4.7 |
| 142 | Shared Custody | medium | park | 1 | 58 | 7.4 | 1% | 14.8 / 13.2 / 13.2 | 2 of 7 | 7 | 6.8 | 5.9 | 5.7 | 8.4 | 5.3 |
| 143 | Identity Crisis ◆ | melter | melter | 1 | 100 | 11.5 | 1% | 20.8 / 19.1 / 18.6 | 1 of 6 | 6 | 8.3 | 7.5 | 5.4 | 9.3 | 8.6 |
| 144 | Double Trouble ★ | hard | gauntlet | 1 | 127 | 10.9 | 1% | 16.7 / 16.7 / 16.4 | 1 of 7 | 7 | 8.1 | 6.6 | 6.6 | 8.6 | 3.6 |
| 145 | Roundabout | easy | intro | 5 | 20 | 1.2 | 34% | 1.6 / 1.6 / 1.6 | 1 of 4 | 4 | 1.7 | 1.7 | 4.3 | 3.6 | 0.0 |
| 146 | Going in Circles | medium | decoy | 1 | 76 | 6.8 | 1% | 13.8 / 13.6 / 13.6 | 0 of 7 | 7 | 6.5 | 5.6 | 5.9 | 7.5 | 4.1 |
| 147 | Second Exit | medium | knot | 1 | 61 | 6.5 | 1% | 7.3 / 6.7 / 6.3 | 2 of 7 | 7 | 6.3 | 5.5 | 5.7 | 8.3 | 4.3 |
| 148 | Merry-Go-Round | easy | breather | 6 | 24 | 2.6 | 10% | 3.7 / 3.6 / 3.5 | 0 of 5 | 5 | 3.3 | 3.2 | 4.7 | 5.4 | 0.0 |
| 149 | Orbit ◆ | melter | melter | 1 | 86 | 10.9 | 1% | 13.7 / 13.4 / 12.9 | 0 of 7 | 7 | 8.1 | 7.3 | 5.3 | 8.8 | 8.8 |
| 150 | Ring Road | medium | twodoor | 1 | 52 | 6.2 | 2% | 9.5 / 9.0 / 8.4 | 2 of 6 | 6 | 6.1 | 5.5 | 5.3 | 8.3 | 4.6 |
| 151 | Yield | medium | restock | 1 | 52 | 7.3 | 1% | 11.5 / 10.9 / 10.9 | 2 of 7 | 7 | 6.7 | 5.7 | 6.1 | 7.6 | 4.1 |
| 152 | Spin Cycle | hard | sorter | 1 | 116 | 12.0 | 0% | 13.2 / 12.8 / 12.2 | 1 of 8 | 8 | 8.4 | 6.9 | 6.5 | 9.2 | 4.1 |
| 153 | Circular Argument | medium | decoy | 1 | 55 | 5.5 | 3% | 6.7 / 5.8 / 5.8 | 0 of 7 | 7 | 5.7 | 4.8 | 6.2 | 7.5 | 2.0 |
| 154 | Lap of Honour ◆ | melter | melter | 1 | 101 | 10.1 | 0% | 17.6 / 14.9 / 14.5 | 1 of 7 | 7 | 7.9 | 6.8 | 5.8 | 8.7 | 6.9 |
| 155 | Full Circle | medium | twin | 8 | 62 | 6.8 | 2% | 7.8 / 7.7 / 6.9 | 0 of 7 | 7 | 6.5 | 5.6 | 5.8 | 8.3 | 0.0 |
| 156 | Centrifuge ★ | hard | gauntlet | 1 | 135 | 12.7 | 0% | 20.6 / 19.0 / 18.6 | 0 of 8 | 8 | 8.6 | 6.8 | 6.8 | 8.7 | 2.9 |
| 157 | Overtime | end | decoy | 1 | 227 | 12.9 | 1% | 25.8 / 25.3 / 25.1 | 3 of 11 | 11 | 8.6 | 6.6 | 7.1 | 8.2 | 1.6 |
| 158 | Double Shift | end | twodoor | 3 | 184 | 14.7 | 0% | 30.4 / 28.5 / 26.6 | 3 of 11 | 11 | 9.0 | 7.0 | 6.9 | 8.7 | 0.0 |
| 159 | Red Herring ◆ | melter | melter | 1 | 119 | 10.9 | 0% | 19.1 / 18.0 / 18.0 | 0 of 7 | 7 | 8.1 | 6.9 | 6.1 | 8.7 | 5.6 |
| 160 | Stock Flip | end | restock | 1 | 198 | 14.3 | 0% | 23.0 / 22.7 / 22.4 | 1 of 10 | 10 | 8.9 | 6.9 | 7.0 | 8.7 | 2.0 |
| 161 | Tangle | end | knot | 1 | 190 | 12.6 | 1% | 25.8 / 24.1 / 23.6 | 2 of 11 | 11 | 8.6 | 6.9 | 6.6 | 8.7 | 3.7 |
| 162 | Shuffle Deluxe | end | sorter | 1 | 193 | 15.5 | 0% | 28.6 / 27.1 / 26.7 | 2 of 11 | 11 | 9.1 | 7.1 | 6.9 | 9.3 | 2.2 |
| 163 | Lost and Found ◆ | melter | melter | 1 | 140 | 12.8 | 1% | 27.8 / 21.0 / 18.5 | 1 of 7 | 7 | 8.6 | 7.2 | 6.1 | 9.3 | 5.5 |
| 164 | Freight Train | end | hoard | 2 | 182 | 12.8 | 0% | 16.5 / 15.5 / 15.5 | 2 of 11 | 25 | 8.6 | 5.9 | 8.2 | 7.6 | 0.0 |
| 165 | Stunt Driver | end | decoy | 1 | 181 | 16.6 | 0% | 24.1 / 23.3 / 23.0 | 1 of 10 | 10 | 9.2 | 7.3 | 6.8 | 8.8 | 3.0 |
| 166 | Brain Freeze ◆ | melter | melter | 1 | 145 | 13.2 | 1% | 19.8 / 19.6 / 18.4 | 0 of 6 | 6 | 8.7 | 7.5 | 5.9 | 8.3 | 6.5 |
| 167 | The Scenic Route | end | longcon | 1 | 225 | 14.4 | 0% | 20.1 / 19.7 / 19.4 | 0 of 11 | 11 | 8.9 | 6.6 | 7.5 | 9.2 | 0.0 |
| 168 | Second Wind | end | restock | 1 | 322 | 17.4 | 1% | 18.5 / 18.5 / 18.4 | 2 of 10 | 10 | 9.3 | 6.9 | 7.5 | 8.7 | 0.1 |
| 169 | Nice. ★ | end | gauntlet | 1 | 273 | 14.9 | 1% | 19.6 / 18.2 / 18.0 | 0 of 11 | 11 | 9.0 | 6.7 | 7.5 | 8.7 | 0.1 |
