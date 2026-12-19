import SwiftUI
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
                        Chip(icon: "circle.hexagongrid.fill", text: "\(store.garden.rings) rings", tint: Theme.ringGold)
                            .accessibilityIdentifier("shop-rings")
                        Spacer()
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        SectionTitle(text: "Chaos Drives")
                        Text("Yellow raises Swim, purple raises Fly, green raises Run, red raises Power.")
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.inkSoft)

                        ForEach(DriveKind.allCases) { kind in
                            row(
                                title: kind.displayName,
                                subtitle: "+\(store.tuning.driveGain) \(kind.stat.displayName)",
                                cost: kind.ringCost,
                                swatch: Theme.driveColor(kind),
                                owned: store.garden.drives[kind],
                                id: "buy-\(kind.rawValue)"
                            ) {
                                store.buyDrive(kind)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        SectionTitle(text: "Small Animals")
                        Text("Animals raise two stats and pass on a body trait. Some nudge alignment.")
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.inkSoft)

                        ForEach(AnimalKind.catalog) { animal in
                            row(
                                title: animal.name,
                                subtitle: "\(animal.primary.displayName) +\(store.tuning.animalGainPrimary) · \(animal.secondary.displayName) +\(store.tuning.animalGainSecondary) · \(animal.trait.displayName)",
                                cost: animal.ringCost,
                                swatch: Theme.alignmentColor(animal.alignmentShift > 0 ? .hero : animal.alignmentShift < 0 ? .dark : .neutral),
                                owned: store.garden.animals[animal.id] ?? 0,
                                id: "buy-animal-\(animal.id)"
                            ) {
                                store.buyAnimal(animal)
                            }
                        }
                    }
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

    private func row(
        title: String,
        subtitle: String,
        cost: Int,
        swatch: Color,
        owned: Int,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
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
                .foregroundStyle(store.garden.rings >= cost ? Theme.ink : Theme.inkSoft)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Capsule().fill(Theme.ringGold.opacity(store.garden.rings >= cost ? 0.28 : 0.12)))
            }
            .buttonStyle(.plain)
            .disabled(store.garden.rings < cost)
            .accessibilityIdentifier(id)
        }
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 13).fill(Color.white))
    }
}
