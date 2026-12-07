# Last Mile: to-do list (things agreed or liked, not yet built)

Details and reasoning for most of these are in `design/game_plan.md`. The ad scripts, the Baron's boss
offers and the residents' reaction pool are in the review doc:
https://claude.ai/artifact/KxmfbsdURLeJeAGxMVm9wc

## Agreed, in suggested build order

1. **Undo as reverse miles.** A per-level budget of tiles you can take back (tap = one segment, hold =
   tile by tile), no star cost, base and bonus miles shown apart on the Undo button, and an "Undo style"
   option (Distance allowance by default, or Segment allowance).
2. **Residents.** Tiny people at each house who react to your route (cheer, wait at the door, slump when
   you drive past with the wrong colour) and to your trail (three gags per trail).
3. **The Baron marks new rules.** A two-second, skippable sting on each level that introduces a mechanic.
   Try it on build 23, internal testers only.
4. **Fake ads.** Thirteen Hoardly Inc. spots are scripted; one tap skips, an option turns them off. Built 15 Nov
   (`scripts/baron_ad.gd`): about a third of pretend ads, Options > Extras > Hoardly ads.
5. **The Offer.** The Baron opens each boss with an out-of-touch offer; the van honks; he promises a hard
   day. The "offer" ad changes as bosses fall.
6. **Diner checkpoints** for staged district maps (finish a district with an empty van, park at the diner,
   roads are repaired, the next load is waiting; sometimes the camera zooms out). Needs game support
   before the level generator can make these.
7. **Dispatch.** A late, opt-in reward: one yes/no "can this still win?" call per level, no star cost.
8. **Go Independent.** One purchase removes real ads and gas limits. The purchase screen is plain; the
   Baron never sells anything real.
9. **Fuel as the Baron's gas stations, hints as GPS** (naming and art), and a boss win removes a friction.

## Done since this list was started

- Levels 5–100 regenerated twice. The first engine's levels (build 23) were trivial; the second engine
  (`tools/engine/`, in C) makes one-answer levels with many convincing wrong plans, calibrated on Steven's
  verdicts on sample levels (`design/level_engine.md`, `design/level_scores.md`).
- Drop-offs stand on a plain pale pad with a thin coloured rim and faint waves drifting in; pickups have
  waves going out to their square outline (so buildings pop off their pads).
- The cancel zone follows the finger even where it overlaps the Hint and Undo buttons.
- The OG 100: the pre-engine levels as an easter egg on the title once all 100 are beaten.
- The green building is a flat-ridged barn with a silo (its old roof ran along the pad's rim).
- The win card's TIME is the time the job was open (Steven, 19 Nov): thinking, dead ends and every restart
  count; cards, menus and the app being put away don't. It starts again when the job is left, reopened or
  replayed after a win. Dailies and speedruns keep their own clocks, and the play stats still send the
  per-try times (`Game._open_secs`). Not on a phone yet.
- Tire armor, after Steven's first play (19 Nov). His notes, in his words: "Tire armor makes little sense on
  most skins lol. Also the dialogue box is way too big. Also let's make you get it from a forced treasure
  chest after the checkpoint. Tighten up the popup text. Level 101 should really prompt you to break the wall
  if you're confused with a tooltip. Threshold for confusion is very low in case people spam click through.
  Bashing through a point should break the connection to its old path, overwriting with just the connection
  to the new one if your trail is one that connects. Don't make it look like a 4 way trail. This is for
  readability after. I like the 'bash', but a little more animation could be fun." What was built:
  - The look: a gold dashed ring turning under any ride while the bash is ready; the studded tires only on the
    plain van (`Van._draw_tires`).
  - The armor comes out of a chest that opens by itself after the job-100 checkpoint ("FROM THE WHOLE TOWN",
    `LevelSelect._armor_chest`; the title's Play goes through it too), then a small card: "Bash across
    torn-up road." / "Once a job. Across, never back." (`ArmorCard`).
  - Job 101 only, bash unspent (`Game._armor_nudge_tick`): stopped next to the crossing the answer takes, a
    tip points at it after 0.7 s ("Bash through here!"); at a dead end after 0.5 s; anywhere else after 2 s;
    at the start after 3 s. Each place nudges once.
  - A bashed tile keeps only the new pass: the old trail is cut either side of it (`Wreckage.set_route`).
  - The bash: the van rears and shakes, slabs and sparks fly, two rings, a bigger "BASH!" (`Game._show_bash`,
    `Van.bash`).
- A tap buys help (Steven, 19 Nov: "Buying a hint is too time consuming. Make tapping to buy the default when
  empty, but still play the animation of the tank filling it up with DoorBowl Juice."). Out of hints (or
  calls), one tap on the button runs the fuel line by itself, pours the can, and the hint shows (or the call
  is made) with no second tap. Undo's can still wants the hold (my call: an undo tapped by mistake would
  burn a can). The first-time gas card and the out-of-gas ad are unchanged. `--autohintad` tests it.
  None of this is on a phone yet.

## Liked from the brainstorm (small, none depends on the level redesign)

- Express mode: on a streak, slide straight into the next level with fewer taps.
- Zone-coloured boards (snow, sand, neon) so 100 levels don't all sit on the same grass.
- Each delivery plays the next note of a scale; the last package gets a beat of slow motion.
- Tap a package in the queue to light up its houses, and the other way round.
- Make failing funny (tyres go pffft, residents shake their heads).
- The stack as the liveliest thing on screen (packages slide and thunk).
- Name the trick on the finish card (the generator now writes a one-line trick per level).
- "2 ★ to Cobblestones" on the finish screen; a peek at the next map behind Next.
- Music that builds with momentum.
- Your finished route as a shareable postcard.
- Hold to fast-forward the drive.
- Pencil marks (pin 1, 2, 3 on houses) for hard maps.
- A quiet "one take" badge for a single-stroke solution.

## Proposed (Steven, 15 Nov), not built

- **The map redesign.** Three swings in `design/map_redesign.md` (road atlas, dispatch board, the road seen
  from the van). Pick one.
- **A "find them all" detour.** One map with exactly N different ways to win (as plans: different stops
  or order, not the same idea wiggled); the detour shows "1 of 3 found" and a ghost of each route found,
  and is won when all N are. The level engine can make these (aim the search at N plans, each hard to
  see). The game needs: telling two winning routes apart by their stops (Solver already can), a
  tally on the card, and replays that keep what was found.

## Steven's notes, 24 Nov (on his phone, with the new handheld-and-mallets music: "Loving it so far")

- "music needs its own volume slider in options, I don't like it just being a switch": Options has a Music
  slider (`Progress.music_volume`) where the switch was. Built.
- "Generally sound seems too high. Turn it down some overall and allow it to go up to 125% with default 100 as
  compromise": everything plays 4 dB under where it did (`Progress.MASTER_TRIM_DB`), and Sound and Music both
  go to 125% (a notch marks 100%). Built.
- "Dailies remain too simple a lot of the time. Dailies should always be brain melters": every daily is now
  spice 3 (Spicy!, near the late main road's melters) or 4 (new: Brain melter!, past them), regenerated with
  `tools/engine/dailies.py`. Mild and Medium aren't used.
- "Tire armor doesn't look right. I forget what it is. We need a better visual that communicates visually what
  it does": it's drawn as a steel ram bumper on the front of whatever's driven (`ArmorRam`): ready, hot and
  shaking when a planned route spends it, flying off in the bash. The studded tires and gold ring are gone. Its
  name is still "Tire armor" (asked whether to rename).

## TikTok ads (19 Nov), with Steven for review

The spec is the doc "Last Mile: TikTok ad spec" (https://claude.ai/artifact/4QjnEarnBJXX3dsiKiZneq). Seven ads are
rendered into `ads/tiktok/` by `tools/ads/tiktok.sh` (cuts tk1, tk2, tk3, tk5, tk7, tk8, tk9 of
`tools/ads/ad_director.gd`): four from the outlines, two that borrow the formats of other puzzle games' ads (Noob vs
Pro, the wordless "wait for it" run), and tk9, Steven's own script. Outlines 4 (Bash) and 6 (twenty minutes) aren't
built; 6 needs him to name a small job that really stumped him. Nobody has listened to the music picked for each
(a different game track per ad; tk9 has the title theme). No campaign exists and nothing has been uploaded.

## Pitched for after job 100 (19 Nov), awaiting Steven's votes

Nineteen mechanics, each with a vote and a note, at https://claude.ai/artifact/Qzy1RSofpYn9ASVQuxtAwb
(votes are in the page's database, collection `votes`, one document per id below; read them before building).

- New packages: `pizza` (deliver within N tiles of pickup), `fragile` (nothing loads on top, so pickups are
  passed), `twotone` (two-colour packages and duplex houses).
- New road pieces: `tipper` (flips the whole load), `paint` (repaints the top package), `roundabout` (a ring
  that never wrecks), `weigh` (max N packages aboard), `underpass` (tunnel pair), `ribbon` (barrier lifts
  when its house is served), `crossing` (barrier toggles on each delivery).
- New neighbours: `pirate` (raccoon takes the top package unless it's a decoy), `tower` (orders in a set
  sequence).
- Gear: `drone` (one delivery without a door), `plough` (cross your own wreck once; was the cowcatcher).
- Bigger: `relay` (two vans in turn), `trucks` (the Baron's trucks on loops; I argued against).
- Already listed: `sideorders` (special requests), `diner`, `findall`.

My picks: tipper, twotone, paint, pirate, sideorders. Agreed next step: the top few as three hand-made jobs
each on the phone, before the level engine learns any.

**Steven's votes (19 Nov):**
- Build it: twotone, tipper, roundabout, weigh, plough, relay, findall.
- Maybe: pizza, fragile, underpass, sideorders.
- Skip: paint, ribbon, crossing, pirate, tower, drone, trucks, diner.
- Plough: "not a permanent gear, it's a single use consumable only good for the duration of the level in
  which you got it. That way it's more of a cure that opens more flexible level design."
- Relay: "feels like a detour". Side orders: "feels more like detours".

Order: batch 1 is tipper, weigh, twotone and plough (rule changes only); batch 2 is the roundabout, then
findall and relay as detours.

**Batch 1 built (19 Nov), awaiting Steven's play:** the Test track (Options > Testers > Test track, or
`--lab` / `--lab=N`): `levels/lab.json`, three jobs per rule, easiest first. Tokens `%` tipper, `mN` weigh
bridge, `*` plough, two colour codes (`rb`) for a duplex or a two-tone package (`levels/README.md`). In the
game: `Sim` (flip, limits, `crossing()`, plough state), `Solver._hopeless` (ploughs widen what can be
reached), `RoadKit` (the three road pieces), `PackageBox.color2` and `House.color2`, Spotlight cards for
each. The jobs come from `tools/lab_gen.gd`, not the level engine, which doesn't know these rules yet: only
after he likes one does it go into `tools/engine/lm.c`. Known rough edges: a duplex is drawn as two small
buildings and has no shared outline; colourblind signs show only a duplex's first colour. (The chute's plan preview
already shows the load in its order at the end of the plan, so a planned flip shows.)

**Jobs 101–169 (Steven, 19 Nov, later the same day):** "After the first 100 levels are completed, let's give
a reward that really shakes things up. Tire armor upgrade that lets you bash through broken road one time
each level. This replaces the approved idea to make this a consumable per level. Every level after 100 should
be designed with this in mind (though not every level needs to require you to actually do this, some could
be misleads). Use the other mechanics discussed and any other really good ideas to make 69 more levels."

Built: the plough pickup is gone (`*` is no longer a token); **tire armor** is a level key (`"armor": 1`, every
job from 101 on, none before), shown as glowing studded tires on the van and handed over by `ArmorCard` (over
job 100's win, or on the first armor job for anyone who'd already finished). Two pieces were added to go
with it: **torn-up road** (`x`: wrecked before you got there, so the bash has somewhere to be spent besides
your own tracks) and the **roundabout** (`()`, one tile: the junction that never tears up; a 2×2 ring was
no better under the no-fat-roads rule, which allows it only four roads in either way). The level engine now
knows all of it, and the tipper, weigh bridge and two-tone as well (`design/level_engine.md`, "After the
route"). Six zones in `RoadMap.REGIONS`, each ending on a boss with lines in `Boss.STORY` (the Baron calls
from orbit); no new paint jobs for those bosses yet.

Decisions I made without asking, to check with Steven:
- The armor works only on jobs 101 on. Jobs 1–100 and the dailies weren't built for it and stay as they were.
- 46 jobs need the bash, 23 are misleads (the bash only ever leads to a dead end). None is "optional".
- The bash also works on a bridge crossed the same way twice.
- ~~and to U-turn out of a dead end~~ **No (Steven, 19 Nov):** "I'd prefer we avoid 'u-turn' style mechanics
  being key; which is to say, driving 1 tile in a direction then using tire guards to immediately reverse
  direction. I prefer it to be running into your own path crosswise perpendicular." Now a rule: the bash never
  reverses the van, and every job that needs the bash has an answer that cuts straight across its own road
  (or goes through torn-up road). All 69 jobs were regenerated for it.
- Job 169 is called "Nice."
- Not built: relay and find-them-all (detour-shaped), and the four maybes.
- The difficulty bands for these jobs are borrowed from jobs 69–100 and have had no playtest.

## Bosses (Steven, 14 Nov): the rule

- A boss fight that guards something the game leans on is a **core level on the main road, early, and
  can't be skipped**: no "skip for now", and the jobs after it stay locked until he's beaten
  (`Boss.CORE`, `Boss.blocker`). Today: levels 6 and 11.
- **The last level of every zone is a boss fight** (`Boss.is_level`): the Baron's intro and outro, his
  black-and-gold ticket on the map, the 500 bonus. Zones were re-cut so each ends on its hardest job
  (1–8, 9–14, 15–20, 21–28, 29–32, 33–40, then as before), and four pairs of levels swapped places
  (53/54, 58/61, 67/68, 73/75) in the plan, the captions and `levels.json`.
- **Detours are for the optional things**: cosmetics, temporary power-ups, coins and less vital upgrades.
- **The story is said out loud by the Baron**, one line going into each main-road fight and one as he
  loses it (`Boss.STORY`): we're the last independent courier in town, and he wants the town's deliveries
  to himself. Level 5's line is the introduction. Keep them short; each follows that zone's board clues.
- **On the map, what can be tapped is a pinned ticket** (jobs, detours, chests: same paper, band, tab and
  pin); scenery and the lore clippings are faint and pencil-outlined (`RoadMap._bg`, `PENCIL`).

## Gas (Steven, 14–15 Nov)

- Playing and retrying levels is free. Gas buys help past the free allotment (each level's free hints,
  `Progress.hint_slots()`, and each try's free undos, `Progress.undo_slots()`). On a level (kept across
  retries, for the session: `Game.gas_bought`): one tank makes undos and hints both unlimited for the
  rest of the level. (Before: a tank bought a few undos or one hint, and only a second made them unlimited.)
- Tanks come back on their own, one an hour (was 30 minutes), up to 3. Bonus tanks (`reserve_gas`: chests,
  detours, the ad) sit on top, never come back, and are spent first. Out of gas, the pretend ad pays 2
  bonus tanks (unlimited help on two levels) and then does the hint or undo. The Dollaroo station refills.
- The first time help would cost gas, `GasExplainer` shows how (a can pours into the button), with the
  beta's note that the ads are pretend and skippable and that Testers → Unlimited gas turns it off.
- Old saves' banked undos (from the undo ad) became bonus tanks. Skips are unchanged (free).
- **Dollaroos are switched off** (Steven, 15 Nov: "For now let's cut them, we can always bring back"):
  `Progress.COINS := false`. Nothing earns, shows or spends them; the balance stays in the save. The gas
  station offers the pretend ad (+2) instead of selling a tank. Turning COINS on restores all of it.

## Being tried (tester option)

- **Headlights** (Steven, 14 Nov; on by default since the same day). Options → Testers → Headlights:
  Earned (the default), Off (the game as it was), or fixed at 1, 2, 3 or 5. Self-tests play with them
  off unless given `--foresight=N`. With them on, the route can only be plotted as far ahead of the van as its lights
  reach: draw further and the van follows behind, delivering as it goes, and what it's driven can't be
  undrawn. Lifting the finger sends it the rest of the way. The aim: stop players solving the whole level
  as a ghost route before the van moves.
  - **Earning them** (`Progress.headlights()`): Dim headlights (1), found on job 2's road (jobs 1 and 2 are driven in the dark); Headlights (2) and High beams
    (3) from the two core boss fights on the main road, levels 6 and 11 (`Boss.CORE`); Rally lights (4)
    from the Hostile Takeover detour; Lighthouse (5) for finishing every speedrun course. Capped at 5.
  - **Undo** in this mode goes back to the last stop (a delivery, pickup or swap) and costs no star.
    Undos per level (`Progress.undo_slots()`, both modes): 1, plus two from each core boss (levels 6 and 11), so 5.
  - The chute shows what's really aboard, there's no crusher, and a finger sliding back over driven road
    only drops the plan ahead.
  - `BuffCard` is the reward moment and the first-time explanation. Ratings carry `foresight`,
    `seconds_before_first_move`, `longest_pause` and `seconds_thinking` in their stats (never shown).
  - In `scripts/game.gd` it's everything named `_fs…`; the self-test is `--autosight --foresight=N`
    (`--foresight=-1` is Earned).
  - Not done: levels re-tuned for it (the engine's road view, not its plan view, is the measure of a
    player who can't plan with the ghost); strict detours (no undos) and speedruns are harsh with one
    bulb; target times for the speedruns so Lighthouse is more than "finished them".

## Tabled

- **Overtime**, an endless shift on one tank of miles (undo is free but doesn't refund miles). Possibly
  with roguelike elements, daily seeds and older seeds playable; possibly the main mode one day.
- **Special requests**: an optional second goal per level ("deliver the red one last"), generated from
  the solver. Needs maps with several solutions.
- **Level codes and an editor** for sharing levels with friends.
- **New mechanics**: cowcatcher (cross your own track once), paint station, roundabouts.
- **Per-level tester stats** (attempts, retries, time), with a privacy policy line, to calibrate the
  level scores against real players.

## Future ideas (Steven, 15 Nov): parked, no action yet

Monetization, if the game ever goes beyond friends (everything is pretend until then):

- **Checkpoints: built 15 Nov** (`scripts/checkpoint.gd`). One at the entrance to each zone after the
  first, the first time you start any job in it (tied to the zone, not a level, since levels can be
  skipped). One pretend ad, then +1 gas. Waved through if you've watched an ad since the last one. Senator
  Crumb's Committee on Roads in the fine print, a gold H on the inspector's clipboard. The tester option
  "Full license" stands in for premium.
- **The premium version** (not built: needs a decision on what it costs and does with gas ads) removes
  every ad, checkpoints included, branded as getting legal: a full
  commercial license, or hiring a lawyer who knows your rights and waves the van through. Fits the 14 Nov
  rule (the Baron never sells anything real): the lawyer sells it, not him. App Review needs the purchase
  screen to say plainly what it buys.
- **Leave a legacy.** After level 100, and/or for the top 1% furthest along, a chance to pay (about $10)
  to name and describe a cosmetic that gets added to an existing category, credited to them. Moderated:
  nothing offensive, and we draw it.

## Level engine follow-ups

See the end of `design/level_engine.md`. The first one matters most: after each build, note which levels
felt too easy or like a wall, and redo those slots (`python3 tools/engine/gen_all.py --seed 2 <slots>`).
