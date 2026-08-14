import XCTest

/// Drives the overlay through the real touch pipeline. Unit tests cannot
/// reach UIKit gesture arbitration, which is where the overlay's drag was
/// silently broken while every other test passed.
final class OverlayInteractionTests: XCTestCase {
  override func setUp() { continueAfterFailure = false }

  private func launchWithOverlay() -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments += ["-TimeStoreShowOverlay"]
    app.launch()
    return app
  }

  func testCapsuleIsDraggableVertically() {
    let app = launchWithOverlay()
    let capsule = app.buttons["TimeStoreCapsule"]
    XCTAssertTrue(capsule.waitForExistence(timeout: 10), "overlay capsule never appeared")

    let startY = capsule.frame.midY
    let start = capsule.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    let end = start.withOffset(CGVector(dx: 0, dy: -180))
    start.press(forDuration: 0.05, thenDragTo: end)

    // Poll for the moved position rather than reading it once. `press(...)`
    // returns once the touch sequence has been delivered, which is not the
    // instant the resulting constraint change is laid out and published to the
    // accessibility snapshot that `frame` reads. Locally the two are
    // indistinguishable; on a contended CI runner they are not — the first
    // observed failure had these three cases taking 139s, 105s and 29s against
    // 7s, 12s and 6s locally, alongside a "(ipc/mig) server died" error, and a
    // single immediate read there reports the pre-drag position for a drag that
    // did work.
    //
    // This removes a timing assumption without weakening the assertion: the
    // threshold is unchanged, and if the pan never begins every sample equals
    // the start position, so a genuinely broken drag still fails — it just
    // takes up to `timeout` to say so.
    let deadline = Date().addingTimeInterval(10)
    var endY = capsule.frame.midY
    while endY >= startY - 50, Date() < deadline {
      Thread.sleep(forTimeInterval: 0.2)
      endY = capsule.frame.midY
    }

    XCTAssertLessThan(endY, startY - 50, "capsule did not move upward; it moved from \(startY) to \(endY)")
  }

  func testTapExpandsTheCapsuleIntoTheInspector() {
    let app = launchWithOverlay()
    let capsule = app.buttons["TimeStoreCapsule"]
    XCTAssertTrue(capsule.waitForExistence(timeout: 10))

    capsule.tap()

    // The scrubber only renders once there's more than one snapshot
    // (`if count > 1` in TimeTravelSlider.swift), so at launch — with at
    // most one snapshot recorded — it can never exist regardless of whether
    // expansion worked. `Button("Live")` always renders in the expanded
    // inspector (merely disabled until time-traveling), so its presence is
    // an honest, history-independent proof that the tap expanded the card.
    let liveButton = app.buttons["Live"]
    XCTAssertTrue(liveButton.waitForExistence(timeout: 5), "tapping the capsule did not expand the inspector")
  }

  func testScrubberChangesTheSelectedStep() {
    let app = launchWithOverlay()
    let capsule = app.buttons["TimeStoreCapsule"]
    XCTAssertTrue(capsule.waitForExistence(timeout: 10))

    // Generate history so there is more than one snapshot to scrub through.
    app.buttons["CounterDemoRow"].tap()
    let increment = app.buttons["IncrementButton"]
    XCTAssertTrue(increment.waitForExistence(timeout: 5))
    increment.tap()
    increment.tap()
    increment.tap()

    capsule.tap()
    let scrubber = app.sliders["TimeStoreScrubber"]
    XCTAssertTrue(scrubber.waitForExistence(timeout: 5))
    scrubber.adjust(toNormalizedSliderPosition: 0.0)

    // `Button("Live")` is enabled only while `recorder.isTimeTraveling` is
    // true, so its enabled state maps directly to the freeze state we care
    // about — unlike the `Label`-derived "Time traveling" static text, whose
    // accessibility exposure is unreliable. It also can't pass vacuously:
    // before scrubbing, the button is disabled.
    let liveButton = app.buttons["Live"]
    let becameEnabled = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "isEnabled == true"), object: liveButton
    )
    XCTAssertEqual(
      XCTWaiter().wait(for: [becameEnabled], timeout: 5), .completed,
      "scrubbing did not put the overlay into time-travel mode"
    )
  }
}
