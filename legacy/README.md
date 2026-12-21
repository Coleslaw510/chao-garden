# Chao Garden

A Chao Garden for iPhone: hatch an egg, feed it Chaos Drives, watch it evolve.
Built with pure SwiftUI for iOS 17+, no third-party dependencies and no binary art assets.

This is an unofficial fan project. It ships no SEGA assets — every Chao, tree and
pond in the game is drawn procedurally in Swift. See [NOTICE.md](NOTICE.md).

![The garden](docs/screenshots/01-garden.png)

## What it does

A Chao lives in a garden on a real clock. It gets hungry, gets sleepy when the
sun goes down, wanders, plays, forages for fruit when it is starving, and grows
up. You feed it, pet it, and hand it the items that decide what it becomes.

| System | Behaviour |
|---|---|
| **Stats** | Swim, Fly, Run, Power and Stamina, 1–99, with E–S grades. Only items raise them. |
| **Needs** | Fullness, happiness and energy decay on a garden clock; sleep restores energy. |
| **Evolution** | Egg → child → adult at 60 garden hours and a 60 stat total. The dominant stat picks the line, alignment picks the variant: Hero Swim, Dark Power, Neutral Run. |
| **Items** | Yellow/Purple/Green/Red Chaos Drives (+3 to one stat), ten animals (+4/+2, a body trait and an alignment nudge), fruit (free, renewable). |
| **Garden** | Day/night cycle, a fruit tree that ripens on its own, up to eight Chao, autosaving. |

<p align="center">
  <img src="docs/screenshots/02-chao-card.png" width="240" alt="Chao card with stats and needs" />
  <img src="docs/screenshots/05-shop.png" width="240" alt="Garden shop" />
  <img src="docs/screenshots/06-roster.png" width="240" alt="Roster" />
</p>

These screenshots are captured automatically by the UI test suite on an iPhone
simulator, so they cannot drift from the real app.

## Build it

The Xcode project is generated, not committed. You need Xcode 16+ and XcodeGen:

```sh
brew install xcodegen
git clone https://github.com/Coleslaw510/chao-garden.git
cd chao-garden
xcodegen generate
open ChaoGarden.xcodeproj
```

Pick your team in *Signing & Capabilities*, choose a device, and run.

### Install it on your phone without a Mac build

Every push to `main` builds an **unsigned IPA** on a GitHub-hosted macOS runner:

1. Open the [Actions](https://github.com/Coleslaw510/chao-garden/actions) tab and
   pick the latest *Build unsigned IPA* run.
2. Download the `ChaoGarden-unsigned-ipa` artifact.
3. Unzip it, then sign and install with whatever you normally use
   (Sideloadly, AltStore, ESign, your own certificate).

The bundle identifier is `com.coleslaw.chaogarden`.

## How it is put together

The simulation is a standalone Swift package with no UIKit or SwiftUI
imports, which is why it can be tested on any machine in seconds. The app is a
renderer and a set of controls on top of it.

| Layer | Where | Responsibility |
|---|---|---|
| Simulation | `Packages/ChaoCore` | Stats, needs, behaviour, evolution, economy, save format. Pure Swift. |
| Tuning | `ChaoCore/Tuning.swift` | Every rate, threshold and price in one struct. |
| Scene | `ChaoGarden/Scene` | SwiftUI `Canvas` garden plus the procedural ground and Chao art. |
| UI | `ChaoGarden/UI` | HUD, Chao card, shop, roster, settings. |
| Store | `ChaoGarden/App/GardenStore.swift` | Bridges the package to SwiftUI, owns autosave and toasts. |

```
Packages/ChaoCore/Sources/ChaoCore/
  Chao.swift        # the Chao: needs, behaviour, evolution, item effects
  Garden.swift      # the world: tick loop, player actions, log
  Stats.swift       # five stats, grades, dominant-stat rules
  Items.swift       # drives, animals, traits, palettes
  Evolution.swift   # (in Chao.swift) kind/alignment resolution
  Tuning.swift      # all balance numbers
  SaveCodec.swift   # versioned, atomic JSON saves
  Geometry.swift    # Vec2, GardenRect, seeded RNG
```

## Tests

```sh
cd Packages/ChaoCore && swift test     # simulation, fast and headless
xcodebuild test -scheme ChaoGardenTests -destination 'platform=iOS Simulator,name=iPhone 16'
```

The package tests cover stat clamping, grade bands, evolution gating, hunger and
energy decay, sleeping at night, staying inside the garden bounds, foraging,
persistence round-trips and version rejection.

## Docs

- [Design and systems](docs/DESIGN.md) — how every number works, and where this
  deliberately differs from SA2
- [Roadmap](docs/ROADMAP.md) — racing, karate, breeding, reincarnation
- [Assets](docs/ASSETS.md) — how to drop real art in without committing it

## Licence

Code is MIT. Sonic, Chao and Sonic Adventure 2 are SEGA trademarks; this project
is not affiliated with SEGA and contains none of their assets.
