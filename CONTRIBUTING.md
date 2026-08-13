# Contributing

## Running the tests

```
swift test
```

This runs the full suite across `TimeStoreCoreTests` and `ComposableTimeStoreTests`
(14 tests in 6 suites). Two suites are gated behind `#if DEBUG` because they assert on
DEBUG-only recording behavior, so a release build runs a smaller, filtered set
(8 tests in 4 suites):

```
swift test -c release
```

## Running the Examples UI tests

`Examples/TimeStoreDemo/TimeStoreDemo.xcodeproj` is a runnable app target that
consumes this package by local path. It has a committed shared scheme,
`TimeStoreDemo`, covering the app plus both its `TimeStoreDemoTests` (unit)
and `TimeStoreDemoUITests` (UI) targets:

```
xcodebuild test -project Examples/TimeStoreDemo/TimeStoreDemo.xcodeproj \
  -scheme TimeStoreDemo -destination 'platform=iOS Simulator,name=iPhone 17'
```

`OverlayInteractionTests` exercises the overlay through the simulator's real
gesture arbitration. Run it the same way, scoped with
`-only-testing:TimeStoreDemoUITests`.

**Changes to the overlay's gesture handling (drag-to-reposition, the capsule tap vs.
pan disambiguation, simultaneous-recognition delegate methods) must be covered by
`OverlayInteractionTests`, not by unit tests.** Unit tests instantiate views and call
methods directly; they cannot reach UIKit's gesture recognizer arbitration, which is
exactly the layer this feature depends on (`shouldRecognizeSimultaneouslyWith`,
`gestureRecognizerShouldBegin`, `cancelsTouchesInView`). A regression there has
shipped before as "verified" because the only check in place was a unit test that
never touched that layer. If your change touches `PassthroughHostingController`'s
gesture recognizer delegate methods or `TimeTravelSlider`'s drag handling, add or
update a UI test that drives an actual touch/pan sequence.

## Layering guard

`TimeStoreCore` and `TimeStoreUI` must stay free of any dependency on TCA, so that
consumers who only want the data layer or the plain-SwiftUI overlay never pull in
`ComposableArchitecture`. Check this locally before pushing:

```
grep -rn "import ComposableArchitecture" Sources/TimeStoreCore Sources/TimeStoreUI
```

Expected: no output (a match means the layering guard will fail in CI).

## Building documentation

```
swift package generate-documentation --target ComposableTimeStore
```

This target is expected to build with zero warnings; CI treats any DocC warning
as a failure.

## Continuous integration

`.github/workflows/ci.yml` runs everything above on every push and pull request:
package tests on iOS and macOS (both debug and release), the layering guard, the
Examples UI tests, and the DocC build. It also runs a compatibility matrix against
the TCA version floor declared in `Package.swift`, the latest tagged TCA release,
and TCA's `main` branch. The `main` leg is intentionally non-blocking — it exists to
give early warning if `_$willModify()`, an underscore-prefixed TCA internal this
package depends on for its observation-identity refresh, changes upstream before a
tagged release does — but a failure there is still surfaced as an annotation and a
step summary, not silently swallowed.

Every test job in CI asserts the exact test count it expects (e.g. "14 tests in 6
suites"), not just a green exit status. That's deliberate: this package has
previously shipped a broken overlay behind a suite that still reported success
because the check in place never actually exercised the broken code path.

## Style

Match the existing code: doc comments explain *why*, not just *what*, especially
around the observation-identity refresh and the DEBUG/release split — those are the
two places a reasonable-looking change can silently break behavior.
