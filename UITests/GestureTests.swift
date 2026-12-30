import XCTest

/// Real touches on the main screen: the swipe up opens the settings and disturbs nothing else.
final class GestureTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
    }

    private func start(_ arguments: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["-demo", "-still"] + arguments
        app.launch()
        XCTAssertTrue(app.buttons["Играть"].waitForExistence(timeout: 90), "the song is not loaded")
        sleep(4)
    }

    private var settingsOpen: Bool { app.navigationBars["Настройки"].waitForExistence(timeout: 4) }

    private func swipe(_ from: XCUICoordinate, dx: CGFloat = 0, dy: CGFloat = 0) {
        from.press(forDuration: 0.02, thenDragTo: from.withOffset(CGVector(dx: dx, dy: dy)), withVelocity: .fast, thenHoldForDuration: 0)
    }

    private func middle(_ e: XCUIElement) -> XCUICoordinate { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)) }

    private func close() {
        swipe(middle(app.navigationBars["Настройки"]), dy: 500)
        XCTAssertTrue(app.navigationBars["Настройки"].waitForNonExistence(timeout: 5), "the swipe down did not close the settings")
        sleep(1)
    }

    private var cover: XCUIElement { app.descendants(matching: .any)["Обложка. Смахивание переключает песню"].firstMatch }

    func testSwipeUpOpensSettings() {
        start()
        // the visualisation is between the title and the wave
        let wave = app.descendants(matching: .any)["Позиция в треке"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
        let places: [(String, XCUICoordinate)] = [
            ("cover", middle(cover)), ("title", middle(app.staticTexts["Обійми"].firstMatch)),
            ("visualisation", wave.withOffset(CGVector(dx: 0, dy: -35))),
            ("play", middle(app.buttons["Играть"])), ("next", middle(app.buttons["Следующий"])),
            ("songs", middle(app.buttons["Песни"])), ("volume", middle(app.buttons["Громкость"])),
        ]
        for (name, place) in places {
            swipe(place, dy: -160)
            XCTAssertTrue(settingsOpen, name)
            if app.navigationBars["Настройки"].exists { close() }
            XCTAssertTrue(app.buttons["Играть"].exists, "\(name): the button was pressed by the swipe")
            XCTAssertTrue(app.staticTexts["Обійми"].exists, "\(name): the song changed")
        }
    }

    func testButtonsAndSwipesStillWork() {
        start()
        XCTAssertTrue(app.buttons["Текст песни"].isEnabled, "lyrics of a song")
        app.buttons["Следующий"].tap()
        XCTAssertTrue(app.staticTexts["Бас і біт"].waitForExistence(timeout: 5), "next")
        swipe(middle(cover), dx: -200)
        XCTAssertTrue(app.staticTexts["ITALODISCO"].waitForExistence(timeout: 5), "cover to the left")
        XCTAssertFalse(app.navigationBars["Настройки"].exists, "the sideways swipe opened the settings")
        app.buttons["Громкость"].tap()
        XCTAssertTrue(app.buttons["Скрыть громкость"].waitForExistence(timeout: 4), "volume")
        app.buttons["Скрыть громкость"].tap()
        sleep(1)
        app.buttons["Песни"].tap()
        XCTAssertTrue(app.buttons["Закрыть"].waitForExistence(timeout: 5), "songs")
        XCTAssertFalse(app.navigationBars["Настройки"].exists, "songs opened the settings")
    }

    func testButtonOpensShortcuts() {
        // the open settings hide the player's buttons, so start() cannot be used
        app = XCUIApplication()
        app.launchArguments = ["-demo", "-still", "-panel", "fx", "-page", "playback"]
        app.launch()
        let button = app.buttons["Открыть «Команды»"]
        XCTAssertTrue(button.waitForExistence(timeout: 90), "no button in the settings")
        sleep(4)
        for _ in 0..<4 where !(button.exists && button.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(button.isHittable, "the button is not on the page")
        button.tap()
        let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        XCTAssertTrue(shortcuts.wait(for: .runningForeground, timeout: 20), "Shortcuts did not open")
        shortcuts.terminate()
    }

    func testDoubleTapLikes() {
        start()
        XCTAssertTrue(app.buttons["Добавить в избранное"].exists, "the song is not a favourite at the start")
        cover.doubleTap()
        XCTAssertTrue(app.buttons["Убрать из избранного"].waitForExistence(timeout: 4), "double tap did not like the song")
        XCTAssertFalse(app.navigationBars["Настройки"].exists, "double tap opened the settings")
        XCTAssertTrue(app.staticTexts["Обійми"].exists, "double tap changed the song")
        sleep(2)
        cover.doubleTap()
        XCTAssertTrue(app.buttons["Добавить в избранное"].waitForExistence(timeout: 4), "second double tap did not take the like back")
    }

    /// The radio plays, but neither its title nor the Shazam button is redrawn with the sound, so the open menu stays still.
    func testShazamMenuStaysStill() {
        app = XCUIApplication()
        app.launchArguments = ["-demo", "-radio", "-renders"]
        app.launch()
        let renders = app.staticTexts["renders"]
        XCTAssertTrue(renders.waitForExistence(timeout: 90), "the radio title")
        sleep(6)
        func counts() -> [Int] { renders.label.split(separator: " ").compactMap { Int($0) } }
        let a = counts()
        let shazam = app.buttons["Распознать песню"].firstMatch
        XCTAssertTrue(shazam.waitForExistence(timeout: 5), "the Shazam button")
        shazam.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Что только что играло?"].waitForExistence(timeout: 5), "the long press opens the menu")
        sleep(5)
        XCTAssertTrue(app.buttons["Что только что играло?"].exists, "the menu is still open")
        // close the menu: the title behind it may be hidden from the test while it is open
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
        sleep(1)
        let b = counts()
        XCTAssertEqual(a.count, 2, renders.label)
        XCTAssertEqual(b.count, 2, renders.label)
        guard a.count == 2, b.count == 2 else { return }
        // the store reaches the screen in whole seconds: a steady radio hardly redraws its title
        XCTAssertLessThanOrEqual(b[0] - a[0], 6, "the radio title was redrawn with the sound: \(a) → \(b)")
        // opening and closing the menu may draw it a few times, the radio playing must not
        XCTAssertLessThanOrEqual(b[1] - a[1], 4, "the Shazam button was redrawn with the radio: \(a) → \(b)")
    }

    func testStationFromSearchKeepsWholeList() {
        start(["-radio"])
        app.buttons["Радио"].firstMatch.tap()
        let field = app.textFields["Поиск станции…"]
        XCTAssertTrue(field.waitForExistence(timeout: 8), "the list of stations")
        field.tap()
        field.typeText("Jazz")
        let row = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Jazz Lounge'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "found")
        row.tap()
        sleep(1)
        app.buttons["Закрыть"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Jazz Lounge"].firstMatch.waitForExistence(timeout: 5), "the station is on")
        let place = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]+ из [0-9]+'")).firstMatch
        app.buttons["Текст песни"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Включить"].waitForExistence(timeout: 5), "the radio offers to look for lyrics")
        app.buttons["Закрыть текст"].firstMatch.tap()
        XCTAssertTrue(place.exists && place.label != "1 из 1", place.exists ? place.label : "no place")
    }

    func testLyricsScroll() {
        start(["-lyrics"])
        swipe(app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)), dy: -200)
        XCTAssertFalse(settingsOpen, "the swipe on the lyrics opened the settings")
    }
}
