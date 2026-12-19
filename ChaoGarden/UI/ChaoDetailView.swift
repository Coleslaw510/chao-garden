import SwiftUI
import UIKit
import ChaoCore

/// Everything about one Chao: stats, needs, feeding and naming.
struct ChaoDetailView: View {
    let store: GardenStore
    let chaoID: UUID

    @Environment(\.dismiss) private var dismiss
    @State private var draftName = ""
    @State private var confirmRelease = false

    private var chao: Chao? { store.garden.chao(with: chaoID) }

    private var ownedAnimals: [AnimalKind] {
        AnimalKind.catalog.filter { (store.garden.animals[$0.id] ?? 0) > 0 }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let chao {
                    content(for: chao)
                } else {
                    ContentUnavailableView(
                        "This Chao is gone",
                        systemImage: "questionmark.circle",
                        description: Text("It may have been released.")
                    )
                }
            }
            .navigationTitle(chao?.name ?? "Chao")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("detail-done")
                }
            }
        }
        .presentationDetents([.large])
        .onAppear { draftName = chao?.name ?? "" }
    }

    // MARK: - Content

    private func content(for chao: Chao) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header(chao)

                if chao.isEgg {
                    eggSection(chao)
                } else {
                    statsSection(chao)
                    needsSection(chao)
                    actionsSection(chao)
                    itemsSection(chao)
                    traitsSection(chao)
                }

                renameSection(chao)
                releaseSection(chao)
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(Color(red: 0.965, green: 0.975, blue: 0.955))
    }

    private func header(_ chao: Chao) -> some View {
        HStack(alignment: .center, spacing: 14) {
            Image(uiImage: ChaoArt.image(for: chao, size: CGSize(width: 108, height: 126)))
                .resizable()
                .scaledToFit()
                .frame(width: 92, height: 108)

            VStack(alignment: .leading, spacing: 7) {
                Text(chao.evolution.displayName)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)

                HStack(spacing: 6) {
                    Badge(text: chao.alignment.displayName, color: Theme.alignmentColor(chao.alignment))
                    Badge(text: stageText(chao), color: Theme.inkSoft)
                }

                Text("\(Theme.moodEmoji(chao.mood))  \(chao.mood.displayName) · \(ageText(chao))")
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
            }

            Spacer(minLength: 0)
        }
    }

    private func statsSection(_ chao: Chao) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                SectionTitle(text: "Stats")
                Spacer()
                Text("Total \(chao.stats.total)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
            }

            VStack(spacing: 7) {
                ForEach(ChaoStat.allCases, id: \.rawValue) { stat in
                    HStack(spacing: 9) {
                        Text(stat.displayName)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 56, alignment: .leading)

                        Text("\(chao.stats[stat])")
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Theme.ink)
                            .frame(width: 24, alignment: .trailing)

                        Bar(
                            value: Double(chao.stats[stat]) / Double(ChaoStats.maxLevel),
                            color: Theme.statColor(stat)
                        )

                        Text(chao.stats.grade(for: stat).rawValue)
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.inkSoft)
                            .frame(width: 14)
                    }
                    .accessibilityIdentifier("stat-\(stat.rawValue)")
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
        }
    }

    private func needsSection(_ chao: Chao) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionTitle(text: "Needs")

            VStack(spacing: 9) {
                needRow(icon: "fork.knife", label: "Fullness", value: chao.hunger, color: Color(red: 0.93, green: 0.55, blue: 0.30))
                needRow(icon: "heart.fill", label: "Happiness", value: chao.happiness, color: Color(red: 0.93, green: 0.42, blue: 0.52))
                needRow(icon: "bolt.fill", label: "Energy", value: chao.energy, color: Color(red: 0.36, green: 0.66, blue: 0.92))
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
        }
    }

    private func needRow(icon: String, label: String, value: Double, color: Color) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 16)
            Text(label)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .frame(width: 74, alignment: .leading)
            Bar(value: value, color: color)
            Text("\(Int(value * 100))%")
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.inkSoft)
                .frame(width: 32, alignment: .trailing)
        }
    }

    private func actionsSection(_ chao: Chao) -> some View {
        HStack(spacing: 9) {
            actionButton(
                title: "Feed Fruit",
                detail: "\(store.garden.fruits) left",
                system: "leaf.fill",
                id: "detail-feed",
                enabled: store.garden.fruits > 0
            ) {
                store.feedFruit(to: chao.id)
            }

            actionButton(
                title: "Pet",
                detail: "Cheer up",
                system: "hand.raised.fill",
                id: "detail-pet",
                enabled: true
            ) {
                store.pet(chao.id)
            }
        }
    }

    private func actionButton(
        title: String,
        detail: String,
        system: String,
        id: String,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: system)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(enabled ? Theme.accent : Theme.inkSoft)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text(detail)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.inkSoft)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 13).fill(Color.white))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.55)
        .accessibilityIdentifier(id)
    }

    private func itemsSection(_ chao: Chao) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                SectionTitle(text: "Chaos Drives")
                Spacer()
                Button("Buy more") { store.buyDrive(.run) }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .accessibilityIdentifier("detail-buy-drive")
            }

            HStack(spacing: 8) {
                ForEach(DriveKind.allCases) { kind in
                    Button {
                        store.giveDrive(kind, to: chao.id)
                    } label: {
                        VStack(spacing: 4) {
                            Circle()
                                .fill(Theme.driveColor(kind))
                                .frame(width: 20, height: 20)
                                .overlay(Circle().strokeBorder(Color.black.opacity(0.08), lineWidth: 1))
                            Text("\(store.garden.drives[kind])")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Theme.ink)
                            Text(kind.colorName)
                                .font(.system(size: 8.5, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.inkSoft)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    }
                    .buttonStyle(.plain)
                    .disabled(store.garden.drives[kind] == 0)
                    .opacity(store.garden.drives[kind] == 0 ? 0.45 : 1)
                    .accessibilityIdentifier("drive-\(kind.rawValue)")
                }
            }

            if !ownedAnimals.isEmpty {
                SectionTitle(text: "Animals")
                    .padding(.top, 4)

                VStack(spacing: 7) {
                    ForEach(ownedAnimals) { animal in
                        Button {
                            store.giveAnimal(animal, to: chao.id)
                        } label: {
                            HStack(spacing: 9) {
                                Image(systemName: "pawprint.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Theme.inkSoft)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(animal.name)
                                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.ink)
                                    Text("+\(store.tuning.animalGainPrimary) \(animal.primary.displayName) · +\(store.tuning.animalGainSecondary) \(animal.secondary.displayName) · \(animal.trait.displayName)")
                                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                                        .foregroundStyle(Theme.inkSoft)
                                }
                                Spacer(minLength: 0)
                                Text("×\(store.garden.animals[animal.id] ?? 0)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.inkSoft)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("animal-\(animal.id)")
                    }
                }
            }
        }
    }

    private func traitsSection(_ chao: Chao) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            SectionTitle(text: "Traits")
            if chao.traits.isEmpty {
                Text("No animal traits yet. Feed an animal to pass one on.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
            } else {
                HStack(spacing: 6) {
                    ForEach(chao.traits, id: \.rawValue) { trait in
                        Badge(text: trait.displayName, color: Theme.inkSoft)
                    }
                }
            }
        }
    }

    private func eggSection(_ chao: Chao) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("This egg is still warm. It will hatch on its own — or you can help it along.")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.inkSoft)

            Bar(value: chao.hatchProgress, color: Theme.accent, height: 10)

            Button {
                store.hatch(chao.id)
            } label: {
                Label("Hatch now", systemImage: "sparkles")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 13).fill(Theme.accent))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("detail-hatch")
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
    }

    private func renameSection(_ chao: Chao) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: "Name")
            HStack(spacing: 8) {
                TextField("Chao name", text: $draftName)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.done)
                    .accessibilityIdentifier("name-field")

                Button("Rename") {
                    store.rename(chao.id, to: draftName)
                }
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10).fill(Theme.accent.opacity(0.15)))
                .foregroundStyle(Theme.accent)
                .accessibilityIdentifier("rename-button")
            }
        }
    }

    private func releaseSection(_ chao: Chao) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(role: .destructive) {
                confirmRelease = true
            } label: {
                Text("Release \(chao.name)")
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 0.75, green: 0.25, blue: 0.25))
            }
            .accessibilityIdentifier("release-button")
        }
        .confirmationDialog(
            "Release \(chao.name) into the wild?",
            isPresented: $confirmRelease,
            titleVisibility: .visible
        ) {
            Button("Release", role: .destructive) {
                store.release(chao.id)
                dismiss()
            }
            Button("Keep", role: .cancel) {}
        }
    }

    // MARK: - Text helpers

    private func stageText(_ chao: Chao) -> String {
        switch chao.stage {
        case .egg: return "Egg"
        case .child: return "Child"
        case .adult: return "Adult"
        }
    }

    private func ageText(_ chao: Chao) -> String {
        let days = Int(chao.age / 24)
        let hours = Int(chao.age.truncatingRemainder(dividingBy: 24))
        return days > 0 ? "\(days)d \(hours)h old" : "\(hours)h old"
    }
}
