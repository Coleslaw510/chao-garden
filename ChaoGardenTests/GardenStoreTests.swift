import XCTest
import ChaoCore
@testable import ChaoGarden

final class GardenStoreTests: XCTestCase {
    func testUITestingStoreStartsHatchedAndInMemory() {
        let store = GardenStore(uiTesting: true)
        XCTAssertEqual(store.garden.chao.count, 1)
        XCTAssertFalse(store.garden.chao[0].isEgg)
        XCTAssertFalse(store.garden.isNight(tuning: store.tuning))
    }

    func testTickAdvancesGardenClock() {
        let store = GardenStore(uiTesting: true)
        let before = store.garden.time
        for _ in 0..<60 { store.tick(dt: 1.0 / 60.0) }
        XCTAssertGreaterThan(store.garden.time, before)
    }

    func testFastForwardRunsTheClockFaster() {
        let slow = GardenStore(uiTesting: true)
        let fast = GardenStore(uiTesting: true)
        fast.isFastForward = true
        let slowStart = slow.garden.time
        let fastStart = fast.garden.time

        for _ in 0..<30 {
            slow.tick(dt: 1.0 / 30.0)
            fast.tick(dt: 1.0 / 30.0)
        }

        let slowDelta = slow.garden.time - slowStart
        let fastDelta = fast.garden.time - fastStart
        XCTAssertGreaterThan(slowDelta, 0)
        XCTAssertGreaterThan(fastDelta, slowDelta * 4)
    }

    func testFeedFruitConsumesInventoryAndShowsToast() {
        let store = GardenStore(uiTesting: true)
        let chao = store.garden.chao[0]
        store.garden.fruits = 2

        store.feedFruit(to: chao.id)

        XCTAssertEqual(store.garden.fruits, 1)
        XCTAssertNotNil(store.toast)
        XCTAssertEqual(store.garden.chao[0].hunger, min(1, chao.hunger + store.tuning.fruitHunger), accuracy: 0.0001)
    }

    func testSelectionRoundTrip() {
        let store = GardenStore(uiTesting: true)
        let id = store.garden.chao[0].id
        store.select(id)
        XCTAssertEqual(store.selectedChao?.id, id)
        store.select(nil)
        XCTAssertNil(store.selectedChao)
    }

    func testSelectionSurvivesRelease() {
        let store = GardenStore(uiTesting: true)
        let id = store.garden.chao[0].id
        store.select(id)
        store.release(id)
        XCTAssertNil(store.selectedChaoID)
        XCTAssertTrue(store.garden.chao.isEmpty)
    }

    func testAdoptEggCostsRings() {
        let store = GardenStore(uiTesting: true)
        let rings = store.garden.rings
        store.adoptEgg()
        XCTAssertEqual(store.garden.rings, rings - store.tuning.eggCost)
        XCTAssertEqual(store.garden.chao.count, 2)
    }

    func testCanAdoptReflectsRings() {
        let store = GardenStore(uiTesting: true)
        store.garden.rings = 0
        XCTAssertFalse(store.canAdopt)
        store.garden.rings = store.tuning.eggCost
        XCTAssertTrue(store.canAdopt)
    }

    func testBuyDriveChargesAndAddsInventory() {
        let store = GardenStore(uiTesting: true)
        let before = store.garden.drives[.power]
        store.buyDrive(.power)
        XCTAssertEqual(store.garden.drives[.power], before + 1)
    }
}
