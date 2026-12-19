# Assets

## The rule

This repository contains **no SEGA assets**. Every Chao, tree, pond and icon is
drawn procedurally in Swift (`ChaoArt.swift`, `GardenArt.swift`). That is what
makes it safe to keep the repo public.

If you want to build a private version with real Sonic Adventure 2 rips, keep
them out of git. `.gitignore` already excludes `LocalAssets/`.

## Why it matters

Chao, Sonic and the Chao Garden are SEGA trademarks and their art is SEGA
copyright. A fan project that is non-commercial and personal is a very different
risk profile from one that is published to the App Store, monetised, or
distributed with ripped assets. Practically:

- Keep the public repo asset-free (as it is now).
- Do not sell it, do not put it on the App Store, do not run ads.
- Do not distribute a build with ripped assets publicly.
- Keep the disclaimer in `NOTICE.md` and in the app's Settings screen.

This is not legal advice; it is the conservative default this project follows.

## How to drop real art in

The renderer looks up art in one place, so swapping is mechanical.

### 1. Add the files

Put a texture atlas in the app bundle:

```
ChaoGarden/Resources/Chao.atlas/
    chao_neutral_child.png
    chao_swim_adult.png
    chao_hero_swim_adult.png
    chao_dark_power_adult.png
    egg.png
    ...
```

### 2. Name by form

`ChaoArt.signature` already computes the exact form key the game uses:

```
<kind>_<alignment>_<stage>
```

with `kind ∈ {neutral, swim, fly, run, power}`,
`alignment ∈ {neutral, hero, dark}`,
`stage ∈ {child, adult}`.

Filenames should be `chao_<kind>_<alignment>_<stage>.png`, plus `egg.png`.

### 3. Teach the lookup

`ChaoArt.texture(for:size:)` is the single seam. Add a bundle check before the
procedural fallback:

```swift
static func texture(for chao: Chao, size: CGSize) -> SKTexture {
    let name = atlasName(for: chao)          // "chao_swim_hero_adult"
    if let art = SKTextureAtlas(named: "Chao").textureNamedIfPresent(name) {
        return art
    }
    return proceduralTexture(for: chao, size: size)
}
```

Keeping the procedural path as the fallback means the app still runs (and CI
still passes) on a machine without the atlas — which is exactly what the public
repo does.

### 4. Animation

Today each Chao is one static texture with transform-based motion (hop, bob,
squash, spin). Real sprite sheets would replace `ChaoNode.animate(behavior:)`
with frame animations keyed on the same `Behavior` enum:

| Behavior | Suggested frames |
|---|---|
| `walk` | 4-frame hop cycle |
| `fly` | 4-frame wing flap |
| `swim` | 4-frame paddle |
| `sleep` | 2-frame breathing |
| `eat` | 3-frame chew |

## Audio

Not in v0.1. When it lands, audio should be **original or licensed**, not rips —
sound effects are the easiest thing to get a takedown over and the hardest to
claim as fair use.
