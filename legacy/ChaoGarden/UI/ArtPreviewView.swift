#if DEBUG
import SwiftUI
import UIKit
import ChaoCore

/// Debug-only gallery of the procedural art, opened with the `-artpreview`
/// launch argument. It renders every generated bitmap as a plain SwiftUI image,
/// which makes it possible to check the art without a device and without
/// depending on a Metal layer surviving a screenshot.
struct ArtPreviewView: View {
    @State private var gardenStore = GardenStore(uiTesting: true)

    private var samples: [(label: String, chao: Chao)] {
        [
            ("Egg", sample(stage: .egg, kind: .normal, alignment: .neutral, palette: .peach)),
            ("Child", sample(stage: .child, kind: .normal, alignment: .neutral, palette: .sky)),
            ("Hero Swim", sample(stage: .adult, kind: .swim, alignment: .hero, palette: .mint)),
            ("Dark Power", sample(stage: .adult, kind: .power, alignment: .dark, palette: .lilac)),
            ("Run", sample(stage: .adult, kind: .run, alignment: .neutral, palette: .sand)),
            ("Fly", sample(stage: .adult, kind: .fly, alignment: .neutral, palette: .slate))
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Ground")
                    .font(.headline)
                Image(uiImage: GardenArt.groundImage(size: CGSize(width: 402, height: 874)))
                    .resizable()
                    .scaledToFit()
                    .frame(height: 380)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                Text("Garden preview")
                    .font(.headline)
                GardenCanvasView(store: gardenStore)
                    .frame(height: 420)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityIdentifier("garden-preview")

                Text("Chao forms")
                    .font(.headline)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                    ForEach(samples, id: \.label) { sample in
                        VStack(spacing: 4) {
                            Image(uiImage: ChaoArt.image(for: sample.chao, size: CGSize(width: 96, height: 112)))
                                .resizable()
                                .scaledToFit()
                                .frame(height: 96)
                            Text(sample.label)
                                .font(.caption2)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                    }
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.965, green: 0.975, blue: 0.955))
        .accessibilityIdentifier("art-preview")
    }

    private func sample(
        stage: LifeStage,
        kind: EvolutionKind,
        alignment: ChaoAlignment,
        palette: ChaoPalette
    ) -> Chao {
        var chao = Chao(
            name: "Sample",
            stats: ChaoStats(swim: 40, fly: 40, run: 40, power: 40, stamina: 20),
            alignmentPoints: alignment == .hero ? 60 : (alignment == .dark ? -60 : 0),
            stage: stage,
            hunger: 0.9,
            happiness: 0.9,
            energy: 0.9,
            palette: palette
        )
        chao.evolution = Evolution(kind: kind, alignment: alignment, tier: stage == .adult ? 1 : 0)
        chao.hatchProgress = 0.8
        return chao
    }
}
#endif
