import XCTest

/// The real «Files» app offers Volna for a song. Run only when asked for: SHARE=1 in scripts/simulator.sh.
final class ShareTests: XCTestCase {
    private func snap(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/volna-share-\(name).png"))
    }

    func testFilesOffersVolna() { share("From Files", "") }

    /// A video as a file: only its sound goes to the player.
    func testFilesOffersVolnaForVideo() { share("Shared Clip", "v") }

    private func share(_ file: String, _ tag: String) {
        continueAfterFailure = false
        let files = XCUIApplication(bundleIdentifier: "com.apple.DocumentsApp")
        files.launch()
        sleep(5)
        // put there by scripts/simulator.sh, which then looks for it in the list of the player
        let song = files.cells.containing(NSPredicate(format: "label BEGINSWITH %@", file)).firstMatch
        for name in ["Continue", "Browse", "On My iPhone", "Волна", "Volna"] where !song.exists {
            let e = files.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", name, name + ",")).allElementsBoundByIndex.last { $0.isHittable }
            e?.tap()
            sleep(2)
        }
        snap(tag + "1-files")
        guard song.waitForExistence(timeout: 5) else {
            print(files.debugDescription)
            return XCTFail("no song in Files")
        }
        song.press(forDuration: 1.5)
        sleep(2)
        let share = files.buttons["Share"].firstMatch
        XCTAssertTrue(share.waitForExistence(timeout: 5), "no Share in the menu")
        // a tap while the menu is still moving gets lost
        for _ in 1...3 where share.exists {
            if share.isHittable { share.tap() }
            sleep(5)
        }
        snap(tag + "2-sheet")
        let volna = files.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Волна' OR label CONTAINS 'Volna'")).allElementsBoundByIndex.last { $0.isHittable && $0.frame.minY > 250 }
        print(files.debugDescription)
        guard let volna else { return XCTFail("Volna is not in the sheet") }
        volna.tap()
        sleep(4)
        snap(tag + "3-after")
        let player = XCUIApplication(bundleIdentifier: "com.neoss75.volna.swift")
        XCTAssertEqual(player.state, .runningForeground, "Volna did not open")
        // started by the share itself: the first start in the simulator is slow
        XCTAssertTrue(player.buttons.firstMatch.waitForExistence(timeout: 90), "Volna shows nothing")
        sleep(5)
        snap(tag + "4-player")
    }

    /// The button of the song list: a video of Photos gives its sound.
    func testSoundOfPickedVideo() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-still", "-panel", "list"]
        app.launch()
        let plus = app.buttons["Добавить песни"].firstMatch
        XCTAssertTrue(plus.waitForExistence(timeout: 90), "no button")
        sleep(3)
        plus.tap()
        let item = app.buttons["Звук из видео"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 10), "no line in the menu")
        sleep(1)
        snap("5-menu")
        item.tap()
        sleep(8)
        snap("5-picker")
        let video = app.images.matching(NSPredicate(format: "label CONTAINS[c] 'video'")).firstMatch
        if !video.waitForExistence(timeout: 20) { print(app.debugDescription) }
        XCTAssertTrue(video.exists, "no video in the picker")
        // the picker belongs to another process: its pictures are never «hittable»
        video.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(2)
        snap("5-picked")
        let add = app.buttons.matching(NSPredicate(format: "label IN {'Add', 'Done'}")).firstMatch
        if !add.waitForExistence(timeout: 10) { print(app.debugDescription) }
        add.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["Звук из видео добавлен"].waitForExistence(timeout: 30), "the sound was not added")
        snap("6-added")
    }
}
