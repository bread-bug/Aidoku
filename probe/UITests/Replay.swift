import XCTest

final class Replay: XCTestCase {
    let app = XCUIApplication(bundleIdentifier: ProcessInfo.processInfo.environment["APP_ID"] ?? "app.aidoku.Aidoku")
    func at(_ y: Double) -> XCUICoordinate { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y)) }

    func run(_ name: String, mode: String, start: Int, drags: Int, fling: Bool = false, swipeHome: Bool = true, away: UInt32 = 3, sideways: Bool = false, slow: Int = 900, settle: UInt32 = 2) {
        app.launchArguments = ["-probe", "-probeName", name, "-probeStart", "\(start)", "-Reader.readingMode", mode, "-Reader.verticalInfiniteScroll", "YES", "-probeSlow", "\(slow)"]
        app.launch()
        sleep(6)
        for _ in 0..<drags {
            if sideways { app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))) }
            else { at(0.7).press(forDuration: 0.05, thenDragTo: at(0.35), withVelocity: .default, thenHoldForDuration: 0.2) }
            usleep(400_000)
        }
        if fling { at(0.8).press(forDuration: 0.01, thenDragTo: at(0.3), withVelocity: 4000, thenHoldForDuration: 0) } else { sleep(settle) }
        if swipeHome { at(0.999).press(forDuration: 0.01, thenDragTo: at(0.35), withVelocity: 3000, thenHoldForDuration: 0) } else { XCUIDevice.shared.press(.home) }
        sleep(away)
        app.activate()
        sleep(1)
        let shot = XCTAttachment(screenshot: app.screenshot()); shot.name = name; shot.lifetime = .keepAlways; add(shot)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(1)
        let close = app.navigationBars.buttons.firstMatch
        if close.exists && close.isHittable { close.tap() } else { print("REPLAY no close button: \(name)") }
        sleep(7)
    }

    func testWebtoon() { for k in [2, 3, 4, 5] { run("webtoon slow drags\(k)", mode: "webtoon", start: 14, drags: k, away: 6) } }
    func testWebtoonSoon() { for k in [2, 3, 4] { run("webtoon slow soon\(k)", mode: "webtoon", start: 14, drags: k, away: 6, settle: 0) } }
    func testWebtoonLong() { for k in [3, 5] { run("webtoon slow long\(k)", mode: "webtoon", start: 14, drags: k, away: 40) } }
    func testWebtoonFling() { for s in [12, 14] { run("webtoon slow fling\(s)", mode: "webtoon", start: s, drags: 0, fling: true, away: 6) } }
    func testPaged() { for k in [1, 2, 3, 4] { run("rtl slow turns\(k)", mode: "rtl", start: 13, drags: k, away: 6, sideways: true, settle: 0) } }
}
