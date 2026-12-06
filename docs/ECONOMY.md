# Realm Idle Legends: economy model

**Single source of truth:** `resources/balance.json`
- The game reads it through `scripts/data/Balance.gd`.
- The simulator reads the same file through `tools/economy_sim.py`.
- `tests/balance_golden.json` pins the formulas, and the Godot test `Balance.gd matches tools/economy_sim.py golden values` fails if the two ever disagree.

**Workflow for any tuning change:**
1. Edit `resources/balance.json`.
2. Run `python3 tools/economy_sim.py --check`. It checks the pacing targets below.
3. Also run it with `--profile casual --days 30`.
4. Regenerate the golden file: `python3 tools/economy_sim.py --golden tests/balance_golden.json`.
5. Run the Godot suites.

## 1. Currencies: every one has a source and a sink
| Currency | Sources | Sinks | Purpose |
|---|---|---|---|
| Gold | Kills (boss ×5, warlord ×9), offline earnings, Time Warp, dungeon rooms | Hero recruits and levels | Moment-to-moment growth. Resets on Ascension. |
| Gems | 7-day calendar (190/week), daily missions (3×15 + 40 bonus), achievements (10 → 400 per tier), first boss clears (5; warlords 25), optional gem ad (15, 3/day), dungeon clears (15), purchases | Summon (100), Time Warp (60 = 2 h of offline gold), cosmetics (250–400) | Flexible premium currency. It never buys raw power directly. |
| Tickets | Calendar (days 2 and 6), mission bonus, Starter Pack | Extra Daily Dungeon runs (1 each) | Lets engaged players run more dungeons. |
| Essence | Salvage (rarity-scaled), dungeon rooms, calendar, mission bonus | Gear upgrades (cost 4 × 1.16^level) | Gear progression. Replaces 2.x "upgrade mats". |
| Legend Marks | Ascension, `floor(0.3 × e^(0.15 × ln HP(best)))` from stage 60 | None (permanent) | Each mark gives +10% DPS (it boosts DPS only; see iteration note 1). |
| Skill Points | 1 start, +1 per 10 new best stages (never re-farmable), every 3rd achievement tier | Skills (4 actives, passives) | Long-term choice and identity. |

Removed dead currencies: spin tokens, hero shards and 2.x "upgrade mats" (converted to Essence during migration).

## 2. Core formulas (parameters from balance.json)

**Enemy HP**
- `18 × Π segment growth` (a sketch of the formula follows this list).
- Segment growth rates: 1.18 until stage 60, 1.16 until 200, 1.13 until 600, 1.09 until 1500, 1.06 until 5000, then 1.03.
- Boss ×7 every 10 stages; warlord ×11 every 50 stages.
- Clamped at `ln HP ≤ 690`, so values stay finite in a float.
- There is no hard cap. The 2.x `1e15` cap was the bug behind late-game stagnation.

A sketch of the HP formula, reconstructed from the parameters above (Balance.gd and `tools/economy_sim.py` are the authoritative implementations):

```text
HP(s) = 18 × Π growth(k)   for k = 1 … s−1
growth(k) = 1.18 (k < 60), 1.16 (k < 200), 1.13 (k < 600), 1.09 (k < 1500), 1.06 (k < 5000), 1.03 after
× 7 on boss stages (every 10th), × 11 on warlord stages (every 50th)
```

Check: HP(9) = 18 × 1.18⁸ ≈ 67.7, and HP(10) = 18 × 1.18⁹ × 7 ≈ 558.9, matching the golden values.

**Gold per kill**
- `HP × ratio`, where ratio is 0.10 decaying 0.0002 per stage to a floor of 0.08.
- Early bonus: up to +25% until stage 20.
- Gold/HP settles at about 0.065 from stage 150 on (no inflation drift, per `--curves`).

**Heroes**
- 24 heroes, unlocked by stage (1, 4, 10, 18 … 1600).
- Level cost × 1.075 per level.
- Every 25 levels, DPS ×2; from level 100, ×3.
- Role synergy: +5% per distinct role owned.

**Tap**
- Tap damage is 30% of DPS (minimum 2).
- Crit 5% (gear raises it), ×3.
- Capped at 20 taps/s.

**Offline earnings**
- Idle DPS only, 40% efficiency, capped at 8 h.
- Minimum 60 s away.
- Kill time is floored at 3 s, so strong heroes can't produce absurd windfalls.
- Double offline gold via one optional rewarded ad (only after ≥ 5 min away).

**Ascension**
- Unlocks at stage 60.
- Resets stage, gold and heroes.
- Keeps gear, skills, marks, achievements, gems and cosmetics.

## 3. Pacing targets and simulated results
Both profiles use real session shapes:
- **Engaged:** about 80 active minutes per day, 2 taps/s, optimal buying, 110 free gems/day.
- **Casual:** about 30 active minutes per day, 0.8 taps/s, 70 gems/day.

Both profiles include offline gaps between sessions plus an 8-hour night.

| Milestone (active minutes) | Target | Engaged | Casual |
|---|---|---|---|
| First upgrade | ≤ 0.5 | 0.4 | 0.4 |
| Stage-10 boss beaten | 1.5–6 | 2.0 | 2.5 |
| Stage 25 | 3–12 | 4.7 | 5.9 |
| Ascension unlocked (stage 60) | 20–60 | 29.2 | 23.5 |
| First Ascension | ~1 h | 68.9 | 59.2 |

The casual profile unlocks Ascension earlier in active minutes because its longer offline gaps pay more gold per active minute. That is intended: idle play is respected.

| Best stage reached | Target (engaged) | Engaged | Casual |
|---|---|---|---|
| Day 1 | 100–260 | 151 | 98 |
| Day 7 | 600–1700 | 1297 | 541 |
| Day 14 | — | 2250 | 1084 |
| Day 30 | 2000–4500 | 3580 | 1935 |
| Ascensions by day 30 | — | 43 | 28 |

- **No walls:** the best stage rises within every 3-day window for 30 days in both profiles (checked by `--check` and the Python harness).
- **Longest stall:** the longest active stretch without a new stage in a run is 19 min (engaged, late game, before the next Ascension) and 4.6 min (casual).
- **Offline value:** an 8-hour night is worth about 77 minutes of active play (40% efficiency; the cap stops it growing further), so coming back always pays without making active play pointless.

Ascension cadence (engaged): the first comes at about 8.4 h wall-clock (69 active minutes), then roughly 2–4 per day. Each run's mark gain grows about ×2.5 because marks scale with ln HP(best). That is why marks display with suffixes (K, M, … aa).

## 4. Monetization inside the economy (fair by construction)
| Offer | What it gives | Economic impact |
|---|---|---|
| Rewarded ad: gold boost | 2x kill gold for 30 min; stacks to 2 h; 6/day | Worth at most about 2 h of gold per day. Pure time-saver. |
| Rewarded ad: double offline | ×2 on one offline claim (≥ 5 min away) | Doubles at most 8 h × 40% of idle gold. |
| Rewarded ad: gems | 15 gems, 3/day | 45 gems/day, less than half of a summon. |
| Supporter Pack ($4.99, once) | Ad rewards without watching, 500 gems, 2 cosmetics | Convenience plus cosmetics. Same daily caps as everyone. |
| Starter Pack ($1.99, once) | 300 gems, 5 tickets, 150 Essence, 1 Epic item | About 3 days of free-player resources. One Epic is about +42% weapon DPS, which F2P players get from pity summons in about a week. |
| Gem packs ($0.99 / $4.99 / $9.99) | 250 / 1,400 / 3,000 gems | Summons, cosmetics, Time Warp. Summon pity (Epic within 10) caps the value of spending. |

There is nothing to buy for Legend Marks, DPS or gold multipliers, or Skill Points. The 2.x permanent +10–50% DPS/gold SKUs are gone.

## 5. Exploits closed (all have automated tests)
- **Clock rollback:** a `max_seen_unix` high-water mark means daily rewards, missions, dungeon runs, ad caps and offline time can't be re-earned by moving the clock (TR daily, missions, dungeon, ads; ST clock chaos).
- **Double claims:**
  - Offline gold is banked once in `pending_offline` and persisted, so a force-quit can't duplicate it.
  - Mission, bonus and achievement claims are single-shot.
- **Skill-point re-farm:** SP come only from new best stages.
- **Auto-clickers:** 20 taps/s cap.
- **Offline windfall:** 8 h cap plus the kill-time floor.
- **Save edits:**
  - Every loaded value is clamped and validated.
  - Entitlements must be real booleans for known products.
  - Purchases require verified Play signatures.

## 6. Iteration log (what the sim caught)
1. Marks applied to gold as well as DPS caused runaway compounding: day 7 was past stage 5000 and gold/HP drifted upward. Marks now boost DPS only.
2. `mark_exp` sets the long-term slope. 0.25 made every Ascension trivially fast; 0.15 gives about ×2.5 per run.
3. Offline earnings without a kill-time floor paid 10+ hours of active-equivalent gold for an 8-hour night once DPS one-shot enemies. The 3 s floor settles it at about 77 active minutes.
4. A day-5 to day-7 wall (roster costs outpaced marks) was removed by the late ×3 milestone from level 100 and by spreading the later roster unlocks (590 → 1600).
5. Mark totals reach 1e17+, so every currency uses the shared `format_num` with suffixes up to Dc, then aa, ab, and so on.
