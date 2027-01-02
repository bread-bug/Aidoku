import XCTest

final class Replay: XCTestCase {
    let app = XCUIApplication(bundleIdentifier: ProcessInfo.processInfo.environment["APP_ID"] ?? "app.aidoku.Aidoku")
    func at(_ y: Double) -> XCUICoordinate { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y)) }

    func run(_ name: String, mode: String, start: Int, drags: Int, fling: Bool = false, swipeHome: Bool = true, away: UInt32 = 3, sideways: Bool = false) {
        app.launchArguments = ["-probe", "-probeName", name, "-probeStart", "\(start)", "-Reader.readingMode", mode, "-Reader.verticalInfiniteScroll", "YES"]
        app.launch()
        sleep(6)
        for _ in 0..<drags {
            if sideways { app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))) }
            else { at(0.7).press(forDuration: 0.05, thenDragTo: at(0.35), withVelocity: .default, thenHoldForDuration: 0.2) }
            usleep(400_000)
        }
        if fling { at(0.8).press(forDuration: 0.01, thenDragTo: at(0.3), withVelocity: 4000, thenHoldForDuration: 0) } else { sleep(2) }
        if swipeHome { at(0.999).press(forDuration: 0.01, thenDragTo: at(0.35), withVelocity: 3000, thenHoldForDuration: 0) } else { XCUIDevice.shared.press(.home) }
        sleep(away)
        app.activate()
        sleep(1)
        let shot = XCTAttachment(screenshot: app.screenshot()); shot.name = name; shot.lifetime = .keepAlways; add(shot)
        sleep(7)
    }

    func testWebtoon() { for k in [1, 3, 5, 6, 8, 10] { run("webtoon drags\(k)", mode: "webtoon", start: 14, drags: k, away: 6) } }
    func testWebtoonFling() { run("webtoon fling", mode: "webtoon", start: 13, drags: 0, fling: true, away: 6) }
    func testPaged() { for k in 0...4 { run("rtl turns\(k)", mode: "rtl", start: 13, drags: k, away: 6, sideways: true) } }
    func testVertical() { for k in [0, 2, 3] { run("vertical turns\(k)", mode: "vertical", start: 13, drags: k, away: 6) } }
}
