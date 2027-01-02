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
        sleep(2)
        let x = app.buttons["Close"].firstMatch
        if !(x.exists && x.isHittable) { at(0.5).tap(); sleep(1) }
        let shot = XCTAttachment(screenshot: app.screenshot()); shot.name = name; shot.lifetime = .keepAlways; add(shot)
        if x.exists { x.tap() } else { print("REPLAY no close button in \(name)") }
        sleep(4)
    }

    func testWebtoon() { for k in 0...7 { run("webtoon drags\(k)", mode: "webtoon", start: 14, drags: k) } }
    func testWebtoonButton() { for k in [1, 3, 5] { run("webtoon home button drags\(k)", mode: "webtoon", start: 14, drags: k, swipeHome: false, away: 15) } }
    func testWebtoonFling() { for k in [0, 2] { run("webtoon fling drags\(k)", mode: "webtoon", start: 11, drags: k, fling: true) } }
    func testPaged() { for k in 0...2 { run("rtl turns\(k)", mode: "rtl", start: 13, drags: k, sideways: true) } }
    func testVertical() { for k in 0...2 { run("vertical turns\(k)", mode: "vertical", start: 13, drags: k) } }
}
