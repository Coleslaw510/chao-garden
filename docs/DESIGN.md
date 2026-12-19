# Chao Garden — Design & Systems

This is the working spec for the game. It describes what v0.1 actually does, how
each number is derived, and where the implementation deliberately differs from
Sonic Adventure 2.

The whole simulation lives in `Packages/ChaoCore` and is platform independent.
The app is a thin renderer on top of it, which is why every rule below is
unit-testable without a simulator.

---

## 1. Time

The garden runs on **garden hours**.

| Concept | Value |
|---|---|
| `secondsPerGardenHour` | 15 real seconds |
| One full day | 6 real minutes (24 garden hours) |
| Night | 21:00 → 06:00 |
| Starting time | 08:00 |

Chao sleep through the night and wake at dawn. Fast-forward (the ⏩ button)
multiplies simulation time by 8, which is how you get through a night quickly
when you are testing or just want the garden to move.

## 2. The Chao

### 2.1 Stats

Five attributes, 1–99 each, exactly as in SA2:

| Stat | Raised by |
|---|---|
| Swim | Yellow Chaos Drive, water animals |
| Fly | Purple Chaos Drive, bird/bat animals |
| Run | Green Chaos Drive, land animals |
| Power | Red Chaos Drive, heavy animals |
| Stamina | Fruit (+1), animal secondary bonuses |

Stats **never** rise from time passing. Only items raise them. This is
deliberate: it keeps the player's feeding decisions meaningful.

Grades shown next to each bar: E (<10), D (<20), C (<35), B (<50), A (<75),
S (75+).

### 2.2 Needs

Three needs decay continuously:

| Need | Decay | Restored by |
|---|---|---|
| Fullness | 0.30 / garden hour | Fruit (+0.35), animals (+0.1) |
| Happiness | 0.10 / garden hour | Petting (+0.12), fruit (+0.05), drives (+0.04), animals (+0.06), evolving (+0.15) |
| Energy | 0.20 / garden hour awake | Sleeping (+0.60 / garden hour), drives (+0.08) |

A Chao at zero fullness loses an extra 0.05 happiness per hour. Mood is derived
from these three numbers plus happiness thresholds — see `Chao.mood`.

### 2.3 Behaviour

A weighted state machine re-rolls every few seconds:

| Roll | Behaviour | Notes |
|---|---|---|
| hunger < 0.35 and food exists | `forage` | Walks to the fruit tree and eats a fruit from the pantry or the tree |
| night and energy < 0.85 | `sleep` | Stays asleep until dawn |
| 42% | `walk` | Random point in the walkable rect |
| 20% | `idle` | |
| 16% | `play` | Little spin |
| 12% | `fly` | Hovering hop |
| 10% | `swim` | |

Movement speed is `walkSpeed × (1 + runLevel / 220)`, so Run training makes a
Chao visibly faster. Positions are clamped to the walkable rect, and stored
normalized (0–1) so a save looks the same on any screen.

### 2.4 Lifecycle

```
egg ──25s──▶ child ──age ≥ 60h AND stat total ≥ 60──▶ adult
```

* Eggs hatch automatically after 25 seconds, or immediately with the "Hatch
  now" button. A crack appears in the sprite past 55% progress.
* On becoming an adult the Chao takes the evolution line of its **highest
  non-stamina stat** if that stat is ≥ 20, otherwise Neutral.
* Alignment is decided separately by accumulated alignment points
  (≥ +20 Hero, ≤ −20 Dark, otherwise Neutral).

So the displayed form is `Alignment + Kind`, e.g. `Hero Swim`, `Dark Power`,
`Power`, or `Child` before evolving.

### 2.5 Alignment

Points run −100…+100. Animals carry a shift: most Hero animals +1, most Dark
animals −1, neutral animals 0. In v0.1 there is no character-based alignment
(SA2 ties this to which character you raise the Chao with); feeding is the only
input, which keeps the loop simple and testable. Planned: raising with a Hero or
Dark "trainer" persona.

## 3. Items

### 3.1 Chaos Drives

Colour-to-stat mapping matches SA2:

| Drive | Colour | Stat |
|---|---|---|
| Swim | Yellow | Swim |
| Fly | Purple | Fly |
| Run | Green | Run |
| Power | Red | Power |

Each drive is `+3` levels, `+0.08` energy, `+0.04` happiness. Cost: 40 rings.

### 3.2 Animals

Ten animals ship in v0.1. Each gives `+4` primary, `+2` secondary, an alignment
shift, and a **trait** that changes the sprite (wings, fins, horns, ears, tail,
speed legs, fur ruff).

| Animal | Primary | Secondary | Alignment | Trait | Cost |
|---|---|---|---|---|---|
| Cheetah | Run | Stamina | +1 | Speed Legs | 120 |
| Penguin | Swim | Stamina | +1 | Flippers | 120 |
| Parrot | Fly | Stamina | +1 | Wings | 120 |
| Gorilla | Power | Stamina | +1 | Ruff | 120 |
| Rabbit | Run | Fly | +1 | Long Ears | 140 |
| Bat | Fly | Run | −1 | Wings | 140 |
| Shark | Swim | Power | −1 | Flippers | 160 |
| Dragon | Power | Fly | −1 | Horns | 180 |
| Lizard | Run | Power | −1 | Tail | 140 |
| Bear | Power | Stamina | 0 | Ruff | 110 |

Adding animals is pure data (`AnimalKind.catalog`) — no simulation code changes.

### 3.3 Fruit

Fruit is free and renewable: the tree holds up to 3 and ripens one every 45
seconds. Picking a fruit moves it from the tree to the pantry. A hungry Chao
will help itself from either place, which is why a garden left alone does not
starve immediately.

## 4. Economy

| Sink | Cost |
|---|---|
| Chaos Drive | 40 rings |
| Animal | 110–180 rings |
| New egg | 200 rings |

Starting state: 500 rings, 3 fruit, 2 fruit on the tree, one egg, and one drive
of each colour.

**Not implemented yet:** rings are not earned yet, so the shop is a spending-only
economy in v0.1. Racing and karate (below) are the intended income sources.

## 5. Deliberate deviations from SA2

| SA2 | Here | Why |
|---|---|---|
| 3D garden, camera control | 2D diorama, fixed camera | Scope. A 2D garden reads clearly on a phone and is far cheaper to build well. |
| Stats up to 99 with per-level grade curves | Same range, simpler grade bands | Grades are cosmetic; the curve can be tuned later. |
| Character-driven alignment | Item-driven alignment | Removes a dependency on playable Sonic characters we do not ship. |
| Second evolution (Hero/Dark variants per type) | Modelled (`Evolution.tier == 2`) but not unlocked | The data model is ready; the art and rules are not. |
| Chao Racing, Karate, Kindergarten, Black Market, breeding | Not yet | See `ROADMAP.md`. |
| Death and reincarnation | Not yet | Needs a long-lived save format, which we have. |

## 6. Tuning

Every number above lives in `Tuning` (`Packages/ChaoCore/Sources/ChaoCore/Tuning.swift`).
Nothing else hard-codes a rate, a threshold or a price. Change the struct, run
`swift test`, and the whole game follows.

`Tuning.fast` is a test profile with 1-second garden hours, so a 60-hour
lifecycle runs in a minute of test time.
