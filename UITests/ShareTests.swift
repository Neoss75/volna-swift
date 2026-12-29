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

    /// Two videos are there: each test takes its own, so that both leave a song.
    private func video(_ app: XCUIApplication, _ length: String) -> XCUIElement {
        let all = app.images.matching(NSPredicate(format: "label CONTAINS[c] 'video'"))
        _ = all.firstMatch.waitForExistence(timeout: 20)
        print("videos:", all.allElementsBoundByIndex.map(\.label))
        let mine = all.matching(NSPredicate(format: "label CONTAINS[c] %@", length)).firstMatch
        return mine.exists ? mine : length.hasPrefix("8") ? all.firstMatch : all.element(boundBy: max(0, all.count - 1))
    }

    /// The button of the song list: a video of Photos gives its sound.
    func testSoundOfPickedVideo() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-still", "-panel", "list"]
        app.launch()
        let button = app.buttons["Звук из видео"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 90), "no button")
        sleep(3)
        button.tap()
        sleep(8)
        snap("5-picker")
        let video = self.video(app, "8 sec")
        if !video.waitForExistence(timeout: 20) { print(app.debugDescription) }
        XCTAssertTrue(video.exists, "no video in the picker")
        video.tap()
        sleep(2)
        let add = app.buttons.matching(NSPredicate(format: "label IN {'Add', 'Done'}")).firstMatch
        if !add.waitForExistence(timeout: 10) { print(app.debugDescription) }
        add.tap()
        XCTAssertTrue(app.staticTexts["Звук из видео добавлен"].waitForExistence(timeout: 30), "the sound was not added")
        snap("6-added")
    }

    /// The real Photos app offers Volna for a video.
    func testPhotosOffersVolna() {
        continueAfterFailure = false
        let photos = XCUIApplication(bundleIdentifier: "com.apple.mobileslideshow")
        photos.launch()
        sleep(6)
        for name in ["Continue", "Not Now", "Don’t Allow", "Library"] where photos.buttons[name].firstMatch.exists {
            photos.buttons[name].firstMatch.tap()
            sleep(2)
        }
        snap("7-photos")
        let video = self.video(photos, "12 sec")
        if !video.waitForExistence(timeout: 20) { print(photos.debugDescription) }
        XCTAssertTrue(video.exists, "no video in Photos")
        video.tap()
        sleep(3)
        let share = photos.buttons["Share"].firstMatch
        if !share.waitForExistence(timeout: 10) { print(photos.debugDescription) }
        share.tap()
        sleep(6)
        snap("8-photos-sheet")
        print(photos.debugDescription)
        let volna = photos.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Волна' OR label CONTAINS 'Volna'")).allElementsBoundByIndex.last { $0.isHittable }
        guard let volna else { return XCTFail("Volna is not in the sheet of Photos") }
        volna.tap()
        let player = XCUIApplication(bundleIdentifier: "com.neoss75.volna.swift")
        XCTAssertTrue(player.wait(for: .runningForeground, timeout: 60), "Volna did not open")
        sleep(12)
        snap("9-photos-after")
    }
}
