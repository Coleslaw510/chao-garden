import SwiftUI
import SpriteKit
import ChaoCore

struct RootView: View {
    @State private var store: GardenStore
    @State private var scene = GardenScene()
    @State private var showShop = false
    @State private var showRoster = false
    @State private var showSettings = false
    @Environment(\.scenePhase) private var scenePhase

    init(store: GardenStore? = nil) {
        // UI tests launch with -uitest: deterministic fixture, nothing written to disk.
        let resolved = store ?? GardenStore(
            uiTesting: ProcessInfo.processInfo.arguments.contains("-uitest")
        )
        _store = State(initialValue: resolved)
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene, options: [.ignoresSiblingOrder])
                .ignoresSafeArea()
                .accessibilityIdentifier("garden-scene")

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                bottomBar
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)
            .padding(.bottom, 8)

            if let toast = store.toast {
                VStack {
                    ToastView(text: toast)
                        .padding(.top, 62)
                    Spacer()
                }
                .allowsHitTesting(false)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeOut(duration: 0.18), value: store.toast)
        .onAppear { scene.store = store }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { store.save() }
        }
        .sheet(isPresented: detailBinding) {
            if let id = store.selectedChaoID {
                ChaoDetailView(store: store, chaoID: id)
            }
        }
        .sheet(isPresented: $showShop) {
            ShopView(store: store)
        }
        .sheet(isPresented: $showRoster) {
            RosterView(store: store)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(store: store)
        }
    }

    // MARK: - HUD

    private var topBar: some View {
        HStack(spacing: 7) {
            Chip(icon: "circle.hexagongrid.fill", text: "\(store.garden.rings)", tint: Theme.ringGold)
                .accessibilityIdentifier("rings-label")
            Chip(icon: "leaf.fill", text: "\(store.garden.fruits)", tint: Theme.accent)
                .accessibilityIdentifier("fruit-label")
            Chip(
                icon: store.garden.isNight(tuning: store.tuning) ? "moon.stars.fill" : "sun.max.fill",
                text: store.garden.clockString(tuning: store.tuning),
                tint: .white
            )
            .accessibilityIdentifier("clock-label")

            Spacer(minLength: 4)

            iconButton("forward.fill", active: store.isFastForward, id: "fast-forward") {
                store.isFastForward.toggle()
            }
            iconButton("bag.fill", id: "open-shop") { showShop = true }
            iconButton("gearshape.fill", id: "open-settings") { showSettings = true }
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 7) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(store.garden.chao) { chao in
                        Button {
                            store.select(chao.id)
                        } label: {
                            ChaoChip(chao: chao, isSelected: store.selectedChaoID == chao.id)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("chao-chip-\(chao.name)")
                    }

                    Button {
                        store.adoptEgg()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("Egg \(store.tuning.eggCost)")
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(store.canAdopt ? Theme.ink : Theme.inkSoft)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Color.white.opacity(0.7)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("adopt-egg")
                }
                .padding(.vertical, 2)
            }

            iconButton("tree.fill", id: "pick-fruit") { store.pickFruit() }
            iconButton("list.bullet", id: "open-roster") { showRoster = true }
        }
    }

    private func iconButton(
        _ systemName: String,
        active: Bool = false,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(active ? Color.white : Theme.ink)
                .frame(width: 33, height: 33)
                .background(Circle().fill(active ? Theme.accent : Color.white.opacity(0.85)))
                .overlay(Circle().strokeBorder(Color.black.opacity(0.05), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private var detailBinding: Binding<Bool> {
        Binding(
            get: { store.selectedChaoID != nil },
            set: { presented in
                if !presented { store.selectedChaoID = nil }
            }
        )
    }
}

#Preview {
    RootView(store: GardenStore(uiTesting: true))
}
