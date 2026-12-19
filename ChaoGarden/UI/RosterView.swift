import SwiftUI
import UIKit
import ChaoCore

/// The whole garden at a glance, sorted by stat total.
struct RosterView: View {
    let store: GardenStore
    @Environment(\.dismiss) private var dismiss

    private var sortedChao: [Chao] {
        store.garden.chao.sorted { lhs, rhs in
            if lhs.isEgg != rhs.isEgg { return !lhs.isEgg }
            return lhs.stats.total > rhs.stats.total
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(sortedChao) { chao in
                        Button {
                            store.select(chao.id)
                            dismiss()
                        } label: {
                            card(chao)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("roster-\(chao.name)")
                    }

                    if sortedChao.isEmpty {
                        Text("No Chao yet. Buy an egg to start again.")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.inkSoft)
                            .padding(.top, 30)
                    }
                }
                .padding(16)
            }
            .background(Color(red: 0.965, green: 0.975, blue: 0.955))
            .navigationTitle("Roster")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("roster-done")
                }
            }
        }
    }

    private func card(_ chao: Chao) -> some View {
        HStack(spacing: 12) {
            Image(uiImage: ChaoArt.image(for: chao, size: CGSize(width: 84, height: 98)))
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 74)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(chao.name)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Badge(
                        text: chao.isEgg ? "Egg" : chao.evolution.displayName,
                        color: Theme.alignmentColor(chao.alignment)
                    )
                }

                if !chao.isEgg {
                    HStack(spacing: 10) {
                        ForEach(ChaoStat.allCases, id: \.rawValue) { stat in
                            VStack(spacing: 1) {
                                Text("\(chao.stats[stat])")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.ink)
                                Capsule()
                                    .fill(Theme.statColor(stat))
                                    .frame(width: 18, height: 3)
                            }
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(chao.stats.total)")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("total")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
    }
}
