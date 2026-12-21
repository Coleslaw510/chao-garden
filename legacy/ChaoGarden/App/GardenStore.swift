import Foundation
import Observation
import ChaoCore

/// Owns the live garden and turns player intent into `ChaoCore` calls.
///
/// Deliberately not `@MainActor`: the garden view drives `tick(dt:)` from a timer
/// loop, which already runs on the main thread. Everything here is called from
/// the main thread, but keeping the type un-annotated avoids actor hops on the
/// per-frame path.
@Observable
final class GardenStore {
    var garden: Garden
    var tuning: Tuning
    /// Chao whose detail sheet is open. `nil` closes the sheet.
    var selectedChaoID: UUID?
    var toast: String?
    var isFastForward = false

    @ObservationIgnored private var rng = SeededGenerator(seed: UInt64.random(in: 1...UInt64.max))
    @ObservationIgnored private var saveURL: URL?
    @ObservationIgnored private var lastSaveAt = Date()
    @ObservationIgnored private var toastExpiry = Date.distantPast

    /// Speed multiplier applied to simulation time when fast-forward is on.
    var speedMultiplier: Double { isFastForward ? 8 : 1 }

    var selectedChao: Chao? {
        guard let selectedChaoID else { return nil }
        return garden.chao(with: selectedChaoID)
    }

    var canAdopt: Bool { garden.rings >= tuning.eggCost && garden.chao.count < 8 }

    // MARK: - Lifecycle

    init(uiTesting: Bool = false) {
        tuning = .default
        if uiTesting {
            // Deterministic, already hatched, never writes to disk.
            garden = .fixture()
            saveURL = nil
        } else {
            saveURL = Self.defaultSaveURL
            if let saveURL, let loaded = try? SaveCodec.read(from: saveURL) {
                garden = loaded
            } else {
                garden = .newGame()
            }
        }
    }

    static var defaultSaveURL: URL? {
        guard let directory = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) else { return nil }
        return directory.appendingPathComponent("garden.json")
    }

    // MARK: - Simulation

    /// Called once per rendered frame.
    func tick(dt: Double) {
        guard dt > 0 else { return }

        let events = garden.tick(dt: dt * speedMultiplier, tuning: tuning, rng: &rng)
        if let latest = events.last {
            showToast(latest.text)
        }

        if toast != nil, Date() > toastExpiry {
            toast = nil
        }

        if Date().timeIntervalSince(lastSaveAt) > 12 {
            save()
        }
    }

    // MARK: - Persistence

    func save() {
        guard let saveURL else { return }
        do {
            try SaveCodec.write(garden, to: saveURL)
            lastSaveAt = Date()
        } catch {
            #if DEBUG
            print("Chao Garden save failed: \(error)")
            #endif
        }
    }

    func resetGarden() {
        garden = .newGame(tuning: tuning)
        selectedChaoID = nil
        save()
        showToast("A fresh garden. A new egg is waiting.")
    }

    // MARK: - Selection

    func select(_ id: UUID?) {
        selectedChaoID = id
    }

    // MARK: - Actions

    func feedFruit(to id: UUID) {
        perform(garden.feedFruit(to: id, tuning: tuning))
    }

    func giveDrive(_ kind: DriveKind, to id: UUID) {
        perform(garden.giveDrive(kind, to: id, tuning: tuning))
    }

    func giveAnimal(_ animal: AnimalKind, to id: UUID) {
        perform(garden.giveAnimal(animal, to: id, tuning: tuning))
    }

    func pet(_ id: UUID) {
        perform(garden.pet(id, tuning: tuning))
    }

    func hatch(_ id: UUID) {
        perform(garden.hatch(id))
    }

    func pickFruit() {
        perform(garden.pickFruit())
    }

    func buyDrive(_ kind: DriveKind) {
        perform(garden.buyDrive(kind))
    }

    func buyAnimal(_ animal: AnimalKind) {
        perform(garden.buyAnimal(animal))
    }

    func adoptEgg() {
        perform(garden.adoptEgg(tuning: tuning, rng: &rng))
    }

    func rename(_ id: UUID, to name: String) {
        perform(garden.rename(id, to: name))
    }

    func release(_ id: UUID) {
        perform(garden.release(id))
        if selectedChaoID == id { selectedChaoID = nil }
    }

    // MARK: - Toast

    private func perform(_ event: GardenEvent) {
        showToast(event.text)
    }

    private func showToast(_ text: String) {
        toast = text
        toastExpiry = Date().addingTimeInterval(2.6)
    }
}
