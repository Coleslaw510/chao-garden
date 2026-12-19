# Chao Garden — Design & Systems

This is the working spec for the game. It describes what v0.1 actually does, how
each number is derived, and where the implementation deliberately differs from
Sonic Adventure 2.

The whole simulation lives in `Packages/ChaoCore` and is platform independent.
The app is a thin renderer on top of it, which is why every rule below can be
tested without a simulator. Every number quoted here is the default in
`Tuning.swift`; nothing else in the code hard-codes balance.

---

## 1. Time

The garden runs on **garden hours**.

| Concept | Value |
|---|---|
| `secondsPerGardenHour` | 15 real seconds |
| One full day | 6 real minutes (24 garden hours) |
| Night | 21:00 → 06:00 |
| Starting time | 08:00 |
| Fast-forward | ×8 simulation speed |

Chao sleep through the night and wake at dawn. Fast-forward exists so you can
reach an evolution without watching a night go by.

## 2. The Chao

### 2.1 Stats

Five attributes, 1–99 each, as in SA2:

| Stat | Raised by |
|---|---|
| Swim | Yellow Chaos Drive (+3), water animals |
| Fly | Purple Chaos Drive (+3), bird and bat animals |
| Run | Green Chaos Drive (+3), land animals |
| Power | Red Chaos Drive (+3), heavy animals |
| Stamina | Fruit (+1), animal secondary bonuses (+2) |

Stats **never** rise from time passing. Only items raise them, which keeps the
feeding decisions meaningful. Grades shown beside each bar: E (<10), D (<20),
C (<35), B (<50), A (<75), S (75+).

### 2.2 Needs

| Need | Decay | Restored by |
|---|---|---|
| Fullness | 0.12 / garden hour (0.024 while asleep) | Fruit (+0.40), animals (+0.10) |
| Happiness | 0.035 / garden hour, down to a floor of 0.30 | Petting (+0.12), fruit (+0.05), drives (+0.04), animals (+0.06), evolving (+0.15) |
| Energy | 0.06 / garden hour awake | Sleeping (+0.50 / garden hour), drives (+0.08) |

Two rules keep an idle garden calm rather than miserable:

* Happiness drifts toward **0.30**, not zero. It only collapses when fullness is
  actually zero, so a garden you have not touched in an hour is peaceful, not
  tragic.
* Hunger burns at a fifth of its rate while a Chao sleeps, so nobody wakes up
  starving every morning.

Mood is derived from those three numbers (`Chao.mood`), and drives both the face
the sprite draws and the status line in the UI.

### 2.3 Behaviour

A weighted state machine re-rolls when the current behaviour's timer expires.

| Condition (checked in order) | Behaviour |
|---|---|
| Night, energy < 0.85 | `sleep` until dawn |
| Fullness < 0.55 and food exists | `forage`: walk to the tree, eat one fruit |
| 42% | `walk` to a random point |
| 20% | `idle` |
| 16% | `play` |
| 12% | `fly` |
| 10% | `swim` |

Movement speed is `walkSpeed × (1 + runLevel / 220)`, so Run training makes a
Chao visibly faster. Positions are clamped to the walkable rect and stored
normalized (0–1), so a save looks identical on any screen size.

### 2.4 Lifecycle

```
egg ──25 s──▶ child ──age ≥ 60 h AND stat total ≥ 60──▶ adult
```

Eggs hatch on their own after 25 seconds, or immediately from the Chao card. A
crack appears in the sprite past 55% progress.

On becoming an adult, the Chao takes the evolution line of its **highest
non-stamina stat**, provided that stat is at least 20; otherwise it stays
Neutral. Stamina is a support stat and never decides a form.

Alignment is decided separately by accumulated alignment points (+20 Hero,
−20 Dark, otherwise Neutral), so the displayed form is `Alignment + Kind`:
`Hero Swim`, `Dark Power`, `Power`, or `Child` before evolving.

### 2.5 Alignment

Points run −100…+100. Animals carry a shift: most Hero animals +1, most Dark
animals −1, neutral animals 0. SA2 ties alignment to which character raises the
Chao; v0.1 deliberately uses items only, which removes a dependency on playable
Sonic characters we do not ship. A "trainer persona" is planned instead.

## 3. Items

### 3.1 Chaos Drives

The colour-to-stat mapping matches SA2.

| Drive | Colour | Stat | Cost |
|---|---|---|---|
| Swim | Yellow | Swim | 40 |
| Fly | Purple | Fly | 40 |
| Run | Green | Run | 40 |
| Power | Red | Power | 40 |

Each drive gives `+3` levels, `+0.08` energy and `+0.04` happiness.

### 3.2 Animals

Ten animals ship in v0.1. Each gives `+4` primary, `+2` secondary, an alignment
shift, and a **trait** that changes the sprite.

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

Adding animals is pure data (`AnimalKind.catalog`); no simulation code changes.

### 3.3 Fruit

Fruit is free and renewable. The tree holds up to 4 and ripens one every 18
seconds. Picking a fruit moves it from the tree to the pantry. A hungry Chao
helps itself from either place, which is why a garden left alone feeds itself
instead of starving.

## 4. Economy

| Sink | Cost |
|---|---|
| Chaos Drive | 40 rings |
| Animal | 110–180 rings |
| New egg | 200 rings |

A new garden starts with 500 rings, 3 fruit, 2 on the tree, one egg and one drive
of each colour. That purse is deliberately worth roughly one evolution: about
48 levels from drives, plus fruit stamina, clears the 60-total threshold.

Rings are **not earnable yet**, so the shop is spend-only in v0.1. Racing and
karate are the intended income sources (see `ROADMAP.md`).

## 5. Deliberate deviations from SA2

| SA2 | Here | Why |
|---|---|---|
| 3D garden with camera control | 2D diorama, fixed camera | A 2D garden reads clearly on a phone and is far cheaper to build well. |
| Character-driven alignment | Item-driven alignment | Removes the dependency on playable characters we do not ship. |
| Second evolution per type | Modelled (`Evolution.tier == 2`), not unlocked | Data model is ready; art and rules are not. |
| Racing, karate, kindergarten, black market, breeding | Not yet | See `ROADMAP.md`. |
| Death and reincarnation | Not yet | Needs a long-lived save format, which we already have. |

## 6. Balance and how it was checked

`TrajectoryTests` runs a garden for three in-game days at 30 fps and asserts the
invariants on every tenth tick: needs stay in 0–1, nobody leaves the walkable
rect, the pantry never goes negative, and the Chao does sleep at night and does
forage when hungry.

That test found three real problems in the first pass:

1. **Energy flatlined by midday.** Decay was 0.20/hour, i.e. 3.0 over a 15-hour
   day. Now 0.06/hour, which produces a believable arc from 1.00 at dawn to 0.28
   by evening.
2. **The garden could not feed itself.** Hunger drained 5.3 fullness a day while
   the tree supplied 2.8. Hunger is now 0.12/hour and the tree ripens four times
   faster, so an untouched garden holds fullness between 0.6 and 0.8.
3. **Happiness bottomed out with nothing to restore it.** It now drifts to a
   floor of 0.30, and only collapses when the Chao is genuinely starving.

Re-run them any time with:

```sh
cd Packages/ChaoCore && swift test --filter TrajectoryTests
```
