import SwiftUI
import ChaoCore

struct SettingsView: View {
    let store: GardenStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Time") {
                    Toggle(
                        "Fast forward",
                        isOn: Binding(
                            get: { store.isFastForward },
                            set: { store.isFastForward = $0 }
                        )
                    )
                    .accessibilityIdentifier("settings-fast-forward")

                    LabeledContent("Garden clock", value: store.garden.clockString(tuning: store.tuning))
                    LabeledContent("Day", value: "\(store.garden.dayNumber)")
                    LabeledContent("Chao", value: "\(store.garden.hatchedCount) hatched · \(store.garden.eggCount) eggs")
                }

                Section("Garden") {
                    Button("Save now") { store.save() }
                        .accessibilityIdentifier("settings-save")
                    Button("Reset garden", role: .destructive) { confirmReset = true }
                        .accessibilityIdentifier("settings-reset")
                }

                Section("About") {
                    Text("Chao Garden is an unofficial fan project built with SwiftUI and SpriteKit. It ships no SEGA assets: every Chao and every plant here is drawn in code.")
                        .font(.footnote)
                        .foregroundStyle(Theme.inkSoft)
                    LabeledContent("Version", value: "0.1 (1)")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("settings-done")
                }
            }
            .confirmationDialog(
                "Reset the garden?",
                isPresented: $confirmReset,
                titleVisibility: .visible
            ) {
                Button("Reset everything", role: .destructive) {
                    store.resetGarden()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Every Chao, ring and fruit will be gone.")
            }
        }
    }
}
