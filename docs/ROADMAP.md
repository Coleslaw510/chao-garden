# Roadmap

Ordered by "what makes the garden feel alive" rather than by technical
convenience. Each milestone is meant to be shippable on its own.

## M0 — Playable garden (done, v0.1)

- [x] Egg → child → adult lifecycle with evolution lines
- [x] Five stats, three needs, weighted behaviour state machine
- [x] Feeding fruit, Chaos Drives, animals with traits
- [x] Day/night cycle with sleeping
- [x] Fruit tree that ripens on its own, and hungry Chao that forage
- [x] Shop, roster, settings, rename, release
- [x] JSON save with versioning, autosave, atomic writes
- [x] Procedural art for every sprite (no third-party assets)
- [x] CI: unsigned IPA + unit tests + UI screenshots

## M1 — Make it feel good

- [ ] Sound: footstep, hatch, eat, happy chirp, night ambience
- [ ] Haptics on pet/feed/hatch
- [ ] Pick up and carry a Chao with your finger
- [ ] Speech-bubble reactions and a happiness particle burst
- [ ] Landscape support and iPad layout

## M2 — Something to do with your Chao

- [ ] **Chao Race**: a course with gates scored on Swim/Fly/Run/Power, an AI
      rival, ring prizes, and a stat-based finish time
- [ ] **Karate**: turn-based stat contest against a rival Chao
- [ ] Rings become earnable, closing the economy loop
- [ ] Race records per Chao

## M3 — Depth

- [ ] Second evolution tier (Hero/Dark variants per type)
- [ ] Breeding: two adult Chao produce an egg that inherits averaged stats and
      a palette from both parents
- [ ] Lifespan, reincarnation, and a memorial for Chao that pass on
- [ ] Illness and the doctor
- [ ] Kindergarten: lessons that raise small stat amounts over time

## M4 — Garden as a place

- [ ] Multiple gardens (Hero / Dark / Neutral) with separate saves
- [ ] Decoration placement and a small furniture catalogue
- [ ] Weather (rain waters the tree, storms make Chao hide)
- [ ] A visitor Chao that wanders in from another save

## M5 — Ship quality

- [ ] Save migration tests across versions
- [ ] Accessibility: VoiceOver labels for every HUD control, larger type
- [ ] Performance pass: texture atlas instead of per-Chao textures
- [ ] App icon and launch art pass

## Non-goals

- No monetisation, ads, accounts, or analytics.
- No SEGA assets in this repository, ever. See `ASSETS.md`.
