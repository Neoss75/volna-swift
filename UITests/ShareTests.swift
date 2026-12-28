import XCTest

/// The real «Files» app offers Volna for a song. Run only when asked for: SHARE=1 in scripts/simulator.sh.
final class ShareTests: XCTestCase {
    private func snap(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/volna-share-\(name).png"))
    }

    func testFilesOffersVolna() {
        continueAfterFailure = false
        let files = XCUIApplication(bundleIdentifier: "com.apple.DocumentsApp")
        files.launch()
        sleep(5)
        // put there by scripts/simulator.sh, which then looks for it in the list of the player
        let song = files.cells.containing(NSPredicate(format: "label CONTAINS 'From Files'")).firstMatch
        for name in ["Continue", "Browse", "On My iPhone", "Волна", "Volna"] where !song.exists {
            let e = files.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", name, name + ",")).allElementsBoundByIndex.last { $0.isHittable }
            e?.tap()
            sleep(2)
        }
        snap("1-files")
        guard song.waitForExistence(timeout: 5) else {
            print(files.debugDescription)
            return XCTFail("no song in Files")
        }
        song.press(forDuration: 1.5)
        sleep(2)
        let share = files.buttons["Share"].firstMatch
        XCTAssertTrue(share.waitForExistence(timeout: 5), "no Share in the menu")
        share.tap()
        sleep(5)
        snap("2-sheet")
        let volna = files.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Волна' OR label CONTAINS 'Volna'")).allElementsBoundByIndex.last { $0.isHittable && $0.frame.minY > 250 }
        print(files.debugDescription)
        guard let volna else { return XCTFail("Volna is not in the sheet") }
        volna.tap()
        sleep(4)
        snap("3-after")
        let player = XCUIApplication(bundleIdentifier: "com.neoss75.volna.swift")
        XCTAssertEqual(player.state, .runningForeground, "Volna did not open")
        // started by the share itself: the first start in the simulator is slow
        XCTAssertTrue(player.buttons.firstMatch.waitForExistence(timeout: 90), "Volna shows nothing")
        sleep(5)
        snap("4-player")
    }
}
