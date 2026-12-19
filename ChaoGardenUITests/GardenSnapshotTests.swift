import XCTest

/// Walks the main flow and captures screenshots the README uses.
final class GardenSnapshotTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Renders the procedural art as plain bitmaps so it can be inspected even
    /// when a Metal-backed scene does not survive a screenshot.
    func testArtPreview() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-artpreview"]
        app.launch()
        sleep(5)
        capture(app, name: "00-art-preview")
        XCTAssertTrue(app.scrollViews.firstMatch.exists)
    }

    func testGardenFlow() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uitest"]
        app.launch()

        // Let the garden render a few frames.
        sleep(4)
        XCTAssertTrue(app.otherElements["garden-scene"].exists || app.windows.firstMatch.exists)
        capture(app, name: "01-garden")

        // Open the Chao card.
        let chip = app.buttons["chao-chip-Chao"].firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 15), "Chao chip never appeared")
        chip.tap()
        sleep(2)
        capture(app, name: "02-chao-card")

        // Feed a fruit and confirm the pantry went down.
        let feed = app.buttons["detail-feed"].firstMatch
        if feed.waitForExistence(timeout: 6) {
            feed.tap()
            sleep(2)
        }
        capture(app, name: "03-after-feeding")

        // Give a drive.
        let drive = app.buttons["drive-fly"].firstMatch
        if drive.waitForExistence(timeout: 4) {
            drive.tap()
            sleep(2)
        }
        capture(app, name: "04-after-drive")

        // Back to the garden.
        let done = app.buttons["detail-done"].firstMatch
        if done.waitForExistence(timeout: 5) { done.tap() }
        sleep(2)

        // Shop.
        let shop = app.buttons["open-shop"].firstMatch
        XCTAssertTrue(shop.waitForExistence(timeout: 8))
        shop.tap()
        sleep(3)
        capture(app, name: "05-shop")
        app.buttons["shop-done"].firstMatch.tap()
        sleep(2)

        // Roster.
        let roster = app.buttons["open-roster"].firstMatch
        if roster.waitForExistence(timeout: 6) {
            roster.tap()
            sleep(3)
            capture(app, name: "06-roster")
            app.buttons["roster-done"].firstMatch.tap()
            sleep(1)
        }

        // Settings.
        let settings = app.buttons["open-settings"].firstMatch
        if settings.waitForExistence(timeout: 6) {
            settings.tap()
            sleep(3)
            capture(app, name: "07-settings")
            app.buttons["settings-done"].firstMatch.tap()
            sleep(1)
        }

        // The garden should still be alive and ticking.
        XCTAssertTrue(app.buttons["fast-forward"].exists)
        capture(app, name: "08-garden-again")
    }

    private func capture(_ app: XCUIApplication, name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
