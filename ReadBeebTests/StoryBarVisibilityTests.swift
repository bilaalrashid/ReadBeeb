//
//  StoryBarVisibilityTests.swift
//  ReadBeebTests
//

import XCTest
@testable import ReadBeeb

final class StoryBarVisibilityTests: XCTestCase {
    func testReadingAndReversingDirection() {
        let bars = StoryBarVisibility()
        for offset: CGFloat in [12, 28, 42, 40] {
            bars.scroll(to: offset, limit: 600)
        }
        XCTAssertFalse(bars.isHidden)

        bars.scroll(to: 52, limit: 600)
        XCTAssertTrue(bars.isHidden)
        bars.scroll(to: 280, limit: 600)
        bars.scroll(to: 264, limit: 600)
        XCTAssertTrue(bars.isHidden)
        bars.scroll(to: 250, limit: 600)
        XCTAssertFalse(bars.isHidden)
        bars.scroll(to: 255, limit: 600)
        XCTAssertFalse(bars.isHidden)
    }

    func testBouncesAndReturningToTheTop() {
        let bars = StoryBarVisibility()
        bars.scroll(to: 100, limit: 0)
        bars.scroll(to: 130, limit: 80)
        XCTAssertFalse(bars.isHidden)

        bars.scroll(to: 500, limit: 400)
        bars.scroll(to: 400, limit: 400)
        XCTAssertTrue(bars.isHidden)
        // Hiding a bar can change the scrollable extent without a change of direction.
        bars.scroll(to: 320, limit: 320)
        XCTAssertTrue(bars.isHidden)
        bars.scroll(to: -20, limit: 400)
        XCTAssertFalse(bars.isHidden)
    }

    func testOnlyVerticalSwipesAwayFromTheStartHideBars() {
        let bars = StoryBarVisibility()
        bars.swipe(horizontal: 0, vertical: -100, pastStart: false)
        bars.swipe(horizontal: 120, vertical: -50, pastStart: true)
        XCTAssertFalse(bars.isHidden)

        bars.swipe(horizontal: 0, vertical: -80, pastStart: true)
        XCTAssertTrue(bars.isHidden)
        bars.swipe(horizontal: 0, vertical: 36, pastStart: true)
        XCTAssertFalse(bars.isHidden)
    }
}
