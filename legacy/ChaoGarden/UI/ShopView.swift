import SwiftUI
import UIKit
import ChaoCore

/// The garden shop: Chaos Drives and small animals, priced in rings.
struct ShopView: View {
    let store: GardenStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Chip(
                            icon: "circle.hexagongrid.fill",
                            text: "\(store.garden.rings) rings",
                            tint: Theme.ringGold
                        )
                        .accessibilityIdentifier("shop-rings")
                        Spacer()
                    }

                    drivesSection
                    animalsSection
                }
                .padding(16)
            }
            .background(Color(red: 0.965, green: 0.975, blue: 0.955))
            .navigationTitle("Garden Shop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("shop-done")
                }
            }
        }
    }

    private var drivesSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionTitle(text: "Chaos Drives")
            Text("Yellow raises Swim, purple raises Fly, green raises Run, red raises Power.")
                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.inkSoft)

            ForEach(DriveKind.allCases) { kind in
                ShopRow(
                    title: kind.displayName,
                    subtitle: "Raises \(kind.stat.displayName)",
                    cost: kind.ringCost,
                    swatch: Theme.driveColor(kind),
                    owned: store.garden.drives[kind],
                    affordable: store.garden.rings >= kind.ringCost,
                    identifier: "buy-\(kind.rawValue)"
                ) {
                    store.buyDrive(kind)
                }
            }
        }
    }

    private var animalsSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionTitle(text: "Small Animals")
            Text("Animals raise two stats and pass on a body trait. Some nudge alignment.")
                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.inkSoft)

            ForEach(AnimalKind.catalog) { animal in
                ShopRow(
                    title: animal.name,
                    subtitle: subtitle(for: animal),
                    cost: animal.ringCost,
                    swatch: Theme.alignmentColor(forShift: animal.alignmentShift),
                    owned: store.garden.animals[animal.id] ?? 0,
                    affordable: store.garden.rings >= animal.ringCost,
                    identifier: "buy-animal-\(animal.id)"
                ) {
                    store.buyAnimal(animal)
                }
            }
        }
    }

    private func subtitle(for animal: AnimalKind) -> String {
        let primary = "\(animal.primary.displayName) +\(store.tuning.animalGainPrimary)"
        let secondary = "\(animal.secondary.displayName) +\(store.tuning.animalGainSecondary)"
        return "\(primary) · \(secondary) · \(animal.trait.displayName)"
    }
}

/// One purchasable line item.
private struct ShopRow: View {
    let title: String
    let subtitle: String
    let cost: Int
    let swatch: Color
    let owned: Int
    let affordable: Bool
    let identifier: String
    let action: () -> Void

    var body: some View {
        HStack(spacing: 11) {
            Circle()
                .fill(swatch)
                .frame(width: 22, height: 22)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.08), lineWidth: 1))

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13.5, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
            }

            Spacer(minLength: 0)

            if owned > 0 {
                Text("×\(owned)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
            }

            Button(action: action) {
                HStack(spacing: 4) {
                    Image(systemName: "circle.hexagongrid.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("\(cost)")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                }
                .foregroundStyle(affordable ? Theme.ink : Theme.inkSoft)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Capsule().fill(Theme.ringGold.opacity(affordable ? 0.28 : 0.12)))
            }
            .buttonStyle(.plain)
            .disabled(!affordable)
            .accessibilityIdentifier(identifier)
        }
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 13).fill(Color.white))
    }
}
