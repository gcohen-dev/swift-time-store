# Contributing

## Running the tests

```
swift test
```

This runs the full suite across `TimeStoreCoreTests`, `ComposableTimeStoreTests`, and
`TimeTravelDemosTests`. Two suites are gated behind `#if DEBUG` because they assert on
DEBUG-only recording behavior, so a release build runs a smaller, filtered set:

```
swift test -c release
```

## Running the Examples UI tests

Once `Examples/` (added in a later task) contains a runnable app target, its UI test
plan — `OverlayInteractionTests` — exercises the overlay through the simulator's real
gesture arbitration. Run it from Xcode (or `xcodebuild test`) against that scheme, the
same way you would run any other UI test target.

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

## Style

Match the existing code: doc comments explain *why*, not just *what*, especially
around the observation-identity refresh and the DEBUG/release split — those are the
two places a reasonable-looking change can silently break behavior.
